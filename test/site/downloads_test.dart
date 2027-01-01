import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Downloads and the changelog on the site.
void main() {
  String read(String path) => File(path).readAsStringSync();
  const apk =
      'https://github.com/saranmahadev/Moment/releases/latest/download/moment.apk';

  test('the site links straight to the newest APK', () {
    expect(read('site/index.html'), contains('href="$apk"'));
    expect(read('.github/workflows/release.yml'), contains('moment.apk'));
  });

  test('the changelog page has every release and the version is current', () {
    final version = RegExp(
      r'^version: (\d+\.\d+\.\d+)',
      multiLine: true,
    ).firstMatch(read('pubspec.yaml'))![1]!;
    final log = read('CHANGELOG.md').split('\n## Before 1.0.0').first;
    final releases = RegExp(
      r'^## (\d+\.\d+\.\d+)',
      multiLine: true,
    ).allMatches(log).map((m) => m[1]!).toList();

    expect(releases.first, version);
    for (final release in releases) {
      expect(read('site/changelog.html'), contains('<h2>$release</h2>'));
    }
    expect(read('site/index.html'), contains('<span data-version>$version<'));
    expect(read('site/index.html'), contains('href="changelog.html"'));
    expect(read('.github/workflows/site.yml'), contains('site_changelog.py'));
  });

  test('the site links to its Terms of Service', () {
    expect(read('site/index.html'), contains('href="terms.html"'));
    expect(read('site/privacy.html'), contains('href="terms.html"'));
    expect(read('site/terms.html'), contains('<h1>Terms of Service</h1>'));
  });
}
