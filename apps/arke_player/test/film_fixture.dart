// Na Love or Juju and its film as a series, as P30 draws them: the audiobook, and up to three
// episodes, each listed, here, begun or watched as a test asks. The pictures are the design's; a
// film plays as a still picture, since tests never play. Shared by film_test.dart and
// shoot_p30_test.dart; not a test of its own.
import 'dart:async';
import 'dart:io';

import 'package:arke_library/arke_library.dart';
import 'package:arke_player/app/router/router.dart';
import 'package:arke_player/app/services.dart';
import 'package:arke_player/app/theme/arke_theme.dart';
import 'package:arke_player/features/films/application/films.dart';
import 'package:arke_player/features/parts/application/parts.dart';
import 'package:arke_player/features/players/application/players.dart';
import 'package:arke_player/features/settings/application/settings_controller.dart';
import 'package:arke_player/features/settings/domain/device_settings.dart';
import 'package:arke_player/features/stories/application/stories.dart';
import 'package:arke_player/features/worlds/application/discover.dart';
import 'package:arke_player/features/worlds/application/guides.dart';
import 'package:arke_player/features/worlds/application/worlds.dart';
import 'package:arke_publication/arke_publication.dart';
import 'package:arke_world/arke_world.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'story_fixture.dart' show MemorySaves, designAsset, designAssets;

const jujuId = 'na-love-or-juju';
const seriesId = 'na-love-or-juju-series';
const episode1 = 'na-love-or-juju-episode-1';
const narrationId = 'na-love-or-juju.na-love-or-juju.listening';

String filmItemId(String productionId) => '$jujuId.$productionId.film';

/// Episode 1's document, as published: four chapters and its titles.
const episodeDocument = FilmDocument(
  video: 'video',
  length: Duration(milliseconds: 1666041),
  chapters: [
    FilmChapter(title: 'Prelude', start: Duration.zero, still: 'creek'),
    FilmChapter(title: 'Gold on Gold', start: Duration(milliseconds: 176917), still: 'club'),
    FilmChapter(title: 'Suya at Midnight', start: Duration(milliseconds: 667750), still: 'suya'),
    FilmChapter(title: 'Ofada for Two', start: Duration(milliseconds: 1150208), still: 'kitchen'),
  ],
  titles: (start: Duration(milliseconds: 127917), end: Duration(milliseconds: 176917)),
  series: FilmSeries(id: seriesId, title: 'Na Love or Juju', number: 1),
  reaches: FilmReach(production: jujuId, chapter: 3),
  people: ['ife', 'ade', 'tunde', 'nkechi', 'musa'],
);

/// An episode as a test has it.
class TestEpisode {
  const TestEpisode(
    this.number, {
    this.here = false,
    this.at,
    this.watched = false,
    this.picture = 'juju-film-t-club.jpg',
    this.megabytes = 577,
    this.minutes = 28,
    this.version = 1,
  });
  final int number;
  final bool here;

  /// Where it was left, if it was begun.
  final Duration? at;
  final bool watched;
  final String picture;
  final int megabytes;
  final int minutes;
  final int version;

  String get id => 'na-love-or-juju-episode-$number';
  Duration get length => number == 1 ? episodeDocument.length : Duration(minutes: minutes);
}

String _digest(Object seed) => seed.hashCode.toUnsigned(32).toRadixString(16).padLeft(8, '0').padRight(64, 'a').substring(0, 64);

PicturePin _pictured(String asset) => PicturePin(url: Uri.parse('https://example.org/$asset'), byteLength: 1, sha256: _digest(asset));

CatalogueFilm filmPin(TestEpisode episode, {String? fingerprint}) => CatalogueFilm(
  url: Uri.parse('https://example.org/${episode.id}.zip'),
  byteLength: episode.megabytes * 1000000,
  sha256: 'c' * 64,
  edition: '2026-12-09',
  fingerprint: fingerprint ?? 'd' * 64,
  version: episode.version,
);

CatalogueWorld jujuListed(List<TestEpisode> episodes, {({int number, DateTime date})? next, bool trailer = true, String? fingerprint}) {
  final entries = [
    for (final episode in episodes)
      CatalogueProduction(
        id: episode.id,
        title: 'Na Love or Juju: Episode ${episode.number}',
        kind: 'Film · ${episode.minutes} m',
        picturePin: _pictured(episode.picture),
        film: filmPin(episode, fingerprint: fingerprint),
        episode: (series: seriesId, number: episode.number),
      ),
  ];
  return CatalogueWorld(
    id: jujuId,
    name: 'Na Love or Juju',
    genres: const ['Romance'],
    age: '18+',
    logline: 'Ife cannot make a man want her. She can only make wanting her cost him everything.',
    keyArtPin: _pictured('juju-key-art.jpg'),
    productions: [
      CatalogueProduction(
        id: jujuId,
        title: 'Na love or Juju',
        kind: 'Audiobook · Book · 12 h 28 m',
        picturePin: _pictured('juju-key-art.jpg'),
        tallPin: _pictured('juju-cover-tall.jpg'),
      ),
      if (entries.isNotEmpty || next != null)
        CatalogueProduction(
          id: seriesId,
          title: 'Na Love or Juju',
          kind: 'Series · ${entries.length == 1 ? '1 episode' : '${entries.length} episodes'}',
          picturePin: _pictured('juju-film-t-club.jpg'),
          tallPin: _pictured('juju-film-tall.jpg'),
          episodes: entries,
          next: next,
          trailer: trailer ? CatalogueTrailer(url: Uri.parse('https://example.org/trailer.mp4'), byteLength: 9000000, sha256: 'b' * 64) : null,
        ),
    ],
    package: CataloguePackage(
      url: Uri.parse('https://example.org/juju.zip'),
      byteLength: 1118000000,
      sha256: 'b' * 64,
      edition: '2026-11-28',
      fingerprint: 'e' * 64,
    ),
  );
}

LibraryProduction filmProduction(TestEpisode episode) => LibraryProduction(
  id: episode.id,
  title: 'Na Love or Juju: Episode ${episode.number}',
  picture: episode.picture,
  film: LibraryFilm(
    document: '${episode.id}/film.json',
    item: filmItemId(episode.id),
    length: episode.length,
    series: (id: seriesId, title: 'Na Love or Juju', number: episode.number),
    reaches: episode.number == 1 ? (production: jujuId, chapter: 3) : null,
    tall: 'juju-film-tall.jpg',
  ),
  package: LibraryProductionPackage(
    edition: '2026-12-09',
    fingerprint: 'd' * 64,
    byteLength: episode.megabytes * 1000000,
    installedAt: DateTime.utc(2026, 12, 9),
    folder: 'worlds/$jujuId/_productions/${episode.id}',
  ),
);

/// The world as installed: the audiobook, unless only the film was got ([bookHere] false), and the
/// episodes here.
LibraryWorld jujuWorld(List<TestEpisode> episodes, {bool bookHere = true}) => LibraryWorld(
  id: jujuId,
  edition: bookHere ? '2026-11-28' : '',
  name: 'Na Love or Juju',
  logline: 'Ife cannot make a man want her. She can only make wanting her cost him everything.',
  keyArt: 'juju-key-art.jpg',
  byteLength: 1118000000,
  installedAt: DateTime.utc(2026, 11, 28),
  fingerprint: bookHere ? 'e' * 64 : null,
  productions: [
    if (bookHere) const LibraryProduction(id: jujuId, title: 'Na love or Juju', narration: narrationId, picture: 'juju-key-art.jpg'),
    for (final episode in episodes)
      if (episode.here) filmProduction(episode),
  ],
);

const _chapters = [
  ('Prologue', 0),
  ('Gold on Gold', 6),
  ('Suya at Midnight', 26),
  ('Ofada for Two', 55),
  ('My Friend Ade', 80),
  ('Awolowo Road', 109),
  ('When the Light Went', 138),
];

LibraryItem _narration() => LibraryItem(
  id: narrationId,
  format: FileFormat.listening,
  title: 'Na love or Juju',
  byteLength: 900000000,
  addedAt: DateTime.utc(2026, 11, 28),
  file: 'juju/listening.json',
  cover: 'juju-key-art.jpg',
  duration: const Duration(minutes: 173),
  chapters: [
    for (final (title, start) in _chapters)
      Chapter(
        title: title,
        start: Duration(minutes: start),
        id: 'ch-$start',
      ),
  ],
  worldId: jujuId,
  place: Place(position: const Duration(minutes: 72), progress: 72 / 173, updatedAt: DateTime.utc(2026, 12, 1)),
);

LibraryItem _filmItem(TestEpisode episode) => LibraryItem(
  id: filmItemId(episode.id),
  format: FileFormat.mp4,
  title: 'Na Love or Juju: Episode ${episode.number}',
  byteLength: 576000000,
  addedAt: DateTime.utc(2026, 12, 9),
  file: episode.number == 1 ? 'juju-film-club.jpg' : episode.picture,
  cover: episode.picture,
  duration: episode.length,
  chapters: [
    if (episode.number == 1)
      for (final chapter in episodeDocument.chapters) Chapter(title: chapter.title, start: chapter.start),
  ],
  worldId: jujuId,
  finished: episode.watched && episode.at == null,
  place: episode.at == null
      ? null
      : Place(position: episode.at, progress: episode.at!.inMilliseconds / episode.length.inMilliseconds, updatedAt: DateTime.utc(2026, 12, 9, 12)),
);

const _people = [
  ('ife', 'Ife', 'Kept woman, keeper of men', 'juju-ife.jpg', null),
  ('ade', 'Adeyemi “Ade” Akinola', 'Self-made Lagos man', 'juju-ade.jpg', null),
  ('tunde', 'Tunde', 'The friend who was right', 'juju-tunde.jpg', null),
  ('nkechi', 'Nkechi Obi', 'Ade’s operations manager', 'juju-nkechi.jpg', 2),
  ('musa', 'Musa', 'Ade’s gateman', 'juju-musa.jpg', null),
  ('kemi', 'Kemi', 'Ife’s friend, insurance', 'juju-kemi.jpg', 4),
];

final _guide = WorldGuide(
  guide: Guide(
    productions: [
      GuideProduction(
        id: jujuId,
        title: 'Na love or Juju',
        chapters: [for (var n = 1; n <= 6; n++) GuideChapter(id: 'ch$n', number: n)],
      ),
    ],
    characters: [
      for (final (id, name, role, portrait, after) in _people)
        GuideCharacter(
          id: id,
          name: name,
          role: role,
          portrait: portrait,
          sections: const [],
          after: after == null ? null : GuideAfter(production: jujuId, chapter: 'ch$after', number: after),
        ),
    ],
    places: const [],
    lore: const [],
  ),
  pathOf: designAsset,
);

/// A film shown as a still picture of the length its item says; [end] plays it to its end, as a test
/// needs to reach what follows.
class PictureFilm extends StoryReel {
  PictureFilm({this.length = const Duration(milliseconds: 1666041), this.at = Duration.zero, this.picture});

  @override
  Duration length;
  final String? picture;

  /// Held, it is still opening.
  Completer<void>? opening;
  bool disposed = false;
  Duration at;
  bool _playing = false;
  String? opened;
  final seeks = <Duration>[];
  final _ticks = _Ticks();

  void end() {
    at = length;
    _playing = false;
    _ticks.tick();
  }

  void tick() => _ticks.tick();

  /// As a phone's player ends when its decoder is taken from it.
  void fail() {
    length = Duration.zero;
    at = Duration.zero;
    _playing = false;
    _ticks.tick();
  }

  @override
  Future<void> open(String path) async {
    await opening?.future;
    opened = path;
  }

  @override
  Future<void> seek(Duration to) async {
    seeks.add(to);
    at = to;
    _ticks.tick();
  }

  @override
  Future<void> play() async => _playing = true;
  @override
  Future<void> pause() async {
    _playing = false;
    _ticks.tick();
  }

  @override
  Duration get position => at;
  @override
  bool get playing => _playing;
  @override
  Size get size => const Size(1920, 1080);
  @override
  Listenable get changes => _ticks;
  @override
  Widget view() => Image.file(File(picture == null ? opened! : designAsset(picture!)), key: const ValueKey('reel'), fit: BoxFit.cover);
  @override
  Future<void> dispose() async => disposed = true;
}

class _Ticks extends ChangeNotifier {
  void tick() => notifyListeners();
}

/// Every picture the list pins is kept, and is the design's.
class _Pictures extends KeptPictures {
  @override
  Future<Map<String, File>> build() async => {
    for (final file in Directory(designAssets).listSync().whereType<File>()) _digest(file.uri.pathSegments.last): file,
  };

  @override
  Future<void> keepFor(Iterable<CatalogueWorld> worlds) async {}
}

class _Settings extends SettingsController {
  _Settings(this.start);
  final DeviceSettings start;

  @override
  Future<DeviceSettings> build() async => start;

  @override
  Future<void> change(DeviceSettings Function(DeviceSettings current) update) async => state = AsyncData(update(state.requireValue));
}

class _Quiet extends PartsController {
  @override
  Map<String, PartArrival> build() => const {};

  @override
  Future<void> check() async {}
}

/// Downloads nothing: what was pressed for, and how it stands.
class AskedFor extends ProductionInstallController {
  AskedFor(super.key, this.asked, this.state_);
  final List<(String, int)> asked;
  final InstallState? state_;

  @override
  InstallState build() => state_ ?? const NotInstalling();

  @override
  Future<void> start(CatalogueWorld world, CatalogueProduction production) async => asked.add((production.id!, production.pin!.byteLength));
}

/// What a pumped app did.
class Heard {
  final asked = <(String, int)>[];
  final places = <(String, Duration?, bool?)>[];
  final watched = <String>[];
  late PictureFilm reel;
}

/// Pumps the app at [location] over Na Love or Juju with [episodes]. [installed] false leaves the
/// world out altogether; [bookHere] false is a world here only for its film.
Future<Heard> pumpFilm(
  WidgetTester tester,
  String location, {
  required List<TestEpisode> episodes,
  Size size = const Size(390, 844),
  double ratio = 1,
  Brightness brightness = Brightness.dark,
  bool installed = true,
  bool bookHere = true,
  bool adult = true,
  ({int number, DateTime date})? next,
  bool trailer = true,
  String? fingerprint,
  PictureFilm? reel,
  Map<String, InstallState> installing = const {},
  GuideReach? reach,
  bool captions = false,
  CatalogueWorld? listed,
  Key? key,
}) async {
  tester.view.physicalSize = size * ratio;
  tester.view.devicePixelRatio = ratio;
  if (ratio > 1) tester.view.padding = FakeViewPadding(top: (size.width > size.height ? 0 : 47) * ratio, bottom: (size.width > size.height ? 21 : 34) * ratio);
  addTearDown(tester.view.reset);
  final heard = Heard()..reel = reel ?? PictureFilm();
  final entry = listed ?? jujuListed(episodes, next: next, trailer: trailer, fingerprint: fingerprint);
  final world = jujuWorld(episodes, bookHere: bookHere);
  final here = installed && world.productions.isNotEmpty;
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        libraryStoreProvider.overrideWith((ref) async => LibraryStore(Directory(designAssets))),
        libraryItemsProvider.overrideWith(
          (ref) => Stream.value([
            if (here && bookHere) _narration(),
            for (final episode in episodes)
              if (episode.here) _filmItem(episode),
          ]),
        ),
        openItemProvider.overrideWith(
          (ref, id) => Stream.value(
            [
              for (final item in [_narration(), for (final episode in episodes) _filmItem(episode)])
                if (item.id == id) (item: item, store: LibraryStore(Directory(designAssets))),
            ].firstOrNull,
          ),
        ),
        libraryWorldsProvider.overrideWith((ref) => Stream.value(here ? [world] : const [])),
        volumeProvider.overrideWith((ref) async => (free: 41000000000, total: 128000000000)),
        catalogueProvider.overrideWith((ref) async => [entry]),
        catalogueRefreshProvider.overrideWith((ref) async {}),
        listPicksProvider.overrideWith((ref) async => (feature: null, band: null)),
        keptPicturesProvider.overrideWith(_Pictures.new),
        worldGuideProvider.overrideWith((ref, id) async => _guide),
        guideFetchProvider.overrideWith((ref, id) async {}),
        guideReachProvider.overrideWith((ref, id) async => reach ?? const GuideReach(revealed: {jujuId: 2})),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 9, 9)),
        onlineProvider.overrideWith((ref) => Stream.value(true)),
        partsProvider.overrideWith(_Quiet.new),
        settingsProvider.overrideWith(() => _Settings(DeviceSettings(adultContent: adult, captions: captions))),
        audioEngineProvider.overrideWithValue(null),
        placeKeeperProvider.overrideWithValue((id, place, {finished}) async => heard.places.add((id, place.position, finished))),
        filmWatchedProvider.overrideWithValue((worldId, production) async => heard.watched.add(production.id)),
        storySavesProvider.overrideWith(
          () => MemorySaves({
            for (final episode in episodes)
              if (episode.watched) LibraryStore.storyKey(jujuId, episode.id): {'watched': true},
          }),
        ),
        loadedFilmProvider.overrideWith(
          (ref, key) async => switch (episodes.where((episode) => episode.here && episode.id == key.$2).firstOrNull) {
            null => null,
            final episode => LoadedFilm(
              production: filmProduction(episode),
              document: episode.number == 1
                  ? episodeDocument
                  : FilmDocument(
                      video: 'video',
                      length: episode.length,
                      chapters: const [],
                      series: FilmSeries(id: seriesId, title: 'Na Love or Juju', number: episode.number),
                      people: episodeDocument.people,
                    ),
              pathOf: (asset) => designAsset('juju-film-t-$asset.jpg'),
            ),
          },
        ),
        storyReelProvider.overrideWithValue(() => heard.reel),
        for (final episode in episodes)
          productionInstallProvider((jujuId, episode.id)).overrideWith(() => AskedFor((jujuId, episode.id), heard.asked, installing[episode.id])),
      ],
      child: RepaintBoundary(
        key: key,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: arkeTheme(brightness),
          routerConfig: buildRouter(initialLocation: location),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
  return heard;
}
