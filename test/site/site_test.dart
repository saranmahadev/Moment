import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The project's site (site/, published to Firebase Hosting) keeps the app's
/// own promise: it loads nothing from anyone else's server. Fonts, images
/// and the film are all in the repository; the only outside addresses are
/// links a person chooses to follow.
void main() {
  final page = File('site/index.html');
  final html = page.existsSync() ? page.readAsStringSync() : '';

  /// Every address the page would fetch by itself: src, srcset, poster,
  /// stylesheet and icon links, and url(...) in its styles.
  Iterable<String> loaded() sync* {
    for (final match in RegExp(
      r'''(?:src|poster)\s*=\s*"([^"]+)"''',
    ).allMatches(html)) {
      yield match.group(1)!;
    }
    for (final match in RegExp(r'srcset\s*=\s*"([^"]+)"').allMatches(html)) {
      for (final candidate in match.group(1)!.split(',')) {
        yield candidate.trim().split(RegExp(r'\s+')).first;
      }
    }
    for (final match in RegExp(
      r'''<link[^>]+href\s*=\s*"([^"]+)"''',
    ).allMatches(html)) {
      // The page's own address, for search engines: named, never fetched.
      if (match.group(0)!.contains('rel="canonical"')) continue;
      yield match.group(1)!;
    }
    for (final match in RegExp(
      r'''url\(\s*["']?([^"')]+)["']?\s*\)''',
    ).allMatches(html)) {
      yield match.group(1)!;
    }
  }

  test('the site exists, with a title and a description', () {
    expect(page.existsSync(), isTrue);
    expect(html, contains('<title>'));
    expect(html, contains('name="description"'));
    expect(html, contains('name="viewport"'));
  });

  test('it loads nothing from another server', () {
    final outside = loaded().where((url) => url.contains('//')).toList();

    expect(outside, isEmpty);
    expect(html, isNot(contains('<script src="http')));
  });

  test('every file it loads is in the repository', () {
    final missing = [
      for (final url in loaded().toSet())
        if (!url.startsWith('data:') &&
            !url.startsWith('#') &&
            !File('site/${url.split('#').first.split('?').first}').existsSync())
          url,
    ];

    expect(loaded(), isNotEmpty);
    expect(missing, isEmpty);
  });

  test('it links to the source, the releases and the licence', () {
    expect(html, contains('https://github.com/saranmahadev/Moment'));
    expect(html, contains('/releases/latest'));
    expect(html, contains('>MIT</a>'));
  });

  test('it is honest about the one thing that uses the internet', () {
    expect(html, contains('Look up place names'));
    expect(html, isNot(contains('no internet permission')));
  });

  test('a workflow publishes the site to Firebase Hosting', () {
    final workflow = File('.github/workflows/site.yml').readAsStringSync();

    expect(workflow, contains('action-hosting-deploy'));
    expect(
      File('firebase.json').readAsStringSync(),
      contains('"public": "site"'),
    );
  });

  test('it is published at moment.saranmahadev.in', () {
    expect(html, contains('href="https://moment.saranmahadev.in/"'));
    expect(
      File('firebase.json').readAsStringSync(),
      contains('"site": "moment-saranmahadev"'),
    );
  });

  group('the film', () {
    final timeline = File('design/video/timeline.js').readAsStringSync();
    final script = File('design/video/narration.json').readAsStringSync();
    final film = File('design/video/moment.html').readAsStringSync();
    final captions = File('site/media/moment.vtt').readAsStringSync();

    test('has captions, offered by the site', () {
      expect(captions, startsWith('WEBVTT'));
      expect(html, contains('kind="captions"'));
      expect(html, contains('media/moment.vtt'));
    });

    test('every line of the script is in the captions, word for word', () {
      final lines = RegExp(
        r'"say":\s*"([^"]+)"',
      ).allMatches(script).map((match) => match.group(1)!).toList();

      expect(lines, isNotEmpty);
      for (final line in lines) {
        expect(captions, contains(line));
      }
    });

    test('every scene of the script exists in the film and the timeline', () {
      final scenes = RegExp(
        r'"id":\s*"(\w+)"',
      ).allMatches(script).map((match) => match.group(1)!).toList();

      expect(scenes, hasLength(9));
      for (final scene in scenes) {
        expect(film, contains('<section id="$scene"'), reason: scene);
        expect(timeline, contains('"id": "$scene"'), reason: scene);
      }
    });

    test('says plainly that the narration is a synthetic voice', () {
      expect(html, contains('synthetic voice'));
    });

    test('keeps the promise it shows: the one exception is spoken too', () {
      expect(script, contains('place names online'));
      expect(script, contains('stays off unless you turn it on'));
    });
  });
}
