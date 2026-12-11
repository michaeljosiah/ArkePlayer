#!/usr/bin/env bash
# Run from apps/arke_player in a disposable checkout after a Flutter Android build.
set -euo pipefail

expect_refusal() {
  local message="$1"
  if (cd android && ./gradlew "${2:-:app:checkPlayBundleSigning}" --console=plain) > "$scratch/gradle.log" 2>&1; then
    echo "Play signing unexpectedly passed: $message" >&2
    exit 1
  fi
  grep -F "$message" "$scratch/gradle.log" || { cat "$scratch/gradle.log"; exit 1; }
}

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
if [[ ${1:-} == --reject-ci-key ]]; then
  expect_refusal "The Arke CI test key cannot sign a Play bundle."
  exit
fi
if [[ -e android/key.properties || -L android/key.properties ]]; then
  echo "Use a disposable checkout with no android/key.properties." >&2
  exit 1
fi
trap 'rm -f android/key.properties; rm -rf "$scratch"' EXIT
unset ARKE_PLAY_UPLOAD_CERT_SHA256
expect_refusal "Set ARKE_PLAY_UPLOAD_CERT_SHA256" :app:bundleRelease
export ARKE_PLAY_UPLOAD_CERT_SHA256=$(printf '%064d' 0)
expect_refusal "Play signing requires an explicit upload keystore"

# Disposable keys only; the positive fixture has the development application ID and catalogue.
make_fixture_key() {
  keytool -genkeypair -noprompt -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 2 \
    -keystore "$scratch/test.p12" -storepass fixture-only -keypass fixture-only -alias "$1" -dname "CN=$2"
  local store_path="$scratch/test.p12"
  if command -v cygpath >/dev/null; then store_path=$(cygpath -m "$store_path"); fi
  printf 'storeFile=%s\nstorePassword=fixture-only\nkeyPassword=fixture-only\nkeyAlias=%s\n' \
    "$store_path" "$1" > android/key.properties
}
make_fixture_key renamed-debug "Android Debug"
expect_refusal "An Android debug key cannot sign a Play bundle."
make_fixture_key bundle-test "Arke ephemeral bundle fixture"
expect_refusal "does not match ARKE_PLAY_UPLOAD_CERT_SHA256."
keytool -exportcert -keystore "$scratch/test.p12" -storepass fixture-only -alias bundle-test -file "$scratch/upload.der"
ARKE_PLAY_UPLOAD_CERT_SHA256=$(sha256sum "$scratch/upload.der" | cut -d' ' -f1)
flutter build appbundle --release --build-name=0.1.0 --build-number=1 --dart-define=ARKE_CATALOGUE_CHANNEL=development
bundle=build/app/outputs/bundle/release/app-release.aab
jarsigner -verify "$bundle"
actual=$(keytool -J-Duser.language=en -printcert -jarfile "$bundle" | awk '/SHA256:/{print $2;exit}' | tr -d ':' | tr 'A-F' 'a-f')
test "$actual" = "$ARKE_PLAY_UPLOAD_CERT_SHA256"
echo "Non-publishable development fixture signed with SHA-256 $actual"
sha256sum "$bundle"
git rev-parse HEAD
flutter --version
java -version
# Inspect the signed file itself with the pinned Android bundletool release.
curl --fail --location --silent --show-error \
  https://github.com/google/bundletool/releases/download/1.18.3/bundletool-all-1.18.3.jar -o "$scratch/bundletool.jar"
echo "a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29  $scratch/bundletool.jar" | sha256sum -c -
java -jar "$scratch/bundletool.jar" dump manifest --bundle="$bundle" > "$scratch/manifest.xml"
python3 - "$scratch/manifest.xml" <<'PY'
import sys
import xml.etree.ElementTree as ET

manifest = ET.parse(sys.argv[1]).getroot()
android = "{http://schemas.android.com/apk/res/android}"
sdk = manifest.find("uses-sdk")
assert manifest.get("package") == "studio.arke.player.dev"
assert manifest.get(android + "versionName") == "0.1.0"
assert manifest.get(android + "versionCode") == "1"
print(f"Package {manifest.get('package')}, version 0.1.0+1, minimum SDK {sdk.get(android + 'minSdkVersion')}, target SDK {sdk.get(android + 'targetSdkVersion')}")
PY
