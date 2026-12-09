// Renders P30's screens — a series on its world's page, its own page before and after Get, the film
// player upright and turned, the end, and a tablet — and saves PNGs to compare with the design's
// frames. Not a gate, like the other shoot tests, so it runs only when asked:
//
//   SHOOT=1 flutter test test/shoot_p30_test.dart
//
// from apps/arke_player; PNGs in build/shots.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:arke_player/app/router/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'film_fixture.dart';
import 'story_fixture.dart' show designAssets;

final _shoot = Platform.environment['SHOOT'] == '1';

Future<void> _loadFonts() async {
  for (final (family, files) in [
    ('Geist Sans', ['GeistSans-400', 'GeistSans-500', 'GeistSans-600', 'GeistSans-700']),
    ('Jost', ['Jost-200', 'Jost-300', 'Jost-400']),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$file.ttf').readAsBytesSync())));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons');
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent.path;
  final iconFont = File('$artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFont.existsSync()) {
    icons.addFont(Future.value(ByteData.sublistView(iconFont.readAsBytesSync())));
    await icons.load();
  }
}

void main() {
  if (!_shoot) {
    test('shots are taken only with SHOOT=1', () {}, skip: 'set SHOOT=1 to render the screens');
    return;
  }

  setUpAll(_loadFonts);

  Future<void> preload(WidgetTester tester) => tester.runAsync(() async {
    for (final file in Directory(designAssets).listSync().whereType<File>().where((file) => file.uri.pathSegments.last.startsWith('juju'))) {
      for (final provider in <ImageProvider>[FileImage(file), FileImage(File('$designAssets/${file.uri.pathSegments.last}'))]) {
        final loaded = Completer<void>();
        provider
            .resolve(ImageConfiguration.empty)
            .addListener(
              ImageStreamListener((_, _) => loaded.isCompleted ? null : loaded.complete(), onError: (_, _) => loaded.isCompleted ? null : loaded.complete()),
            );
        await loaded.future;
      }
    }
  });

  Future<void> save(WidgetTester tester, GlobalKey key, String name) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 120));
    }
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final png = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      return image.toByteData(format: ui.ImageByteFormat.png);
    });
    File('build/shots/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  }

  const phone = Size(390, 844);
  const turned = Size(844, 390);
  const tablet = Size(1280, 800);
  final world = Routes.worldsWorld(jujuId);
  final page = Routes.production(world, seriesId);
  final player = Routes.open(filmItemId(episode1));
  const at = Duration(minutes: 15, seconds: 41);

  testWidgets('P30a its world', (t) async {
    final key = GlobalKey();
    await preload(t);
    await pumpFilm(t, world, episodes: const [TestEpisode(1)], size: phone, ratio: 2, key: key);
    await save(t, key, 'P30a');
  });
  for (final brightness in Brightness.values) {
    testWidgets('P30b its page, not here yet ${brightness.name}', (t) async {
      final key = GlobalKey();
      await preload(t);
      await pumpFilm(t, page, episodes: const [TestEpisode(1)], size: phone, ratio: 2, brightness: brightness, key: key);
      await save(t, key, 'P30b-${brightness.name}');
    });
  }
  testWidgets('P30c here, further down', (t) async {
    final key = GlobalKey();
    await preload(t);
    await pumpFilm(
      t,
      page,
      episodes: const [TestEpisode(1, here: true, at: at)],
      size: phone,
      ratio: 2,
      key: key,
    );
    await t.drag(find.byType(ListView).first, const Offset(0, -300));
    await save(t, key, 'P30c');
  });
  testWidgets('P30d later on', (t) async {
    final key = GlobalKey();
    await preload(t);
    await pumpFilm(
      t,
      page,
      episodes: const [
        TestEpisode(1, here: true, watched: true),
        TestEpisode(2, here: true, at: Duration(minutes: 20), minutes: 29, picture: 'juju-w-tunde.jpg'),
        TestEpisode(3, minutes: 31, megabytes: 610, picture: 'juju-w-table.jpg'),
      ],
      next: (number: 4, date: DateTime.utc(2027, 1, 23)),
      size: phone,
      ratio: 2,
      key: key,
    );
    await t.drag(find.byType(ListView).first, const Offset(0, -540));
    await save(t, key, 'P30d');
  });
  testWidgets('P30e held upright', (t) async {
    final key = GlobalKey();
    await preload(t);
    await pumpFilm(
      t,
      player,
      episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 7, seconds: 8))],
      size: phone,
      ratio: 2,
      reel: PictureFilm(picture: 'juju-film-club.jpg'),
      key: key,
    );
    await save(t, key, 'P30e');
  });
  testWidgets('P30f the titles', (t) async {
    final key = GlobalKey();
    await preload(t);
    await pumpFilm(
      t,
      player,
      episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 2, seconds: 22))],
      size: turned,
      ratio: 2,
      reel: PictureFilm(picture: 'juju-film-titles.jpg'),
      key: key,
    );
    await t.pump(const Duration(seconds: 3));
    await save(t, key, 'P30f');
  });
  testWidgets('P30g turned, a tap; P30h its chapters', (t) async {
    final key = GlobalKey();
    await preload(t);
    await pumpFilm(
      t,
      player,
      episodes: const [TestEpisode(1, here: true, at: at)],
      size: turned,
      ratio: 2,
      reel: PictureFilm(picture: 'juju-film-suya.jpg'),
      key: key,
    );
    await save(t, key, 'P30g');
    await t.tap(find.byTooltip('Chapters'));
    await save(t, key, 'P30h');
  });
  testWidgets('P30h upright: its chapters in a sheet', (t) async {
    final key = GlobalKey();
    await preload(t);
    await pumpFilm(
      t,
      player,
      episodes: const [TestEpisode(1, here: true, at: at)],
      size: phone,
      ratio: 2,
      reel: PictureFilm(picture: 'juju-film-suya.jpg'),
      key: key,
    );
    await save(t, key, 'P30e-suya');
    await t.tap(find.byTooltip('Chapters'));
    await t.pump(const Duration(milliseconds: 400));
    await save(t, key, 'P30h-upright');
  });
  testWidgets('P30i the next one', (t) async {
    final key = GlobalKey();
    await preload(t);
    final heard = await pumpFilm(
      t,
      player,
      episodes: const [
        TestEpisode(1, here: true, at: at),
        TestEpisode(2, here: true, minutes: 29, picture: 'juju-w-tunde.jpg'),
      ],
      size: turned,
      ratio: 2,
      key: key,
    );
    heard.reel.end();
    await t.pump();
    await t.pump(const Duration(seconds: 4));
    await save(t, key, 'P30i');
  });
  testWidgets('P30j caught up', (t) async {
    final key = GlobalKey();
    await preload(t);
    final heard = await pumpFilm(
      t,
      player,
      episodes: const [TestEpisode(1, here: true, at: at)],
      size: phone,
      ratio: 2,
      key: key,
    );
    heard.reel.end();
    await t.pump();
    await save(t, key, 'P30j');
  });
  testWidgets('P30k a tablet', (t) async {
    final key = GlobalKey();
    await preload(t);
    await pumpFilm(
      t,
      page,
      episodes: const [
        TestEpisode(1, here: true, watched: true),
        TestEpisode(2, here: true, at: Duration(minutes: 20), minutes: 29, picture: 'juju-w-tunde.jpg'),
        TestEpisode(3, minutes: 31, megabytes: 610, picture: 'juju-w-table.jpg'),
      ],
      next: (number: 4, date: DateTime.utc(2027, 1, 23)),
      size: tablet,
      ratio: 1,
      key: key,
    );
    await save(t, key, 'P30k');
  });
  for (final (name, size) in [('fold', const Size(984, 1092)), ('tabletup', const Size(800, 1280))]) {
    testWidgets('its page on a $name', (t) async {
      final key = GlobalKey();
      await preload(t);
      await pumpFilm(t, page, episodes: const [TestEpisode(1)], size: size, ratio: 1, key: key);
      await save(t, key, 'P30-$name');
    });
  }
}
