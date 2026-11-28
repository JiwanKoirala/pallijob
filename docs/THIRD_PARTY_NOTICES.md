# Third-party notices

The Flutter launcher icons, iOS launch images, and Web icon assets included
with the app were matched against the Flutter SDK app template and
[`flutter_template_images`](https://pub.dev/packages/flutter_template_images).
The following notice applies to the upstream template material. It does not
grant a license to PalliJob's own source code.

```text
Copyright 2013 The Flutter Authors. All rights reserved.

Redistribution and use in source and binary forms, with or without modification,
are permitted provided that the following conditions are met:

    * Redistributions of source code must retain the above copyright
      notice, this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above
      copyright notice, this list of conditions and the following
      disclaimer in the documentation and/or other materials provided
      with the distribution.
    * Neither the name of Google Inc. nor the names of its
      contributors may be used to endorse or promote products derived
      from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

Flutter and Dart dependencies retain their own licenses. Refer to
[`pubspec.lock`](../pubspec.lock), the dependency distributions, and the
license notices packaged with the Flutter build. Android Gradle and iOS
CocoaPods and Swift Package Manager dependencies, including Firebase SDKs and
platform translation components, remain subject to their upstream terms.
Check the notices included in each final distributable.

The two README screenshots were captured from the emulator-only PalliJob Web
build before entering an account. The Google sign-in button depicts its
existing provider branding. The learning screens link to HiKorea, Study in
Korea, the Korean law portal, the Ministry of Employment and Labor, and the
Seoul Foreign Resident Center. Those links identify sources and do not grant
redistribution rights over the source sites.


## Publication clearance inventory

| Material | Exact scope | Clearance or notice |
| --- | --- | --- |
| Contributor work | First-party Dart, native integration, Firestore rules, tests, and documentation committed by the team | Confirm contributor and any institutional permission to publish the work. |
| Workplace learning | [All 20 learning articles](../lib/screens/student/learning/learning_articles.dart) and [interview prompts and sample answers](../lib/screens/student/interview_practice_data.dart) | Confirm the authored summaries, translations, phrases, and examples can be redistributed. For any text adapted or copied from a source, record its terms and attribution or replace it with original wording. |
| Visa and work guidance | [Visa eligibility explanations](../lib/screens/student/student_visa_eligibility_screen.dart) and [work information and FAQ](../lib/screens/student/student_work_information_screen.dart) | Review the inline summaries and translations for the same rights. The official URLs themselves are references. |
| Flutter template images | `android/app/src/main/res/mipmap-*/ic_launcher.png`, `ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png`, `ios/Runner/Assets.xcassets/LaunchImage.imageset/*.png`, `macos/Runner/Assets.xcassets/AppIcon.appiconset/*.png`, `web/favicon.png`, `web/icons/*.png`, and `windows/runner/resources/app_icon.ico` | All 36 tracked image files matched the upstream Flutter templates. Keep the applicable notice above. |
| Google sign-in mark | `_GoogleMarkPainter` in [the authentication screen](../lib/screens/auth/auth_screen.dart) and the mark visible in [the Student sign-in screenshot](screenshots/student-sign-in.png) | Confirm use is consistent with Google's sign-in branding requirements. Avoid suggesting Google endorsement. |
| README screenshots | [Role chooser](screenshots/welcome.png) and [Student sign-in](screenshots/student-sign-in.png) | Captured from the local emulator before entering an account. They contain no personal or production data. |
