# Arke Player

A phone and tablet app for what is made in [Arke Studio](https://github.com/michaeljosiah/ArkeStudio): worlds shared through an Arke account, plus Arke packages and standard files (EPUB, PDF, CBZ, M4B, M4A, MP3, MP4, MOV) added from the phone — watched, heard, read and played.

**The current goal is the MVP** ([docs/mvp.md](docs/mvp.md)): your own audiobooks and music, books and films, with no account and no network, on Android first. Arke worlds and sign-in come after it.

The design is in this repository: [design/Arke Player.dc.html](design/Arke%20Player.dc.html), turns P1–P15: P1–P7 approved on 20 October 2026 (first merged in ArkeStudio PR #1998, moved here the same day), P8 for the MVP, P9–P13 for worlds to install, explore and update, P14 for Tall pictures, and P15, Discover and chapters released over time, approved and built on 24 October 2026. Open [design/review.html](design/review.html) for every frame without the dc runtime. Cite a frame by its id (`P3c`) and a rule by turn and number (`P2 rule 6`). [docs/design-map.md](docs/design-map.md) maps every frame to the route and file that will draw it.

## Layout

```
ArkePlayer/
  pubspec.yaml                 Dart pub workspace: one `flutter pub get` resolves everything
  apps/arke_player/            the Flutter app (Android and iOS; phones, tablets, the Fold7)
    lib/app/                   router, theme tokens, the adaptive shell (tab bar under 600, rail over)
    lib/features/<area>/       domain · application · presentation, one folder per area of the design
  packages/arke_publication/   pure Dart, no Flutter: publication.json, verify-before-play, format probing
  packages/arke_library/       the library on the device: items, places, installed worlds
  packages/arke_media/         tags, chapters and covers read from the files themselves
  packages/arke_world/         worlds to install: the catalogue, world packages, download and check
  design/                      the design master, its generator, frames, tokens and check
  docs/                        architecture, the design map, the MVP goal, decisions
  .github/workflows/ci.yml     format, analyze, test
```

| Area | Design | What it holds |
|---|---|---|
| `onboarding` | P1a | First open |
| `home` | P1b, P6d, P15g | Continue (with New), New chapters, Discover; offline |
| `library` | P1c, P2g, P7b, P15h | Installed worlds (New, Update), then Added |
| `worlds` | P9, P11, P12, P15a–d, P15l | Discover (New chapters, Stories, Teasers, Worlds); a world's page, grouped Listen · Watch · Play · Read, its guide; Install and Update |
| `production` | P1e, P1f, P15e, P15f | A production's show page: chapters, New, the author's schedule |
| `parts` | P15i–k | A world's parts: fetched when the app opens, a daily check with Notify (Android) |
| `sharing` | P2a, P2b | The Arke account and share links, behind the `ArkeCloud` seam |
| `add_file` | P2c–P2f, P7a | Add a file: read, checked, ready or refused |
| `players` | P3–P5, P7c–P7d | The hosted Studio players and the native ones |
| `downloads` | P6a, P15k | What is on the phone, and parts arriving |
| `settings` | P6b, P6c | You: every setting is this device's, Wi-Fi only among them |

## Getting started

You need Flutter 3.41 (Dart 3.11). On this machine one ships inside the `aonik` repository, at `aonik/.tools/flutter/bin`.

```bash
flutter pub get
node --test test/reader-pagination.test.mjs
dart analyze --fatal-infos
dart format --output=none --set-exit-if-changed .
(cd packages/arke_publication && dart test)
(cd apps/arke_player && flutter test)
(cd apps/arke_player && flutter run)
```

## State

- **Built (the MVP, M0–M4):** add your own audio, books and films (several at once, or through Share to / Open in), each read before it is added and refused in one clause if it can't be; Home, Library, Downloads and You as P8 draws them; the audio player with chapters, speed, sleep, the lock screen and the dock; the EPUB reader; the PDF page viewer; the film player with captions. Places are kept on the device. Worlds (P9–P15): Discover with new chapters, stories, teasers and worlds; a world's page by kind with its guide (characters, places, lore, Reveal); Install, editions and Update, Check for updates; a world added from a file (P10); Tall pictures on a phone (P14); a world in parts, a new part fetched on its own, New, the author's schedule and Notify per world (P15). Packages: `arke_publication` (manifests, verification, format and DRM probe), `arke_library` (the library index), `arke_media` (tags, chapters, covers), `arke_world` (the catalogue, world packages, the installer and packer).
- **Builds:** CI's `android` job builds the release APK on every push (`studio.arke.player` 0.1.0) and keeps it 14 days: `arke-player-apk-arm64` (31 MiB since P15, for the Fold7 and current phones) and `arke-player-apk` (79 MB, with arm64, armv7 and x86_64). Both are signed with one throwaway CI test key held in the repository's secrets (certificate SHA-256 `C1:61:B1:45:…`), so each CI build installs over the last and keeps the library. It is not the upload key: the upload-key-signed APK is built locally (`flutter build apk --release` with `android/key.properties`), and won't install over a CI build without an uninstall.
- **Android App Bundle for Play:** Set `ARKE_PLAY_UPLOAD_CERT_SHA256` to the expected **upload certificate** SHA-256 from your release records or Play Console's App integrity page. Supply the corresponding external keystore through the local, ignored `apps/arke_player/android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). From `apps/arke_player`, run `flutter build appbundle --release --build-name=<version> --build-number=<unused Play versionCode>`. The production bundle requires that certificate and refuses Android debug and Arke CI test keys. Keep the upload key and its passwords with the release owner.
- **Check the resulting file:** Run `jarsigner -verify` and `keytool -printcert -jarfile` on `build/app/outputs/bundle/release/app-release.aab`, then record the file's SHA-256, signer, Git commit, version and toolchain. Use `bundletool dump manifest --bundle=<file>` to verify the final package ID, version and SDK declarations. The CI signing check uses a fresh disposable key and the development application ID. Store upload, Play App Signing continuity and device qualification remain separate release steps ([#27](https://github.com/michaeljosiah/ArkePlayer/issues/27)).
- **Icon:** the Studio's Arke icon, copied to `apps/arke_player/assets/icon/arke-512.png`. `apps/arke_player/tool/make_icon.py` (Pillow) makes every launcher, notification and iOS size from it; Android's is adaptive, the mark on the tile's black.
- **Not yet checked on a device:** the players and the share intake are compiled and unit-tested; the shelves are rendered and compared with P8 (`test/shoot_test.dart`). A run on the Fold7 is owed.
- **Available:** five worlds — The Undersong, Legend of Dumah, The Red Quiet, Embers of the Fallen and Na Love or Juju — pinned in `apps/arke_player/assets/worlds/catalogue.json` (list serial 27) and fetched from Arke's hosted list ([docs/world-package.md](docs/world-package.md)).
- **Not built:** sign-in and shares; a part added from a file; the daily background check on iOS (parts come when the app opens); a clip teaser's moving loop in Discover's row.
- **Waiting on others:** the Arke cloud (accounts, shares, streaming), which does not exist yet; `NoArkeCloud` answers as the Studio's seam does. The world package format is owed to SPEC-048 in the ArkeStudio specs.
- **Undecided:** a licence. See [ADR 0001](docs/decisions/0001-host-the-studio-players.md) before choosing one.
