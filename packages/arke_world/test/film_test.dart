import 'dart:convert';
import 'dart:io';

import 'package:arke_world/arke_world.dart';
import 'package:test/test.dart';

// SPEC-058 R-104, R-105; P30: these fixtures are written by ArkeStudio's contracts
// (scripts/film-fixtures.ts) and copied here verbatim, so both readers agree on every verdict and on
// what a film document holds.
final _fixtures = '${Directory.current.path}/test/fixtures/film';

String _read(String name) => File('$_fixtures/$name').readAsStringSync();

Map<String, WorldAsset> _assets() => {
  for (final MapEntry(:key, value: raw) in (jsonDecode(_read('assets.json')) as Map<String, Object?>).entries)
    if (raw case {'path': final String path, 'mediaType': final String mediaType, 'byteLength': final int byteLength, 'sha256': final String sha256})
      key: WorldAsset(path: path, mediaType: mediaType, byteLength: byteLength, sha256: sha256),
};

void main() {
  group('the shared film cases (SPEC-058 R-104, R-105)', () {
    final cases = (jsonDecode(_read('cases.json')) as Map<String, Object?>)['cases']! as List<Object?>;
    for (final raw in cases.cast<Map<String, Object?>>()) {
      final file = raw['file']! as String;
      test(file, () {
        if (raw['reader'] == 'manifest') {
          final read = readWorldManifest(_read(file));
          _verdict(raw['expect']! as String, read is WorldManifestRefused ? read.refusal : null, read is WorldManifestRefused ? read.reason : null);
          if (read case WorldManifestOk(:final manifest)) {
            expect(manifest.alone, isTrue);
            final production = manifest.productions.single;
            expect((production.film, production.picture, production.tall), (raw['film'], raw['picture'], raw['tall']));
          }
          return;
        }
        final read = readFilm(_read(file), _assets());
        _verdict(raw['expect']! as String, read is FilmRefused ? read.refusal : null, read is FilmRefused ? read.reason : null);
        if (read case FilmOk(:final document)) {
          expect(document.length.inMilliseconds, raw['durationMs']);
          expect(document.chapters.map((chapter) => chapter.start.inMilliseconds), raw['starts']);
          expect(document.series?.number, raw['episode']);
          expect(
            document.titles == null ? null : {'startMs': document.titles!.start.inMilliseconds, 'endMs': document.titles!.end.inMilliseconds},
            raw['titles'],
          );
          expect(document.captions, raw['captions']);
          expect(document.reaches?.chapter, raw['reaches']);
          expect(document.people, raw['people']);
        }
      });
    }
  });

  test('a film names every file it shows', () {
    final read = readFilm(_read('episode.json'), _assets());
    expect((read as FilmOk).document.assetIds, {'video', 'captions', 'still-1', 'still-2'});
  });
}

void _verdict(String expected, WorldRefusal? refusal, String? reason) {
  switch (expected) {
    case 'ok':
      expect(refusal, isNull, reason: reason);
    case 'newerArke':
      expect(refusal, WorldRefusal.newerArke, reason: reason);
    case 'notAPackage':
      expect(refusal, WorldRefusal.notAPackage, reason: reason);
  }
}
