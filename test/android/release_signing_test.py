"""Exercise the Gradle signing policy in a disposable, synthetic-only checkout."""

import argparse
import base64
import json
import hashlib
import os
from pathlib import Path
import re
import secrets
import shutil
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[2]
APPROVAL = "PALLIJOB_APPROVED_ANDROID_SIGNER_SHA256"
LOCAL_BUILD_FILES = (
    ".dart_tool/package_config.json",
    ".dart_tool/package_graph.json",
    ".flutter-plugins-dependencies",
    "android/local.properties",
    "android/gradlew",
    "android/gradle/wrapper/gradle-wrapper.jar",
)


def run(args, cwd, env=None):
    return subprocess.run(
        args, cwd=cwd, env=env, stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT, check=False,
    )


def copy_checkout(destination):
    names = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        cwd=ROOT,
    ).decode().split("\0")
    tracked_deletions = set(subprocess.check_output(
        ["git", "ls-files", "-z", "--deleted"], cwd=ROOT,
    ).decode().split("\0"))
    for name in sorted((set(names) - tracked_deletions) | set(LOCAL_BUILD_FILES)):
        source = ROOT / name
        assert source.is_file(), f"Missing {name}. Run flutter pub get and prepare Android first."
        target = destination / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)


def issue_test_certificate(directory, store, alias, subject, credentials):
    env = {**os.environ, **credentials}
    result = run([
        "keytool", "-genkeypair", "-storetype", "JKS", "-keyalg", "RSA",
        "-keysize", "2048", "-validity", "2", "-keystore", str(store),
        "-alias", alias, "-dname", subject,
        "-storepass:env", "PALLIJOB_TEST_STORE_PASSWORD",
        "-keypass:env", "PALLIJOB_TEST_KEY_PASSWORD", "-noprompt",
    ], directory, env)
    assert result.returncode == 0, "Could not issue the synthetic signing certificate"
    result = subprocess.run([
        "keytool", "-exportcert", "-keystore", str(store), "-alias", alias,
        "-storepass:env", "PALLIJOB_TEST_STORE_PASSWORD",
    ], cwd=directory, env=env, capture_output=True, check=False)
    assert result.returncode == 0, "Could not export the synthetic certificate"
    # Establish the test approval from the public certificate exported at issuance.
    return hashlib.sha256(result.stdout).hexdigest()


def verify_artifacts(checkout, apksigner, approved):
    apks = sorted((checkout / "build/app/outputs/apk/production/release").glob("*.apk"))
    bundles = sorted((checkout / "build/app/outputs/bundle/productionRelease").glob("*.aab"))
    assert apks and bundles, "No synthetic release APK or bundle was built"
    for apk in apks:
        report = run([apksigner, "verify", "--print-certs", str(apk)], checkout)
        digests = re.findall(rb"certificate SHA-256 digest:\s*([a-fA-F0-9]{64})", report.stdout)
        assert report.returncode == 0 and digests == [approved.encode()], "APK signer mismatch"
    for bundle in bundles:
        verified = run(["jarsigner", "-verify", str(bundle)], checkout)
        assert verified.returncode == 0 and b"jar verified." in verified.stdout, "Invalid AAB signature"
        report = run(["keytool", "-printcert", "-jarfile", str(bundle)], checkout)
        digests = re.findall(rb"SHA-?256:\s*([a-fA-F0-9:]{95})", report.stdout)
        assert report.returncode == 0 and digests, "Could not inspect the AAB certificate"
        assert all(d.decode().replace(":", "").lower() == approved for d in digests), "AAB signer mismatch"
    print("PASS signed synthetic APK and AAB independently verified", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apksigner", help="Also build and verify synthetic release artifacts")
    options = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="pallijob-signing-test-") as temporary:
        checkout = Path(temporary)
        copy_checkout(checkout)
        android = checkout / "android"
        config = android / "key.properties"
        env = dict(os.environ)
        env.pop(APPROVAL, None)
        credentials = {
            "PALLIJOB_TEST_STORE_PASSWORD": secrets.token_hex(16),
            "PALLIJOB_TEST_KEY_PASSWORD": secrets.token_hex(16),
        }
        release = checkout / "test-release.jks"
        debug = checkout / "debug.keystore"
        renamed_debug = checkout / "renamed-debug.jks"
        approved = issue_test_certificate(checkout, release, "test-release",
                                          "CN=PalliJob Test Only Release,O=PalliJob Tests", credentials)
        debug_approval = issue_test_certificate(checkout, debug, "androiddebugkey",
                                                "CN=Android Debug,O=Android,C=US", credentials)
        renamed_approval = issue_test_certificate(checkout, renamed_debug, "test-release",
                                                  "CN=Android Debug,O=Android,C=US", credentials)

        def configure(store=release, alias="test-release", store_password=None, key_password=None):
            config.touch(mode=0o600, exist_ok=True)
            config.write_text(
                f"storeFile={store.as_posix()}\n"
                f"keyAlias={alias}\n"
                f"storePassword={store_password or credentials['PALLIJOB_TEST_STORE_PASSWORD']}\n"
                f"keyPassword={key_password or credentials['PALLIJOB_TEST_KEY_PASSWORD']}\n",
                encoding="utf-8",
            )

        def gradle(label, tasks, fingerprint=None, error=None, dry_run=True, offline=True, dart_defines=None):
            test_env = dict(env)
            if fingerprint is not None:
                test_env[APPROVAL] = fingerprint
            args = ["./gradlew", "--console=plain", "-Ptarget-platform=android-arm64", *tasks]
            if dart_defines:
                args.append(f"-Pdart-defines={dart_defines}")
            if offline:
                args.append("--offline")
            if dry_run:
                args.append("--dry-run")
            result = run(args, android, test_env)
            if error is None:
                if result.returncode != 0:
                    diagnostic = result.stdout.decode(errors="replace")
                    for value in credentials.values():
                        diagnostic = diagnostic.replace(value, "[redacted test password]")
                    print("\n".join(diagnostic.splitlines()[-45:]), flush=True)
                assert result.returncode == 0, f"{label} failed (Gradle exit {result.returncode})"
            else:
                assert result.returncode != 0 and error.encode() in result.stdout, (
                    f"{label} did not fail at the signing guard (Gradle exit {result.returncode})"
                )
            print(f"PASS {label}", flush=True)

        gradle("debug tasks without release configuration", [":app:assembleProductionDebug"])
        gradle("release without signing configuration", [":app:assembleProductionRelease"],
               error="Release signing requires a readable keystore")
        configure()
        gradle("release APK without approved fingerprint", [":app:packageProductionRelease"],
               error="Set PALLIJOB_APPROVED_ANDROID_SIGNER_SHA256")
        gradle("malformed approved fingerprint", [":app:assembleProductionRelease"], "invalid",
               "must be 32 SHA-256 bytes")
        gradle("unapproved signer through the bundle signing task", [":app:signProductionReleaseBundle"], "0" * 64,
               "does not match the approved SHA-256 fingerprint")
        configure(debug, "androiddebugkey")
        gradle("standard debug signing configuration", [":app:packageProductionRelease"], debug_approval,
               "Android debug signing configuration")
        configure(renamed_debug)
        gradle("debug certificate under a different filename and alias", [":app:bundleProductionRelease"],
               renamed_approval, "Android debug signing certificate")
        configure(alias="no-such-key")
        gradle("incorrect release alias", [":app:assembleProductionRelease"], approved, "Cannot load the release signing key")
        configure(store_password=secrets.token_hex(16))
        gradle("incorrect keystore password", [":app:assembleProductionRelease"], approved, "Cannot load the release signing key")
        configure(key_password=secrets.token_hex(16))
        gradle("incorrect private key password", [":app:bundleProductionRelease"], approved, "Cannot load the release signing key")
        configure(store=checkout / "missing.jks")
        gradle("missing keystore file", [":app:bundleProductionRelease"], approved, "Release signing requires a readable keystore")
        configure()
        colon_approval = ":".join(re.findall("..", approved.upper()))
        gradle("approved compact fingerprint on direct APK packaging", [":app:packageProductionRelease"], approved)
        gradle("approved colon-separated fingerprint on bundle packaging", [":app:bundleProductionRelease"], colon_approval)
        if options.apksigner:
            print("Running disposable synthetic APK and App Bundle build", flush=True)
            firebase_config = json.loads(
                (checkout / "android/app/src/production/google-services.json").read_text()
            )
            app_id, = [
                client["client_info"]["mobilesdk_app_id"] for client in firebase_config["client"]
                if client["client_info"]["android_client_info"]["package_name"] == "com.pallijob.pallijob"
            ]
            dart_defines = ",".join(base64.b64encode(value.encode()).decode() for value in [
                "PALLIJOB_ENV=production", f"PALLIJOB_FIREBASE_APP_ID={app_id}",
            ])
            gradle("assemble and bundle with a synthetic approved signer",
                   [":app:assembleProductionRelease", ":app:bundleProductionRelease"], approved,
                   dart_defines=dart_defines,
                   dry_run=False, offline=False)
            verify_artifacts(checkout, options.apksigner, approved)


if __name__ == "__main__":
    main()
