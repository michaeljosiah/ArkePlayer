import java.util.Properties
import java.io.FileInputStream
import java.util.Base64
import java.security.KeyStore
import java.security.MessageDigest
import java.security.cert.X509Certificate
import javax.naming.ldap.LdapName

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The upload key for a signed APK lives outside the repository. `android/key.properties` (gitignored)
// names it: storeFile, storePassword, keyAlias, keyPassword. CI writes one naming its own test key.
// Without it a release build falls back to the debug key, so a fresh clone still builds
// (docs/mvp.md, Decided 2).
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) FileInputStream(file).use { load(it) }
}

// Use Flutter's same build definition for both the native identity and Dart code.
// A dev APK must coexist with production without replacing its library or jobs.
val channelValues = (project.findProperty("dart-defines") as? String).orEmpty()
    .split(',').filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
    .filter { it.startsWith("ARKE_CATALOGUE_CHANNEL=") }
    .map { it.substringAfter('=') }
require(channelValues.size <= 1) { "Duplicate ARKE_CATALOGUE_CHANNEL definitions" }
val catalogueChannel = channelValues.singleOrNull() ?: "production"
require(catalogueChannel in listOf("production", "development")) { "Unknown ARKE_CATALOGUE_CHANNEL" }

android {
    namespace = "studio.arke.arke_player"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications schedules with java.time, which older Androids get desugared.
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = if (catalogueChannel == "development") "studio.arke.player.dev" else "studio.arke.player"
        manifestPlaceholders["arkeAppLabel"] = if (catalogueChannel == "development") "Arke Player Dev" else "Arke Player"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyProperties.containsKey("storeFile")) {
            create("upload") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("upload") ?: signingConfigs.getByName("debug")
        }
    }
}

// Release APKs keep their sideload signing policy. Play must get the independently pinned upload
// certificate. An isolated development bundle can exercise the same check with a disposable key.
val playUploadFingerprint = providers.environmentVariable("ARKE_PLAY_UPLOAD_CERT_SHA256")
val injectedSigning = providers.gradlePropertiesPrefixedBy("android.injected.signing.")
val checkPlayBundleSigning = tasks.register("checkPlayBundleSigning") {
    doLast {
        val expected = playUploadFingerprint.orNull.orEmpty().replace(":", "").lowercase()
        require(expected.matches(Regex("[0-9a-f]{64}"))) {
            "Set ARKE_PLAY_UPLOAD_CERT_SHA256 to the independently verified upload certificate SHA-256."
        }
        require(listOf("storeFile", "storePassword", "keyAlias", "keyPassword").all {
            !keyProperties.getProperty(it).isNullOrBlank()
        }) { "Play signing requires an explicit upload keystore and alias in android/key.properties." }
        require(injectedSigning.get().isEmpty()) {
            "Play signing does not accept injected signing overrides."
        }
        val alias = keyProperties.getProperty("keyAlias")
        val keys = KeyStore.getInstance(file(keyProperties.getProperty("storeFile")), keyProperties.getProperty("storePassword").toCharArray())
        require(keys.isKeyEntry(alias)) { "Play signing requires a private key entry for the configured alias." }
        val cert = keys.getCertificate(alias) as X509Certificate
        val fingerprint = MessageDigest.getInstance("SHA-256").digest(cert.encoded).joinToString("") { "%02x".format(it) }
        val debug = LdapName(cert.subjectX500Principal.name).rdns.any {
            it.type.equals("CN", ignoreCase = true) && it.value.toString().equals("Android Debug", ignoreCase = true)
        }
        require(!debug && !alias.equals("androiddebugkey", ignoreCase = true)) { "An Android debug key cannot sign a Play bundle." }
        require(fingerprint != "c161b145275983926c2de54f2f6392a22c12774d012db1614f300696da784475") {
            "The Arke CI test key cannot sign a Play bundle."
        }
        require(fingerprint == expected) { "The configured signing certificate does not match ARKE_PLAY_UPLOAD_CERT_SHA256." }
    }
}
if (catalogueChannel == "production" || playUploadFingerprint.isPresent) {
    tasks.matching { it.name == "signReleaseBundle" }.configureEach { dependsOn(checkPlayBundleSigning) }
    tasks.matching { it.name == "preReleaseBuild" }.configureEach { mustRunAfter(checkPlayBundleSigning) }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
