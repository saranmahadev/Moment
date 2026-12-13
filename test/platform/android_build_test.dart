import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What the Android build file has to say for Moment to be published on
/// Google Play. The values are checked again on the built APK by
/// tool/release_check.dart; these catch a change before anything is built.
void main() {
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('the app ID is the permanent Play ID', () {
    // Play never lets an app ID change after the first upload.
    expect(gradle, contains('applicationId = "in.saranmahadev.moment"'));
  });

  test('the app targets Android 16 (API 36) or newer', () {
    // Play has required API 36 for new apps and updates since 31 Aug 2026.
    expect(gradle, contains('targetSdk = maxOf(flutter.targetSdkVersion, 36)'));
    expect(
      gradle,
      contains('compileSdk = maxOf(flutter.compileSdkVersion, 36)'),
    );
  });

  test('release builds are signed with the release key when it is given', () {
    // The Release workflow unpacks the key and points this variable at it,
    // so the APKs and the Play bundle are signed by Gradle with one key.
    expect(gradle, contains('System.getenv("MOMENT_KEYSTORE_PATH")'));
    expect(gradle, contains('signingConfigs.getByName("release")'));
  });

  test('without a key, release builds still build, with the debug key', () {
    // Local `flutter run --release` and forks without the secrets keep
    // working; tool/release_check.dart refuses a final release signed so.
    expect(gradle, contains('signingConfigs.getByName("debug")'));
  });
}
