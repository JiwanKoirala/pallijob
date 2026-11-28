#!/usr/bin/env python3
import argparse
import base64
import json
import plistlib
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROJECTS = {
    'staging': ('pallijob-staging-34849', '695219476600'),
    'production': ('pallijob-1', '118451575526'),
}
BASE_ID = 'com.pallijob.pallijob'


def native_id(environment):
    return BASE_ID + ('.staging' if environment == 'staging' else '')


def validate_config(platform, environment, path):
    project, sender = PROJECTS[environment]
    package = native_id(environment)
    if not path.is_file():
        raise ValueError(f'Missing Firebase config: {path.relative_to(ROOT)}')
    if platform == 'android':
        data = json.loads(path.read_bytes())
        info = data['project_info']
        clients = [
            client for client in data['client']
            if client['client_info']['android_client_info']['package_name'] == package
        ]
        if info['project_id'] != project or info['project_number'] != sender or len(clients) != 1:
            raise ValueError('Android Firebase project or registered package does not match the flavor.')
        client, = clients
        app_id = client['client_info']['mobilesdk_app_id']
        oauth = client.get('oauth_client', [])
        if not any(
            c.get('client_type') == 1 and c.get('client_id', '').startswith(sender + '-')
            and c.get('android_info', {}).get('package_name') == package
            and c.get('android_info', {}).get('certificate_hash')
            for c in oauth
        ) or not any(
            c.get('client_type') == 3 and c.get('client_id', '').startswith(sender + '-')
            for c in oauth
        ):
            raise ValueError('Android Firebase config needs matching Android and web Google OAuth clients.')
    else:
        info = plistlib.loads(path.read_bytes())
        if info.get('PROJECT_ID') != project or info.get('GCM_SENDER_ID') != sender or info.get('BUNDLE_ID') != package:
            raise ValueError('iOS Firebase project or registered bundle ID does not match the scheme.')
        app_id = info.get('GOOGLE_APP_ID', '')
        client_id = info.get('CLIENT_ID', '')
        reversed_id = info.get('REVERSED_CLIENT_ID', '')
        if (not client_id.startswith(sender + '-')
                or not client_id.endswith('.apps.googleusercontent.com')
                or reversed_id != '.'.join(reversed(client_id.split('.')))):
            raise ValueError('iOS Firebase config needs a matching Google client ID and reversed URL scheme.')
    app_platform = 'android' if platform == 'android' else 'ios'
    if not app_id.startswith(f'1:{sender}:{app_platform}:') or not app_id.rsplit(':', 1)[1]:
        raise ValueError('Firebase app ID does not match the platform and project.')
    return app_id


def config_path(platform, environment):
    if platform == 'android':
        return ROOT / f'android/app/src/{environment}/google-services.json'
    return ROOT / f'ios/Firebase/{environment}/GoogleService-Info.plist'


def validate_android_source_layout():
    module = ROOT / 'android/app'
    approved = {config_path('android', env) for env in PROJECTS}
    candidates = set((module / 'src').rglob('google-services.json'))
    if (module / 'google-services.json').exists() or candidates - approved:
        raise ValueError('Remove Google Services config outside the two environment source sets.')


def validate_defines(encoded, environment, app_id):
    entries = [
        base64.b64decode(entry, validate=True).decode().split('=', 1)
        for entry in encoded.split(',') if entry
    ]
    for key, expected in (
        ('PALLIJOB_ENV', environment), ('PALLIJOB_FIREBASE_APP_ID', app_id),
    ):
        if [entry for entry in entries if entry[0] == key] != [[key, expected]]:
            raise ValueError('Dart build environment and app ID must match native Firebase configuration.')


def main():
    parser = argparse.ArgumentParser(description='Validate or build an explicit native Firebase environment.')
    parser.add_argument('action', choices=['validate', 'build'])
    parser.add_argument('platform', choices=['android', 'ios'])
    parser.add_argument('environment', choices=PROJECTS)
    parser.add_argument('--dart-defines', default='')
    parser.add_argument('--client-id', default='')
    parser.add_argument('--reversed-client-id', default='')
    parser.add_argument('--application-id', default='')
    parser.add_argument('--release', action='store_true')
    parser.add_argument('--apk', action='store_true', help='Build a release APK instead of an Android app bundle.')
    args = parser.parse_args()
    if args.apk and (args.action != 'build' or args.platform != 'android' or not args.release):
        parser.error('--apk requires an Android release build.')
    path = config_path(args.platform, args.environment)
    try:
        if args.platform == 'android':
            validate_android_source_layout()
        app_id = validate_config(args.platform, args.environment, path)
        if args.action == 'validate':
            if args.application_id != native_id(args.environment):
                raise ValueError('Native application ID does not match the environment.')
            validate_defines(args.dart_defines, args.environment, app_id)
            if args.platform == 'ios':
                info = plistlib.loads(path.read_bytes())
                if (info['CLIENT_ID'] != args.client_id
                        or info['REVERSED_CLIENT_ID'] != args.reversed_client_id):
                    raise ValueError('iOS Google Sign-In settings do not match the selected Firebase plist.')
            return

        if args.platform == 'ios':
            info = plistlib.loads(path.read_bytes())
            path.with_name('GoogleSignIn.xcconfig').write_text(
                f"PALLIJOB_GOOGLE_CLIENT_ID = {info['CLIENT_ID']}\n"
                f"PALLIJOB_GOOGLE_REVERSED_CLIENT_ID = {info['REVERSED_CLIENT_ID']}\n"
            )
        target = 'ios'
        if args.platform == 'android':
            target = 'appbundle' if args.release and not args.apk else 'apk'
        flags = ['--release'] if args.release else ['--debug']
        if args.platform == 'ios' and not args.release:
            flags.append('--simulator')
        subprocess.run([
            'flutter', 'build', target, '--flavor', args.environment, *flags,
            f'--dart-define=PALLIJOB_ENV={args.environment}',
            f'--dart-define=PALLIJOB_FIREBASE_APP_ID={app_id}',
        ], cwd=ROOT, check=True)
    except (ValueError, KeyError, TypeError, AttributeError, OSError) as error:
        message = str(error) if type(error) is ValueError else 'Invalid or unreadable Firebase registration file.'
        parser.exit(1, f'Firebase configuration error: {message}\n')
    except subprocess.CalledProcessError as error:
        parser.exit(error.returncode, 'Flutter build failed.\n')


if __name__ == '__main__':
    main()
