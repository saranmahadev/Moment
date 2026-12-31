import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart';

/// The images Google Play asks for, in the sizes it accepts.
void main() {
  Image png(String path) => decodePng(File(path).readAsBytesSync())!;

  test('the feature graphic is 1024 x 500 without transparency', () {
    final image = png('docs/store/feature-graphic.png');

    expect((image.width, image.height), (1024, 500));
    expect(image.numChannels, 3);
  });

  test('the icon is 512 x 512 and under 1 MB', () {
    final image = png('docs/store/icon-512.png');

    expect((image.width, image.height), (512, 512));
    expect(File('docs/store/icon-512.png').lengthSync(), lessThan(1024 * 1024));
  });

  test('there are 4 to 8 phone screenshots of 1080 x 1920', () {
    final shots = Directory('docs/store/screenshots')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.png'))
        .toList();

    expect(shots.length, inInclusiveRange(4, 8));
    for (final shot in shots) {
      final image = png(shot.path);
      expect((image.width, image.height), (1080, 1920), reason: shot.path);
    }
  });

  test('the listing texts fit their limits', () {
    final listing = File('docs/store/listing.md').readAsStringSync();
    String section(String title) => listing
        .split(RegExp('^## ', multiLine: true))
        .firstWhere((part) => part.startsWith(title))
        .split('\n')
        .skip(1)
        .join('\n')
        .trim();

    expect(section('Name').length, inInclusiveRange(1, 30));
    expect(section('Short description').length, inInclusiveRange(1, 80));
    expect(section('Full description').length, inInclusiveRange(1, 4000));
  });
}
