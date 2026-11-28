import java.io.File
import java.security.KeyStore
import java.security.MessageDigest
import java.security.PrivateKey
import java.security.cert.X509Certificate
import java.util.HexFormat
import java.util.Locale
import java.util.Properties
import javax.naming.ldap.LdapName

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseSigningFile = rootProject.file("key.properties")
val releaseSigning = Properties()
val releaseSigningLoaded = try {
    if (!releaseSigningFile.isFile) {
        false
    } else {
        releaseSigningFile.inputStream().use(releaseSigning::load)
        true
    }
} catch (_: Exception) {
    false
}

val signingProperties = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val releaseSigningReady = releaseSigningLoaded &&
    signingProperties.all { !releaseSigning.getProperty(it).isNullOrBlank() }
val releaseKeystore = if (releaseSigningReady) {
    rootProject.file(releaseSigning.getProperty("storeFile"))
} else {
    null
}
val approvedReleaseFingerprint = providers.environmentVariable("PALLIJOB_APPROVED_ANDROID_SIGNER_SHA256")

fun verifyReleaseSigner(store: File?, signing: Properties, approvedFingerprint: String?) {
    if (store == null || !store.isFile) {
        throw GradleException("Release signing requires a readable keystore and all four properties in android/key.properties.")
    }

    val fingerprint = approvedFingerprint?.trim()
    if (fingerprint.isNullOrEmpty()) {
        throw GradleException("Set PALLIJOB_APPROVED_ANDROID_SIGNER_SHA256 to the independently approved release certificate fingerprint.")
    }
    if (!Regex("[a-fA-F0-9]{64}|(?:[a-fA-F0-9]{2}:){31}[a-fA-F0-9]{2}").matches(fingerprint)) {
        throw GradleException("The approved Android release certificate fingerprint must be 32 SHA-256 bytes in hex, with optional colon separators.")
    }

    val alias = signing.getProperty("keyAlias")
    if (alias.equals("androiddebugkey", ignoreCase = true) ||
        store.name.equals("debug.keystore", ignoreCase = true) ||
        store.canonicalFile.name.equals("debug.keystore", ignoreCase = true)
    ) {
        throw GradleException("An Android debug signing configuration cannot sign a release.")
    }

    val storePassword = signing.getProperty("storePassword").toCharArray()
    val keyPassword = signing.getProperty("keyPassword").toCharArray()
    val certificate = try {
        val keystore = KeyStore.getInstance(store, storePassword)
        if (keystore.getKey(alias, keyPassword) !is PrivateKey) {
            throw IllegalArgumentException()
        }
        keystore.getCertificate(alias) as? X509Certificate ?: throw IllegalArgumentException()
    } catch (_: Exception) {
        throw GradleException("Cannot load the release signing key. Check the keystore, alias, and signing credentials.")
    } finally {
        storePassword.fill('\u0000')
        keyPassword.fill('\u0000')
    }

    val subject = LdapName(certificate.subjectX500Principal.name)
    if (subject.rdns.any {
            it.toAttributes().get("CN")?.get()?.toString().equals("Android Debug", ignoreCase = true)
        }
    ) {
        throw GradleException("An Android debug signing certificate cannot sign a release.")
    }
    val actual = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(certificate.encoded))
    if (actual != fingerprint.replace(":", "").lowercase(Locale.ROOT)) {
        throw GradleException("The release signing certificate does not match the approved SHA-256 fingerprint.")
    }
}

val distributionTask = Regex("^(assemble|bundle|package|sign|validateSigning).*Release.*$")
tasks.configureEach {
    if (distributionTask.matches(name)) {
        notCompatibleWithConfigurationCache("Release signing approval must be checked on every build.")
    }
}

gradle.taskGraph.whenReady {
    if (allTasks.any { it.project == project && distributionTask.matches(it.name) }) {
        if (gradle.startParameter.isConfigurationCacheRequested) {
            throw GradleException("Run the release build with --no-configuration-cache to validate its signer.")
        }
        verifyReleaseSigner(releaseKeystore, releaseSigning, approvedReleaseFingerprint.orNull)
    }
}

android {
    namespace = "com.pallijob.pallijob"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.pallijob.pallijob"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (releaseKeystore != null) {
        signingConfigs.create("release") {
            storeFile = releaseKeystore
            storePassword = releaseSigning.getProperty("storePassword")
            keyAlias = releaseSigning.getProperty("keyAlias")
            keyPassword = releaseSigning.getProperty("keyPassword")
        }
    }

    flavorDimensions += "environment"
    productFlavors {
        create("staging") {
            dimension = "environment"
            applicationIdSuffix = ".staging"
        }
        create("production") {
            dimension = "environment"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
        }
    }

}

androidComponents {
    onVariants { variant ->
        val environment = variant.productFlavors.single { it.first == "environment" }.second
        val capitalized = variant.name.replaceFirstChar { it.uppercaseChar() }
        val dartDefines = providers.gradleProperty("dart-defines")
        val validation = tasks.register<Exec>("validate${capitalized}FirebaseConfiguration") {
            commandLine(
                "python3", rootProject.file("../tool/firebase_native.py"),
                "validate", "android", environment, "--dart-defines=${dartDefines.orNull.orEmpty()}",
                "--application-id=${variant.applicationId.get()}",
            )
        }
        tasks.matching {
            it.name == "pre${capitalized}Build" || it.name == "process${capitalized}GoogleServices"
        }.configureEach {
            dependsOn(validation)
        }
    }
}

dependencies {
    implementation("com.google.mlkit:translate:17.0.3")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
