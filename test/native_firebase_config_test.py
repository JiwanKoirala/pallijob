import base64
import importlib.util
import json
import plistlib
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

TOOL = Path(__file__).resolve().parents[1] / 'tool/firebase_native.py'
spec = importlib.util.spec_from_file_location('firebase_native', TOOL)
native = importlib.util.module_from_spec(spec)
spec.loader.exec_module(native)


class NativeConfigurationTest(unittest.TestCase):
    def test_missing_config(self):
        with self.assertRaisesRegex(ValueError, 'Missing Firebase config'):
            native.validate_config('android', 'staging', native.ROOT / 'missing-config.json')

    def test_android_project_package_and_oauth(self):
        project, sender = native.PROJECTS['staging']
        package = native.native_id('staging')
        app_id = f'1:{sender}:android:synthetic'
        client = {
            'client_info': {'mobilesdk_app_id': app_id, 'android_client_info': {'package_name': package}},
            'oauth_client': [
                {'client_type': 1, 'client_id': sender + '-test',
                 'android_info': {'package_name': package, 'certificate_hash': 'test'}},
                {'client_type': 3, 'client_id': sender + '-test'},
            ],
        }
        config = {'project_info': {'project_id': project, 'project_number': sender}, 'client': [client]}
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'google-services.json'
            path.write_text(json.dumps(config))
            self.assertEqual(native.validate_config('android', 'staging', path), app_id)
            with self.assertRaisesRegex(ValueError, 'project or registered package'):
                native.validate_config('android', 'production', path)
            client['client_info']['android_client_info']['package_name'] = native.BASE_ID
            path.write_text(json.dumps(config))
            with self.assertRaisesRegex(ValueError, 'project or registered package'):
                native.validate_config('android', 'staging', path)
            client['client_info']['android_client_info']['package_name'] = package
            client['oauth_client'].pop()
            path.write_text(json.dumps(config))
            with self.assertRaisesRegex(ValueError, 'OAuth clients'):
                native.validate_config('android', 'staging', path)

    def test_ios_plist_and_url_scheme(self):
        project, sender = native.PROJECTS['staging']
        app_id = f'1:{sender}:ios:synthetic'
        config = {
            'PROJECT_ID': project, 'GCM_SENDER_ID': sender,
            'BUNDLE_ID': native.native_id('staging'), 'GOOGLE_APP_ID': app_id,
            'CLIENT_ID': sender + '-test.apps.googleusercontent.com',
            'REVERSED_CLIENT_ID': 'com.googleusercontent.apps.' + sender + '-test',
        }
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'GoogleService-Info.plist'
            path.write_bytes(plistlib.dumps(config))
            self.assertEqual(native.validate_config('ios', 'staging', path), app_id)
            with self.assertRaisesRegex(ValueError, 'project or registered bundle'):
                native.validate_config('ios', 'production', path)
            config['REVERSED_CLIENT_ID'] = 'wrong'
            path.write_bytes(plistlib.dumps(config))
            with self.assertRaisesRegex(ValueError, 'reversed URL scheme'):
                native.validate_config('ios', 'staging', path)

    def test_android_source_set_override_is_rejected(self):
        with tempfile.TemporaryDirectory() as directory, patch.object(native, 'ROOT', Path(directory)):
            staging_path = native.config_path('android', 'staging')
            staging_path.parent.mkdir(parents=True)
            staging_path.touch()
            native.validate_android_source_layout()
            override = staging_path.parent.parent / 'debug' / 'google-services.json'
            override.parent.mkdir()
            override.touch()
            with self.assertRaisesRegex(ValueError, 'outside the two environment'):
                native.validate_android_source_layout()

    def test_native_dart_defines(self):
        app_id = 'validated-app'
        encoded = ','.join(base64.b64encode(value.encode()).decode() for value in [
            'PALLIJOB_ENV=staging', f'PALLIJOB_FIREBASE_APP_ID={app_id}',
        ])
        native.validate_defines(encoded, 'staging', app_id)
        for value, environment, expected_app in [
            ('', 'staging', app_id),
            (encoded, 'production', app_id),
            (encoded, 'staging', 'mismatched'),
            (encoded + ',' + encoded, 'staging', app_id),
        ]:
            with self.assertRaisesRegex(ValueError, 'must match'):
                native.validate_defines(value, environment, expected_app)


if __name__ == '__main__':
    unittest.main()
