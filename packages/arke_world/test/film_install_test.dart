import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:arke_library/arke_library.dart';
import 'package:arke_publication/arke_publication.dart';
import 'package:arke_world/arke_world.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

// SPEC-058 R-104 – R-108, Player P30: a film, or an episode of a series, published on its own. It comes
// only when asked for, alone, whether or not its world is here; and the list writes a series' episodes
// as productions a Player from before films still reads, gathered here into one title.
final _media = '${Directory.current.path}/../arke_media/test/fixtures';
final _fixtures = '${Directory.current.path}/test/fixtures/film';

class _Server {
  _Server._(this._server);
  final HttpServer _server;
  final files = <String, List<int>>{};
  final asked = <String>[];

  /// Holds a file's download until it is completed.
  final held = <String, Completer<void>>{};

  Uri url(String path) => Uri.parse('http://127.0.0.1:${_server.port}/$path');

  static Future<_Server> start() async {
    final server = _Server._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    server._server.listen((request) async {
      final path = request.uri.path.substring(1);
      server.asked.add(path);
      if (server.held[path] case final hold?) await hold.future;
      final body = server.files[path];
      final response = request.response;
      if (body == null) {
        response.statusCode = HttpStatus.notFound;
      } else {
        response.contentLength = body.length;
        response.add(body);
      }
      await response.close();
    });
    return server;
  }

  Future<void> close() => _server.close(force: true);
}

void main() {
  late Directory dir;
  late LibraryStore store;
  late _Server server;
  late WorldInstaller installer;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('arke_film_');
    store = LibraryStore(Directory('${dir.path}/library'));
    await store.load();
    server = await _Server.start();
    installer = WorldInstaller(store: store, freeBytes: (_) async => null);
  });
  tearDown(() async {
    await server.close();
    await store.close();
    await dir.delete(recursive: true);
  });

  /// The world's edition: one book.
  Future<CataloguePackage> edition(String label) async {
    final zip = '${dir.path}/edition-$label.zip';
    await packWorld(
      WorldSpec(
        id: 'the-undersong',
        edition: label,
        name: 'The Undersong',
        productions: [ProductionSpec(id: 'the-ledger-of-nights', title: 'The Ledger of Nights', book: '$_media/book.epub')],
      ),
      zip,
    );
    final bytes = File(zip).readAsBytesSync();
    server.files['edition-$label.zip'] = bytes;
    return CataloguePackage(
      url: server.url('edition-$label.zip'),
      byteLength: bytes.length,
      sha256: sha256.convert(bytes).toString(),
      edition: label,
      fingerprint: editionFingerprint(readWorldPackage(zip)),
    );
  }

  /// Saltlight's first episode as the Studio writes it: the shared fixtures, over a real MP4. With
  /// [document], another film document.
  Future<CatalogueFilm> film(String label, {String document = 'episode.json', int cover = 1, List<int>? video, String id = 'saltlight-1'}) async {
    final manifest = jsonDecode(File('$_fixtures/world-film.json').readAsStringSync().replaceFirst('"saltlight-1"', '"$id"')) as Map<String, Object?>;
    final inventory = jsonDecode(File('$_fixtures/assets.json').readAsStringSync()) as Map<String, Object?>;
    final text = File('$_fixtures/$document').readAsStringSync();
    final named = <String, Object?>{
      ...manifest['assets']! as Map<String, Object?>,
      for (final id in ['still-1', 'still-2', 'captions'])
        if (text.contains('"$id"')) id: inventory[id],
    };
    final files = <String, List<int>>{
      for (final MapEntry(:key, :value) in named.entries)
        (value! as Map<String, Object?>)['path']! as String: switch (key) {
          'film' => utf8.encode(text),
          'video' => video ?? File('$_media/reel.mp4').readAsBytesSync(),
          'captions' => utf8.encode('WEBVTT\n\n00:01.000 --> 00:02.000\nThe tide is lower than it has ever been.\n'),
          _ => [0xff, 0xd8, key.length, cover],
        },
    };
    final assets = {
      for (final MapEntry(:key, :value) in named.entries)
        key: {
          ...value! as Map<String, Object?>,
          'byteLength': files[(value as Map<String, Object?>)['path']]!.length,
          'sha256': sha256.convert(files[value['path']]!).toString(),
        },
    };
    final archive = Archive()
      ..add(
        ArchiveFile.bytes(worldManifestFile, utf8.encode(jsonEncode({...manifest, 'edition': label, 'assets': assets})))..compression = CompressionType.none,
      );
    for (final MapEntry(:key, :value) in files.entries) {
      archive.add(ArchiveFile.bytes(key, value)..compression = CompressionType.none);
    }
    final zip = '${dir.path}/film-$label.zip';
    File(zip).writeAsBytesSync(ZipEncoder().encode(archive));
    final bytes = File(zip).readAsBytesSync();
    server.files['film-$label.zip'] = bytes;
    return CatalogueFilm(
      url: server.url('film-$label.zip'),
      byteLength: bytes.length,
      sha256: sha256.convert(bytes).toString(),
      edition: label,
      fingerprint: editionFingerprint(readWorldPackage(zip)),
      version: 1,
    );
  }

  CatalogueProduction episode(CatalogueFilm pin, {int number = 1}) => CatalogueProduction(
    title: 'Saltlight: Episode $number',
    kind: 'Film · 28 m',
    id: 'saltlight-$number',
    film: pin,
    episode: (series: 'saltlight', number: number),
  );
  CatalogueWorld listed(CataloguePackage edition, CatalogueFilm pin) => CatalogueWorld(
    id: 'the-undersong',
    name: 'The Undersong',
    logline: 'A drowned god still sings beneath the harbour.',
    productions: [
      const CatalogueProduction(title: 'The Ledger of Nights', kind: 'Book', id: 'the-ledger-of-nights'),
      CatalogueProduction(title: 'Saltlight', kind: 'Series · 1 episode', id: 'saltlight', episodes: [episode(pin)]),
    ],
    package: edition,
  );
  LibraryProduction? held() => store.worlds.single.productions.where((production) => production.id == 'saltlight-1').firstOrNull;

  test('Start on its world never brings it, and nothing asks for it later (P30 rule 4, call 60)', () async {
    final world = listed(await edition('2026-10-22'), await film('2026-12-09'));
    expect(world.downloadBytes, world.package!.byteLength);
    await installer.install(world);
    expect(held(), isNull);
    expect(missingProductions(world, store.worlds.single), isEmpty);
    expect(server.asked, ['edition-2026-10-22.zip']);
  });

  test('Get brings the episode alone, as an item that plays and keeps a place (R-107)', () async {
    final pin = await film('2026-12-09');
    final world = listed(await edition('2026-10-22'), pin);
    await installer.install(world);
    await installer.installProduction(world, episode(pin));
    final made = held()!;
    expect(made.film!.item, 'the-undersong.saltlight-1.film');
    expect(made.film!.length, const Duration(milliseconds: 1666000));
    expect(made.film!.series, (id: 'saltlight', title: 'Saltlight', number: 1));
    expect(made.film!.reaches, (production: 'the-ledger-of-nights', chapter: 3));
    expect(File(store.resolve(made.film!.tall!)).existsSync(), isTrue);
    final item = store.items.singleWhere((item) => item.id == made.film!.item);
    expect((item.format, item.worldId, item.duration), (FileFormat.mp4, 'the-undersong', made.film!.length));
    expect(item.chapters.map((chapter) => chapter.title), ['The harbour', 'Low water', 'The light']);
    expect(File(store.resolve(item.captions!)).existsSync(), isTrue);
    expect(File(store.resolve(item.file)).existsSync(), isTrue);
    // And the library reads it back as it wrote it.
    final again = LibraryStore(store.root);
    await again.load();
    expect(again.worlds.single.productions.last.film!.series?.number, 1);
    expect(again.worlds.single.productions.last.itemIds, [item.id]);
    await again.close();
  });

  test('got before its world, it comes alone, and Start still brings the rest with it kept (R-107)', () async {
    final pin = await film('2026-12-09');
    final world = listed(await edition('2026-10-22'), pin);
    await installer.installProduction(world, episode(pin));
    expect(server.asked, ['film-2026-12-09.zip']);
    expect(store.worlds.single.withoutEdition, isTrue);
    expect((store.worlds.single.name, store.worlds.single.logline), ('The Undersong', 'A drowned god still sings beneath the harbour.'));
    expect(missingProductions(world, store.worlds.single), isEmpty);
    await store.keepPlace(held()!.film!.item, Place(position: const Duration(minutes: 5), progress: 0.2, updatedAt: DateTime.utc(2026, 12, 9)));

    await installer.update(world);
    expect(store.worlds.single.withoutEdition, isFalse);
    expect(store.worlds.single.productions.map((production) => production.id), ['the-ledger-of-nights', 'saltlight-1']);
    final item = store.items.singleWhere((item) => item.id == held()!.film!.item);
    expect(item.position, const Duration(minutes: 5));
    expect(File(store.resolve(item.file)).existsSync(), isTrue);
  });

  test('a new package of it is its Update, and keeps the place', () async {
    final first = await film('2026-12-09');
    final world = listed(await edition('2026-10-22'), first);
    await installer.install(world);
    await installer.installProduction(world, episode(first));
    await store.keepPlace(held()!.film!.item, Place(position: const Duration(minutes: 5), progress: 0.2, updatedAt: DateTime.utc(2026, 12, 9)));
    final second = await film('2026-12-10', cover: 2);
    final newer = listed(world.package!, second);
    expect(productionUpdates(newer, store.worlds.single).map((production) => production.id), ['saltlight-1']);
    await installer.installProduction(newer, episode(second));
    expect(productionUpdates(newer, store.worlds.single), isEmpty);
    expect(store.items.singleWhere((item) => item.id == held()!.film!.item).position, const Duration(minutes: 5));
  });

  test('a video that cannot be read is not an Arke package, and nothing is kept', () async {
    final pin = await film('2026-12-09', video: [1, 2, 3]);
    final world = listed(await edition('2026-10-22'), pin);
    await expectLater(installer.installProduction(world, episode(pin)), throwsA(isA<NotAPackage>()));
    expect(store.worlds, isEmpty);
    expect(store.items, isEmpty);
  });

  test('listed beside the story an older Player plays, it is the film that comes', () async {
    final pin = await film('2026-12-09');
    final both = CatalogueProduction(
      title: 'Saltlight: Episode 1',
      kind: 'Film · 28 m',
      id: 'saltlight-1',
      film: pin,
      story: CatalogueStory(url: server.url('story.zip'), byteLength: 1, sha256: 'a' * 64, edition: 'x', fingerprint: 'b' * 64, version: 1),
    );
    final world = CatalogueWorld(id: 'the-undersong', name: 'The Undersong', productions: [both], package: await edition('2026-10-22'));
    await installer.install(world);
    expect(server.asked, ['edition-2026-10-22.zip'], reason: 'nor is the story fetched, now the film can be');
    await installer.installProduction(world, both);
    expect(held()!.film, isNotNull);
  });

  test('a story under the film’s key is refused', () async {
    final pin = await film('2026-12-09');
    final wrong = CatalogueProduction(title: 'Saltlight', kind: 'Book', id: 'saltlight-1', package: pin);
    final world = CatalogueWorld(id: 'the-undersong', name: 'The Undersong', productions: [wrong], package: await edition('2026-10-22'));
    await expectLater(installer.install(world), throwsA(isA<NotAPackage>()));
    expect(store.worlds, isEmpty);
  });

  test('removed, its files and item go and its world stays; its saves are kept', () async {
    final pin = await film('2026-12-09');
    final world = listed(await edition('2026-10-22'), pin);
    final before = (await installer.install(world)).byteLength;
    await installer.installProduction(world, episode(pin));
    await store.keepStory('the-undersong', 'saltlight-1', {'watched': true});
    final folder = Directory(store.resolve(held()!.package!.folder));
    await store.removeProduction('the-undersong', 'saltlight-1');
    expect(held(), isNull);
    expect(folder.existsSync(), isFalse);
    expect(store.items.where((item) => item.id.contains('saltlight')), isEmpty);
    expect(store.worlds.single.byteLength, before);
    expect(store.stories['the-undersong/saltlight-1'], {'watched': true});
  });

  test('the last of a world that only ever held it takes the world with it', () async {
    final pin = await film('2026-12-09');
    final world = listed(await edition('2026-10-22'), pin);
    await installer.installProduction(world, episode(pin));
    await store.keepStory('the-undersong', 'saltlight-1', {'watched': true});
    await store.reveal('the-undersong', 'the-ledger-of-nights', 3);
    await store.removeProduction('the-undersong', 'saltlight-1');
    expect(store.worlds, isEmpty);
    expect(store.revealed['the-undersong'], {'the-ledger-of-nights': 3}, reason: 'what is revealed stays revealed');
    expect(store.worldDirectory('the-undersong').existsSync(), isFalse);
    expect(store.stories['the-undersong/saltlight-1'], {'watched': true});
  });

  group('two on their way at once', () {
    const book = 'the-undersong.the-ledger-of-nights.book';
    Place place(int minutes) => Place(
      position: Duration(minutes: minutes),
      progress: 0.2,
      updatedAt: DateTime.utc(2026, 12, 9),
    );

    /// Waits until the server has been asked for a file.
    Future<void> asked(String path) async {
      while (!server.asked.contains(path)) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    void whole() {
      expect(store.worlds.single.withoutEdition, isFalse);
      expect(store.worlds.single.productions.map((production) => production.id), ['the-ledger-of-nights', 'saltlight-1']);
      for (final item in store.items) {
        expect(File(store.resolve(item.file)).existsSync(), isTrue, reason: item.id);
      }
      expect(store.items.map((item) => item.id), containsAll([book, held()!.film!.item]));
    }

    test('its world arrives first: the film joins it, and the book keeps its place', () async {
      final pin = await film('2026-12-09');
      final world = listed(await edition('2026-10-22'), pin);
      final hold = server.held['film-2026-12-09.zip'] = Completer<void>();
      final getting = installer.installProduction(world, episode(pin));
      await asked('film-2026-12-09.zip');
      await installer.install(world);
      await store.keepPlace(book, place(9));
      hold.complete();
      await getting;
      whole();
      expect(store.items.singleWhere((item) => item.id == book).position, const Duration(minutes: 9));
    });

    test('the film arrives first: its world brings the rest, and the film keeps its place', () async {
      final pin = await film('2026-12-09');
      final world = listed(await edition('2026-10-22'), pin);
      final hold = server.held['edition-2026-10-22.zip'] = Completer<void>();
      final starting = installer.install(world);
      await asked('edition-2026-10-22.zip');
      await installer.installProduction(world, episode(pin));
      await store.keepPlace(held()!.film!.item, place(5));
      hold.complete();
      await starting;
      whole();
      expect(store.items.singleWhere((item) => item.id == held()!.film!.item).position, const Duration(minutes: 5));
    });

    test('two episodes, with nothing of their world here: both stay', () async {
      final (one, two) = (await film('one'), await film('two', id: 'saltlight-2'));
      final world = listed(await edition('2026-10-22'), one);
      await Future.wait([installer.installProduction(world, episode(one)), installer.installProduction(world, episode(two, number: 2))]);
      expect(store.worlds.single.productions.map((production) => production.id), unorderedEquals(['saltlight-1', 'saltlight-2']));
      expect(store.items.length, 2);
      for (final item in store.items) {
        expect(File(store.resolve(item.file)).existsSync(), isTrue, reason: item.id);
      }
    });

    test('one removed while the next downloads stays removed, and the next is whole', () async {
      final (one, two) = (await film('one'), await film('two', id: 'saltlight-2'));
      final world = listed(await edition('2026-10-22'), one);
      await installer.installProduction(world, episode(one));
      final hold = server.held['film-two.zip'] = Completer<void>();
      final getting = installer.installProduction(world, episode(two, number: 2));
      await asked('film-two.zip');
      await store.removeProduction('the-undersong', 'saltlight-1');
      hold.complete();
      await getting;
      expect(store.worlds.single.productions.map((production) => production.id), ['saltlight-2']);
      expect(File(store.resolve(store.items.single.file)).existsSync(), isTrue);
    });

    test('pressed twice, it is added once', () async {
      final pin = await film('2026-12-09');
      final world = listed(await edition('2026-10-22'), pin);
      await Future.wait([installer.installProduction(world, episode(pin)), installer.installProduction(world, episode(pin))]);
      expect(store.worlds.single.productions.map((production) => production.id), ['saltlight-1']);
      expect(store.worlds.single.byteLength, lessThan(pin.byteLength * 2));
    });
  });

  test('Start on a world here only for its film brings the world', () async {
    final pin = await film('2026-12-09');
    final world = listed(await edition('2026-10-22'), pin);
    await installer.installProduction(world, episode(pin));
    await installer.install(world);
    expect(store.worlds.single.productions.map((production) => production.id), ['the-ledger-of-nights', 'saltlight-1']);
  });

  test('its world added from a file keeps the film and its place', () async {
    final pin = await film('2026-12-09');
    final world = listed(await edition('2026-10-22'), pin);
    await installer.installProduction(world, episode(pin));
    await store.keepPlace(held()!.film!.item, Place(position: const Duration(minutes: 5), progress: 0.2, updatedAt: DateTime.utc(2026, 12, 9)));
    final zip = File('${dir.path}/edition-2026-10-22.zip');
    await installer.commit(await installer.prepareFile(size: zip.lengthSync(), open: zip.openRead));
    expect(store.worlds.single.productions.map((production) => production.id), ['the-ledger-of-nights', 'saltlight-1']);
    final item = store.items.singleWhere((item) => item.id == held()!.film!.item);
    expect(item.position, const Duration(minutes: 5));
    expect(File(store.resolve(item.file)).existsSync(), isTrue);
  });

  group('a series in Arke’s list (R-106, P30 rule 1)', () {
    Map<String, Object?> pin(String digit) => {
      'url': 'https://example.org/$digit.zip',
      'byteLength': 10,
      'sha256': digit * 64,
      'edition': '2026-12-09',
      'fingerprint': digit * 64,
      'version': 1,
    };
    Map<String, Object?> listedEpisode(int number) => {
      'id': 'saltlight-$number',
      'title': 'Saltlight: Episode $number',
      'kind': 'Film · 28 m',
      'picture': 'assets/$number.jpg',
      'tall': 'assets/$number-tall.jpg',
      'film': pin('$number'),
      'series': {'id': 'saltlight', 'number': number},
    };
    final book = {'id': 'the-ledger-of-nights', 'title': 'Saltlight', 'kind': 'Book', 'picture': 'assets/book.jpg'};
    Catalogue read(List<Object?> productions, Object? series, {int serial = 2}) => parseCatalogue(
      jsonEncode({
        'version': 2,
        'serial': serial,
        'worlds': [
          {'id': 'the-undersong', 'name': 'The Undersong', 'productions': productions, 'series': ?series},
        ],
      }),
    );
    const named = {
      'id': 'saltlight',
      'title': 'Saltlight',
      'pins': {
        'tall': {'url': 'https://example.org/t.jpg', 'byteLength': 10, 'sha256': 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc'},
      },
      'trailer': {'url': 'https://example.org/t.mp4', 'byteLength': 10, 'sha256': 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd'},
      'next': {'number': 3, 'date': '2027-01-23'},
    };

    test('is one title where its first episode was, its episodes inside it in order', () {
      final world = read([listedEpisode(2), book, listedEpisode(1)], [named]).worlds.single;
      expect(world.productions.map((production) => production.id), ['saltlight', 'the-ledger-of-nights']);
      final series = world.productions.first;
      expect((series.title, series.kind, series.isFilm), ('Saltlight', 'Series · 2 episodes', true));
      expect(series.episodes.map((episode) => episode.id), ['saltlight-1', 'saltlight-2']);
      expect(series.tallPin?.url.path, '/t.jpg');
      expect(series.picture, 'assets/1.jpg', reason: 'its first episode’s, when it names none');
      expect(series.trailer?.byteLength, 10);
      expect(series.next, (number: 3, date: DateTime.utc(2027, 1, 23)));
      expect((series.alone, series.pin), (null, null));
      expect(world.startsAt?.id, 'the-ledger-of-nights', reason: 'Start brings no film');
      expect(pinsOf([world]).map((pin) => pin.url.path), contains('/t.jpg'));
    });

    test('with none out yet it shows once it has a date, and not before', () {
      expect(read([book], [named]).worlds.single.productions.map((production) => production.id), ['the-ledger-of-nights', 'saltlight']);
      expect(
        read(
          [book],
          [
            {'id': 'saltlight', 'title': 'Saltlight'},
          ],
        ).worlds.single.productions,
        hasLength(1),
      );
    });

    test('an episode of a series the list does not name stands alone', () {
      final world = read([book, listedEpisode(1)], null).worlds.single;
      expect(world.productions.map((production) => (production.id, production.isSeries)), [('the-ledger-of-nights', false), ('saltlight-1', false)]);
    });

    test('in a version this Player does not play says Update app only when every episode is', () {
      final newer = {
        ...listedEpisode(1),
        'film': {...pin('1'), 'version': 999},
      };
      expect(read([newer], [named]).worlds.single.productions.single.needsNewerApp, isTrue);
      expect(read([newer, listedEpisode(2)], [named]).worlds.single.productions.single.needsNewerApp, isFalse);
    });

    test('a newer list keeps the app’s own pictures, by id, so a book of the same title keeps its own', () {
      final shipped = read([book, listedEpisode(1)], [named], serial: 1);
      final fetched = read(
        [
          {...book, 'picture': 'assets/unknown.jpg'},
          listedEpisode(1),
          listedEpisode(2),
        ],
        [named],
      );
      final world = newestCatalogue(shipped, fetched).worlds.single;
      expect(world.productions.map((production) => production.picture), ['assets/book.jpg', 'assets/1.jpg']);
      expect(world.productions.last.kind, 'Series · 2 episodes');
      expect(world.productions.last.episodes.map((episode) => episode.picture), ['assets/1.jpg', null]);
      expect(world.productions.last.trailer, isNotNull);
    });

    test('a malformed one refuses the list', () {
      for (final bad in <Object?>[
        'saltlight',
        [
          {'id': 'Salt Light', 'title': 'Saltlight'},
        ],
        [
          {'id': 'the-ledger-of-nights', 'title': 'Saltlight'},
        ],
        [
          {'id': 'saltlight', 'title': ' '},
        ],
        [
          {
            ...named,
            'next': {'number': 3, 'date': '2027-02-30'},
          },
        ],
        [
          {
            ...named,
            'trailer': {'url': 'http://example.org/t.mp4', 'byteLength': 10, 'sha256': 'd' * 64},
          },
        ],
        [
          {
            ...named,
            'trailer': {'url': 'https://example.org/t.mp4', 'byteLength': CatalogueTrailer.maxBytes + 1, 'sha256': 'd' * 64},
          },
        ],
      ]) {
        expect(() => read([book], bad), throwsFormatException, reason: '$bad');
      }
      expect(
        () => read([
          {
            ...listedEpisode(1),
            'series': {'id': 'saltlight', 'number': 0},
          },
        ], null),
        throwsFormatException,
      );
    });
  });
}
