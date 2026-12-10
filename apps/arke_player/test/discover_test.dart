import 'dart:async';
import 'dart:io';

import 'package:arke_library/arke_library.dart';
import 'package:arke_player/app/router/router.dart';
import 'package:arke_player/app/router/routes.dart';
import 'package:arke_player/app/services.dart';
import 'package:arke_player/app/theme/arke_theme.dart';
import 'package:arke_player/app/widgets/shelf.dart';
import 'package:arke_player/features/home/presentation/home_screen.dart';
import 'package:arke_player/features/parts/application/notices.dart';
import 'package:arke_player/features/parts/application/parts.dart';
import 'package:arke_player/features/production/domain/production_kind.dart';
import 'package:arke_player/features/settings/application/settings_controller.dart';
import 'package:arke_player/features/settings/domain/device_settings.dart';
import 'package:arke_player/features/worlds/application/discover.dart';
import 'package:arke_player/features/worlds/application/guides.dart';
import 'package:arke_player/features/worlds/application/worlds.dart';
import 'package:arke_player/features/worlds/presentation/guide_widgets.dart';
import 'package:arke_player/features/worlds/presentation/production_screen.dart';
import 'package:arke_player/features/worlds/presentation/row_widgets.dart';
import 'package:arke_player/features/worlds/presentation/teaser_screen.dart';
import 'package:arke_player/features/worlds/presentation/world_screen.dart';
import 'package:arke_player/features/worlds/presentation/world_shelf.dart';
import 'package:arke_player/features/worlds/presentation/world_widgets.dart';
import 'package:arke_publication/arke_publication.dart';
import 'package:arke_world/arke_world.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Player P15, P16 and P22, SPEC-058 R-49 – R-55 and SPEC-059 R-30 – R-34: Discover's rows, on Home
// since P22 took Discover's place, a world's titles, one tile, a world released a chapter at a time,
// and Notify.
final _now = DateTime.utc(2026, 10, 24, 9);
final _assets = Directory('../../design/assets').absolute.path;
String _pathOf(String assetId) => '$_assets${Platform.pathSeparator}$assetId';

final _part = CataloguePart(
  url: Uri.parse('https://example.org/dumah-part-1.zip'),
  byteLength: 18000000,
  sha256: 'c' * 64,
  edition: '2026-10-23',
  fingerprint: 'd' * 64,
  released: DateTime.utc(2026, 10, 23),
  production: 'whispers',
  chapters: const [CataloguePartChapter(id: 'ch3', number: 3, title: 'Chapter 3')],
);

final _dumah = CatalogueWorld(
  id: 'legend-of-dumah',
  name: 'Legend of Dumah',
  keyArt: 'assets/worlds/legend-of-dumah/key-art.jpg',
  productions: [
    CatalogueProduction(
      id: 'whispers',
      title: 'Whispers from the Void',
      kind: 'Audiobook · 4 chapters',
      picture: 'assets/worlds/legend-of-dumah/whispers-from-the-void.jpg',
      schedule: WorldSchedule(day: ScheduleDay.friday, next: DateTime.utc(2026, 10, 30)),
    ),
  ],
  package: CatalogueEdition(
    url: Uri.parse('https://example.org/dumah.zip'),
    byteLength: 88000000,
    sha256: 'a' * 64,
    edition: '2026-10-09',
    fingerprint: 'e' * 64,
    parts: [_part],
  ),
);

final _undersong = CatalogueWorld(
  id: 'the-undersong',
  name: 'The Undersong',
  keyArt: 'assets/worlds/undersong/key-art.jpg',
  productions: const [
    CatalogueProduction(
      id: 'the-ledger-of-nights',
      title: 'The Ledger of Nights',
      kind: 'Audiobook · Book · 23 chapters',
      picture: 'assets/worlds/undersong/ledger-of-nights.jpg',
      tall: 'assets/worlds/na-love-or-juju/cover-tall.jpg',
    ),
    CatalogueProduction(id: 'undertow', title: 'Undertow', kind: 'Audio drama · 8 episodes'),
    CatalogueProduction(id: 'the-bell-watch', title: 'The Bell Watch', kind: 'Micro drama · 45 episodes'),
    CatalogueProduction(id: 'saltlight', title: 'Saltlight', kind: 'Film · 1 h 32 m'),
  ],
  package: CataloguePackage(url: Uri.parse('https://example.org/undersong.zip'), byteLength: 1900000000, sha256: 'b' * 64),
  guide: CataloguePackage(url: Uri.parse('https://example.org/undersong-guide.zip'), byteLength: 3600000, sha256: 'f' * 64),
);

const _maren = GuideCharacter(
  id: 'maren-kest',
  name: 'Maren Kest',
  role: 'Tide-caller',
  portrait: 'char-maren.jpg',
  sections: [GuideSection(heading: 'Essence', text: 'Tide-caller.')],
);
const _guide = Guide(
  productions: [
    GuideProduction(
      id: 'the-ledger-of-nights',
      title: 'The Ledger of Nights',
      chapters: [GuideChapter(id: 'neap', number: 1)],
    ),
  ],
  characters: [_maren],
  places: [],
  lore: [],
  teasers: [
    EntryTeaser(_maren),
    ClipTeaser(
      title: 'Saltmouth bells',
      picture: 'scene4-shot14b.jpg',
      from: GuideAfter(production: 'the-ledger-of-nights', chapter: 'neap', number: 1),
      audio: 'bells.m4a',
      duration: Duration(seconds: 24),
    ),
  ],
);

final _installedAt = DateTime.utc(2026, 10, 10);
final _installed = LibraryWorld(
  id: 'legend-of-dumah',
  edition: '2026-10-09',
  name: 'Legend of Dumah',
  byteLength: 106000000,
  installedAt: _installedAt,
  fingerprint: 'e' * 64,
  productions: const [LibraryProduction(id: 'whispers', title: 'Whispers from the Void', narration: 'legend-of-dumah.whispers.listening')],
  parts: [
    LibraryPart(
      number: 1,
      edition: '2026-10-23',
      fingerprint: 'd' * 64,
      production: 'whispers',
      chapters: const ['ch3'],
      byteLength: 18000000,
      installedAt: DateTime.utc(2026, 10, 23, 6),
      folder: 'worlds/legend-of-dumah/_parts/1',
    ),
  ],
);

LibraryItem _narration({Place? place}) => LibraryItem(
  id: 'legend-of-dumah.whispers.listening',
  format: FileFormat.listening,
  title: 'Whispers from the Void',
  byteLength: 106000000,
  addedAt: _installedAt,
  file: 'worlds/legend-of-dumah/whispers/listening.json',
  duration: const Duration(minutes: 78),
  chapters: const [
    Chapter(title: 'Prologue', start: Duration.zero, id: 'prologue'),
    Chapter(title: 'Chapter 1', start: Duration(minutes: 12), id: 'ch1'),
    Chapter(title: 'Chapter 2', start: Duration(minutes: 34), id: 'ch2'),
    Chapter(title: 'Chapter 3', start: Duration(minutes: 60), id: 'ch3'),
  ],
  place: place ?? Place(locator: 'ch3', position: Duration.zero, progress: 60 / 78, updatedAt: DateTime.utc(2026, 10, 23, 6)),
  worldId: 'legend-of-dumah',
);

class _Audio implements TeaserAudio {
  final played = <String>[];
  var stopped = 0;

  @override
  Future<void> play(String path) async => played.add(path);

  @override
  Future<void> stop() async => stopped++;

  @override
  Stream<Duration> get position => const Stream.empty();
}

class _Notices implements Notices {
  final told = <String>[];
  var asked = 0;
  bool allow = true;

  @override
  Future<bool> ask() async {
    asked++;
    return allow;
  }

  @override
  Future<void> chapterArrived(LibraryStore? store, CatalogueWorld world, CataloguePart part, {List<LibraryWorld>? installed}) async => told.add(world.id);

  @override
  Future<void> filmArrived(FilmNews news, {Iterable<LibraryWorld> installed = const []}) async => told.add(news.film.id!);

  @override
  Future<void> init({void Function(String route)? onOpen}) async {}

  @override
  Future<String?> launchRoute() async => null;
}

/// Installs a part by saying how far it got, then waiting.
class _Installer extends WorldInstaller {
  _Installer() : super(store: LibraryStore(Directory.systemTemp), freeBytes: (_) async => null);
  final added = <String>[];

  @override
  Future<LibraryWorld> installPart(
    CatalogueWorld world,
    CataloguePart pin, {
    void Function(InstallStep step)? onStep,
    InstallCancel? cancel,
    File? from,
  }) async {
    onStep?.call(const Downloading(9000000, 18000000));
    added.add(pin.fingerprint!);
    return _installed;
  }
}

Future<_Audio> _pump(
  WidgetTester tester, {
  required String location,
  List<LibraryWorld>? worlds,
  List<LibraryItem>? items,
  _Notices? notices,
  Size size = const Size(390, 844),
  ({CatalogueFeature? feature, String? band}) picks = (feature: null, band: null),
  List<CatalogueWorld>? catalogue,
  Map<String, File>? kept,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final audio = _Audio();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryItemsProvider.overrideWith((ref) => Stream.value(items ?? [_narration()])),
        libraryWorldsProvider.overrideWith((ref) => Stream.value(worlds ?? [_installed])),
        volumeProvider.overrideWith((ref) async => (free: 40000000000, total: 128000000000)),
        catalogueProvider.overrideWith((ref) async => catalogue ?? [_dumah, _undersong]),
        catalogueRefreshProvider.overrideWith((ref) async {}),
        listPicksProvider.overrideWith((ref) async => picks),
        if (kept != null) keptPicturesProvider.overrideWith(() => _Kept(kept)),
        worldGuideProvider.overrideWith((ref, worldId) async => worldId == 'the-undersong' ? const WorldGuide(guide: _guide, pathOf: _pathOf) : null),
        guideFetchProvider.overrideWith((ref, worldId) async {}),
        guideReachProvider.overrideWith((ref, worldId) async => GuideReach.none),
        clockProvider.overrideWithValue(() => _now),
        teaserAudioProvider.overrideWithValue(audio),
        noticesProvider.overrideWithValue(notices ?? _Notices()),
        // Settings kept in memory: the phone's storage is a platform channel no widget test has.
        settingsProvider.overrideWith(() => _Settings(const DeviceSettings())),
      ],
      child: MaterialApp.router(
        theme: arkeTheme(Brightness.light),
        routerConfig: buildRouter(initialLocation: location),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return audio;
}

/// Scrolls the page until [target] is in its middle, clear of the tabs' pill floating at the foot
/// (P16 rule 9).
Future<void> _reveal(WidgetTester tester, Finder target) async {
  final page = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;
  await tester.scrollUntilVisible(target, 300, scrollable: page);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
}

/// The asset an [Image] under [of] shows, for the pictures that are bundled.
Set<String> _assetsUnder(WidgetTester tester, Finder of) => {
  for (final image in tester.widgetList<Image>(find.descendant(of: of, matching: find.byType(Image))))
    if (image.image case AssetImage(:final assetName)) assetName,
};

/// The files an [Image] under [of] shows, for the pictures fetched with the list.
Set<String> _filesUnder(WidgetTester tester, Finder of) => {
  for (final image in tester.widgetList<Image>(find.descendant(of: of, matching: find.byType(Image))))
    if (image.image case FileImage(:final file)) file.path,
};

/// The pictures kept, as a test names them.
class _Kept extends KeptPictures {
  _Kept(this.files);
  final Map<String, File> files;

  @override
  Future<Map<String, File>> build() async => files;
}

PicturePin _picturePin(String digit) => PicturePin(url: Uri.parse('https://example.org/$digit.jpg'), byteLength: 10, sha256: digit * 64);

// SPEC-058 rev 10: a world whose pictures come with the list. A cover with no bundle path at all, a
// Tall cover whose fetched file replaces the bundled one, and one still waiting for its file.
final _pinned = CatalogueWorld(
  id: 'the-red-quiet',
  name: 'The Red Quiet',
  keyArt: 'assets/worlds/the-red-quiet/key-art.jpg',
  productions: [
    CatalogueProduction(id: 'only-pinned', title: 'Only pinned', kind: 'Audiobook', picturePin: _picturePin('1')),
    CatalogueProduction(id: 'fetched', title: 'Fetched', kind: 'Audiobook', tall: 'assets/worlds/the-red-quiet/cover-tall.jpg', tallPin: _picturePin('2')),
    CatalogueProduction(
      id: 'waiting',
      title: 'Waiting',
      kind: 'Audiobook',
      tall: 'assets/worlds/embers-of-the-fallen/cover-tall.jpg',
      tallPin: _picturePin('3'),
    ),
  ],
  package: CataloguePackage(url: Uri.parse('https://example.org/quiet.zip'), byteLength: 23000000, sha256: 'd' * 64),
);

// Seven titles: past six, a world's page groups them (P22 rule 12).
final _crowded = CatalogueWorld(
  id: 'crowded',
  name: 'Crowded',
  productions: const [
    CatalogueProduction(id: 'first', title: 'First', kind: 'Audiobook · 2 h'),
    CatalogueProduction(id: 'second', title: 'Second', kind: 'Audio drama · 8 episodes'),
    CatalogueProduction(id: 'third', title: 'Third', kind: 'Audiobook · 3 h'),
    CatalogueProduction(id: 'fourth', title: 'Fourth', kind: 'Film · 1 h 32 m'),
    CatalogueProduction(id: 'fifth', title: 'Fifth', kind: 'Micro drama · 45 episodes'),
    CatalogueProduction(id: 'sixth', title: 'Sixth', kind: 'Interactive movie · 6 scenes'),
    CatalogueProduction(id: 'seventh', title: 'Seventh', kind: 'Book · 10 chapters'),
  ],
  package: CataloguePackage(url: Uri.parse('https://example.org/crowded.zip'), byteLength: 23000000, sha256: 'd' * 64),
);

void main() {
  group('choosing the band and who leads (P16 call 15)', () {
    test('the band the list names, else the last world that is not the lead’s', () {
      expect(discoverBand([_dumah, _undersong], 'legend-of-dumah', _dumah)?.id, 'legend-of-dumah');
      expect(discoverBand([_dumah, _undersong], null, _undersong)?.id, 'legend-of-dumah');
      expect(discoverBand([_dumah, _undersong], 'not-yet', _dumah)?.id, 'the-undersong');
      expect(discoverBand([_dumah], null, _dumah), isNull);
    });
  });

  group('Home’s rows, Discover’s until P22 (P22a – P22c, P16; SPEC-059 R-30, R-31)', () {
    testWidgets('coming back: Continue, New chapters, Worlds and its covers, then Stories, Teasers and a world’s band', (tester) async {
      // Tall enough that every row is built, so their order can be read.
      await _pump(tester, location: Routes.home, size: const Size(390, 2400));
      final heads = [for (final head in tester.widgetList<SectionHead>(find.byType(SectionHead))) head.title];
      expect(heads, ['New chapters', 'Worlds', 'Stories', 'Teasers']);
      double top(Finder finder) => tester.getTopLeft(finder.first).dy;
      expect(top(find.text('Continue')) < top(find.text('New chapters')), isTrue);
      expect(top(find.text('New chapters')) < top(find.byType(WorldCover)), isTrue);
      expect(top(find.byType(WorldCover)) < top(find.text('Stories')), isTrue);
      expect(top(find.text('Teasers')) < top(find.byType(WorldBand)), isTrue);

      expect(find.text('Audio drama · The Undersong'), findsOneWidget);
      expect(find.text('Clip · 0:24'), findsOneWidget);
      expect(find.ancestor(of: find.text('Saltmouth bells'), matching: find.byType(PosterTile)), findsOneWidget);
      final band = find.byType(WorldBand);
      expect(find.descendant(of: band, matching: find.text('The Undersong')), findsOneWidget);
      expect(find.descendant(of: band, matching: find.text('4 titles · 1 character')), findsOneWidget);
      expect(find.descendant(of: band, matching: find.text('Start')), findsOneWidget);
      expect(find.descendant(of: band, matching: find.text('Maren Kest')), findsOneWidget);
    });

    testWidgets('each row is one size: covers 300 × 450, wide tiles 240, posters 172, small posters 112 (P22 rule 2, P16 rule 1)', (tester) async {
      await _pump(tester, location: Routes.home);
      final cover = find.byType(WorldCover).first;
      expect(tester.getSize(cover).width, 300);
      expect(tester.getSize(find.descendant(of: cover, matching: find.byType(GestureDetector)).first), const Size(300, 450));
      expect({for (final tile in find.byType(ProductionTile).evaluate()) tile.size!.width}, {240.0});
      await _reveal(tester, find.text('Stories'));
      final stories = find.ancestor(of: find.text('Audio drama · The Undersong'), matching: find.byType(PosterTile));
      expect(tester.getSize(stories).width, 172);
      await _reveal(tester, find.text('Teasers'));
      expect(tester.getSize(find.ancestor(of: find.text('Saltmouth bells'), matching: find.byType(PosterTile))).width, 112);
    });

    testWidgets('a poster is its Tall cover; without one, its Wide whole over its own blur (P16 rule 3)', (tester) async {
      await _pump(
        tester,
        location: Routes.home,
        picks: (feature: const CatalogueFeature(world: 'the-undersong'), band: 'legend-of-dumah'),
      );
      await _reveal(tester, find.text('Stories'));
      final ledger = find.ancestor(of: find.text('Audiobook · The Undersong'), matching: find.byType(PosterTile));
      expect(_assetsUnder(tester, ledger), {'assets/worlds/na-love-or-juju/cover-tall.jpg'});
      expect(find.descendant(of: ledger, matching: find.byType(WholeOverBlur)), findsNothing);
      final whispers = find.ancestor(of: find.text('Audiobook · Legend of Dumah'), matching: find.byType(PosterTile));
      expect(find.descendant(of: whispers, matching: find.byType(WholeOverBlur)), findsOneWidget);
      expect(
        tester.widget<Image>(find.descendant(of: whispers, matching: find.byType(Image)).last).fit,
        BoxFit.contain,
        reason: 'the Wide is shown whole, never cut',
      );
    });

    testWidgets('a picture fetched with the list is shown in place of the bundled one (SPEC-058 rev 10)', (tester) async {
      final only = File(_pathOf('char-maren.jpg'));
      final fetched = File(_pathOf('char-bray.jpg'));
      await _pump(
        tester,
        location: Routes.home,
        catalogue: [_pinned],
        kept: {'1' * 64: only, '2' * 64: fetched},
        picks: (feature: const CatalogueFeature(world: 'the-red-quiet', production: 'waiting'), band: 'not-listed'),
      );
      await _reveal(tester, find.text('Stories'));
      Finder poster(String title) => find.ancestor(of: find.text(title), matching: find.byType(PosterTile));
      // A cover the app never bundled: its file, whole over its blur.
      expect(_filesUnder(tester, poster('Only pinned')), {only.path});
      expect(find.descendant(of: poster('Only pinned'), matching: find.byType(WholeOverBlur)), findsOneWidget);
      // A Tall cover whose file came: the file, not the bundled one.
      expect(_filesUnder(tester, poster('Fetched')), {fetched.path});
      expect(_assetsUnder(tester, poster('Fetched')), isEmpty);
      // One still waiting for its file: the bundled one meanwhile.
      expect(_assetsUnder(tester, poster('Waiting')), {'assets/worlds/embers-of-the-fallen/cover-tall.jpg'});
      expect(_filesUnder(tester, poster('Waiting')), isEmpty);
    });

    testWidgets('the list names the world that leads and the band: not here, Start with its size; here, a band with no press (P22a, call 15)', (tester) async {
      await _pump(
        tester,
        location: Routes.home,
        picks: (feature: const CatalogueFeature(world: 'the-undersong'), band: 'legend-of-dumah'),
      );
      expect([for (final cover in tester.widgetList<WorldCover>(find.byType(WorldCover))) cover.world.id], ['the-undersong', 'legend-of-dumah']);
      final cover = find.byType(WorldCover).first;
      expect(find.descendant(of: cover, matching: find.text('Start · 1.9 GB', findRichText: true)), findsOneWidget);
      await _reveal(tester, find.byType(WorldBand));
      // A world that is here has a band that says so by having no press.
      final band = find.byType(WorldBand);
      expect(find.descendant(of: band, matching: find.text('1 title')), findsOneWidget);
      expect(find.descendant(of: band, matching: find.byType(BandPress)), findsNothing);
    });

    testWidgets('on a Fold the covers keep their size, and more of them show (P22n)', (tester) async {
      await _pump(tester, location: Routes.home, size: const Size(984, 1092), worlds: const [], items: const []);
      final covers = find.byType(WorldCover);
      expect(covers, findsNWidgets(2));
      expect(tester.getSize(covers.at(0)).width, 300);
      expect(tester.getSize(covers.at(1)).width, 300);
      expect(tester.getTopLeft(covers.at(1)).dx - tester.getTopRight(covers.at(0)).dx, 12);
      expect(tester.getTopRight(covers.at(1)).dx, lessThan(984));
    });

    testWidgets('a clip opens full screen with sound, and stops when closed (SPEC-059 R-32)', (tester) async {
      final audio = await _pump(tester, location: Routes.home);
      await _reveal(tester, find.text('Saltmouth bells'));
      await tester.tap(find.text('Saltmouth bells'));
      await tester.pumpAndSettle();
      expect(find.byType(TeaserFeedScreen), findsOneWidget);
      expect(find.text('Clip · 0:24'), findsOneWidget);
      expect(find.text('Chapter 1'), findsOneWidget);
      expect(audio.played, [_pathOf('bells.m4a')]);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(TeaserFeedScreen), findsNothing);
      expect(audio.stopped, 1);
    });
  });

  group('Home (P22a – P22c, P25b, P25c)', () {
    double top(WidgetTester tester, Finder finder) => tester.getTopLeft(finder.first).dy;

    testWidgets('a brand-new install: the wordmark, Search and the covers, with no Continue and no head over them (P25c)', (tester) async {
      await _pump(tester, location: Routes.home, worlds: const [], items: const []);
      expect(find.byType(ShelfHeader), findsNothing);
      expect(find.text('ARKE'), findsOneWidget);
      expect(find.bySemanticsLabel('Search'), findsOneWidget);
      expect(find.byType(WorldCover), findsNWidgets(2));
      expect(find.text('Continue'), findsNothing);
      expect(find.descendant(of: find.byType(HomeScreen), matching: find.text('Worlds')), findsNothing);
      expect(find.text('Added'), findsNothing);
      expect(find.text('Nothing added'), findsNothing);
      expect(find.text('Start · 106 MB', findRichText: true), findsOneWidget, reason: 'its edition and its part');
      expect(find.text('Start · 1.9 GB', findRichText: true), findsOneWidget);
      // Nothing of yours yet, so it starts at the covers: what is new follows them.
      expect(top(tester, find.byType(WorldCover)) < top(tester, find.text('New chapters')), isTrue);
    });

    testWidgets('coming back: Continue before New chapters, and Worlds over the covers', (tester) async {
      await _pump(tester, location: Routes.home);
      expect(find.text('Continue'), findsOneWidget);
      expect(top(tester, find.text('Continue')) < top(tester, find.text('New chapters')), isTrue);
      expect(find.descendant(of: find.byType(HomeScreen), matching: find.text('Worlds')), findsOneWidget);
      expect(top(tester, find.text('New chapters')) < top(tester, find.descendant(of: find.byType(HomeScreen), matching: find.text('Worlds'))), isTrue);
    });

    testWidgets('with no list and nothing going, Nothing added with Add a file', (tester) async {
      await _pump(tester, location: Routes.home, catalogue: const [], worlds: const [], items: const []);
      expect(find.text('Nothing added'), findsOneWidget);
      expect(find.text('Add a file'), findsOneWidget);
      expect(find.text('ARKE'), findsOneWidget);
      expect(find.byType(WorldCover), findsNothing);
    });

    testWidgets('its colour is the first cover’s own picture (P22 rule 6, call 45)', (tester) async {
      await _pump(tester, location: Routes.home, worlds: const [], items: const []);
      expect(tester.widget<PictureGlow>(find.byType(PictureGlow)).picture, const AssetImage('assets/worlds/legend-of-dumah/key-art.jpg'));
    });

    testWidgets('a poster opens a title that is here at its own page, and one that is not at its world’s', (tester) async {
      await _pump(tester, location: Routes.home);
      await _reveal(tester, find.text('Audiobook · Legend of Dumah'));
      await tester.tap(find.text('Audiobook · Legend of Dumah'));
      await tester.pumpAndSettle();
      expect(tester.widget<ProductionScreen>(find.byType(ProductionScreen)).productionId, 'whispers');
      await tester.tap(find.byIcon(Icons.chevron_left_rounded).first);
      await tester.pumpAndSettle();
      await _reveal(tester, find.text('Audio drama · The Undersong'));
      await tester.tap(find.text('Audio drama · The Undersong'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductionScreen), findsNothing);
      expect(tester.widget<WorldScreen>(find.byType(WorldScreen)).worldId, 'the-undersong');
    });

    group('a cover (P22 rule 2)', () {
      final juju = CatalogueWorld(
        id: 'na-love-or-juju',
        name: 'Na Love or Juju',
        keyArt: 'assets/worlds/undersong/key-art.jpg',
        genres: const ['Romance', 'Thriller'],
        age: '18+',
        productions: const [
          CatalogueProduction(id: 'na-love', title: 'Na Love or Juju', kind: 'Audiobook · 12 h', tall: 'assets/worlds/na-love-or-juju/cover-tall.jpg'),
        ],
        package: CataloguePackage(url: Uri.parse('https://example.org/juju.zip'), byteLength: 1100000000, sha256: 'a' * 64),
      );

      testWidgets('its Tall whole with nothing over it, then its genre, its age and its press', (tester) async {
        await _pump(tester, location: Routes.home, worlds: const [], items: const [], catalogue: [juju, _undersong]);
        final cover = find.byType(WorldCover).first;
        expect(_assetsUnder(tester, cover), {'assets/worlds/na-love-or-juju/cover-tall.jpg'});
        expect(
          find.descendant(of: cover, matching: find.text('Na Love or Juju')),
          findsNothing,
          reason: 'a Tall cover is lettered with its name',
        );
        expect(find.descendant(of: cover, matching: find.text('Romance')), findsOneWidget);
        expect(
          find.descendant(of: cover, matching: find.text('Thriller')),
          findsNothing,
          reason: 'its first genre alone',
        );
        expect(find.descendant(of: cover, matching: find.text('18+')), findsOneWidget);
        expect(find.descendant(of: cover, matching: find.text('Start · 1.1 GB', findRichText: true)), findsOneWidget);
        expect(find.descendant(of: cover, matching: find.byType(NotifyBell)), findsOneWidget);
      });

      testWidgets('with no Tall cover, its key art with its name', (tester) async {
        await _pump(tester, location: Routes.home, worlds: const [], items: const []);
        final cover = find.byType(WorldCover).first;
        expect(tester.widget<WorldCover>(cover).world.id, 'legend-of-dumah');
        expect(_assetsUnder(tester, cover), {'assets/worlds/legend-of-dumah/key-art.jpg'});
        expect(find.descendant(of: cover, matching: find.text('Legend of Dumah')), findsOneWidget);
      });

      testWidgets('its people once its guide lands; before that, no faces and no room kept for them (P25 rule 3)', (tester) async {
        await _pump(tester, location: Routes.home, worlds: const [], items: const []);
        Size faces(int cover) => tester.getSize(find.descendant(of: find.byType(WorldCover).at(cover), matching: find.byType(WorldFaces)));
        expect(faces(0), Size.zero, reason: 'its guide has not landed');
        expect(faces(1), const Size(28 + 8, 28), reason: 'Maren alone, and the gap before the genre');
      });

      testWidgets('an 18+ world’s cover stays on Home, with its age, not blurred, and asks nothing until its press', (tester) async {
        await _pump(tester, location: Routes.home, worlds: const [], items: const [], catalogue: [juju]);
        final cover = find.byType(WorldCover);
        expect(cover, findsOneWidget);
        expect(find.descendant(of: cover, matching: find.text('18+')), findsOneWidget);
        expect(find.descendant(of: cover, matching: find.byType(ImageFiltered)), findsNothing);
        expect(find.textContaining('I am 18'), findsNothing);
      });

      testWidgets('its picture opens the world’s page in Home’s tab', (tester) async {
        await _pump(tester, location: Routes.home, worlds: const [], items: const []);
        await tester.tap(find.bySemanticsLabel('Legend of Dumah').first);
        await tester.pumpAndSettle();
        expect(find.byType(WorldScreen), findsOneWidget);
        expect(tester.widget<WorldScreen>(find.byType(WorldScreen)).location, Routes.world('legend-of-dumah'));
      });
    });
  });

  group('a world’s page, its titles (P22h, P22 rule 12, R-33)', () {
    testWidgets('up to six are one row of posters, with no heads', (tester) async {
      await _pump(tester, location: Routes.worldsWorld('the-undersong'));
      for (final title in ['The Ledger of Nights', 'Undertow', 'The Bell Watch', 'Saltlight']) {
        expect(
          tester.getSize(find.ancestor(of: find.text(title), matching: find.byType(PosterTile))).width,
          172,
          reason: title,
        );
      }
      expect(find.byType(CountHead), findsNothing);
      expect(find.text('Listen'), findsNothing);
      expect(find.text('Watch'), findsNothing);
      expect(find.text('Inside'), findsNothing);
      expect(find.text('4 titles'), findsOneWidget);
    });

    testWidgets('past six they group by how they are taken, each counted (P15c)', (tester) async {
      await _pump(tester, location: Routes.worldsWorld('crowded'), catalogue: [_crowded], size: const Size(390, 2400));
      expect(
        [for (final head in tester.widgetList<CountHead>(find.byType(CountHead))) (head.title, head.count)],
        [('Listen', 3), ('Watch', 2), ('Play', 1), ('Read', 1)],
      );
    });

    testWidgets('past six: Listen and Read as posters, Watch and Play as wide tiles (P16d)', (tester) async {
      await _pump(tester, location: Routes.worldsWorld('crowded'), catalogue: [_crowded], size: const Size(390, 2400));
      for (final title in ['First', 'Second', 'Third', 'Seventh']) {
        expect(
          tester.getSize(find.ancestor(of: find.text(title), matching: find.byType(PosterTile))).width,
          172,
          reason: title,
        );
      }
      for (final title in ['Fourth', 'Fifth', 'Sixth']) {
        expect(
          tester.getSize(find.ancestor(of: find.text(title), matching: find.byType(ProductionTile))).width,
          240,
          reason: title,
        );
      }
    });

    testWidgets('People: small posters, seen only under its tab (P22j, P16e)', (tester) async {
      await _pump(tester, location: Routes.worldsWorld('the-undersong'));
      expect(find.text('Maren Kest'), findsNothing);
      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.ancestor(of: find.text('Maren Kest'), matching: find.byType(PosterTile))).width, 112);
    });
  });

  testWidgets('an installed book-only world retains its Story poster and opens its title (P22, P28)', (tester) async {
    final book = LibraryItem(
      id: 'seed-library.book',
      format: FileFormat.epub,
      title: 'The Seed Library',
      byteLength: 2000,
      addedAt: _installedAt,
      file: 'worlds/seed-library/book.epub',
      worldId: 'seed-library',
    );
    final world = LibraryWorld(
      id: 'seed-library',
      edition: '2026-11-11',
      name: 'Seed Garden',
      byteLength: 2000,
      installedAt: _installedAt,
      productions: const [LibraryProduction(id: 'seed', title: 'The Seed Library', book: 'seed-library.book')],
    );
    await _pump(tester, location: Routes.libraryWorld(world.id), worlds: [world], items: [book], catalogue: []);
    final poster = find.ancestor(of: find.text('The Seed Library'), matching: find.byType(PosterTile));
    expect(poster, findsOneWidget);
    expect(tester.widget<KindMark>(find.descendant(of: poster, matching: find.byType(KindMark))).kind, ProductionKind.book);
    await _reveal(tester, poster);
    await tester.tap(poster);
    await tester.pumpAndSettle();
    expect(find.byType(ProductionScreen), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
  });

  group('a production released a chapter at a time (P15e; SPEC-058 R-52, R-53)', () {
    final whispers = Routes.production(Routes.libraryWorld('legend-of-dumah'), 'whispers');

    testWidgets('its schedule, the new chapter New with its day, the next as a dashed row', (tester) async {
      await _pump(tester, location: whispers);
      expect(find.text('Fridays · Next 30 Oct'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(find.text('18:00 · 23 Oct'), findsOneWidget);
      expect(find.text('Chapter 4'), findsOneWidget);
      expect(find.text('30 Oct'), findsOneWidget);
    });

    test('scheduleLine drops a passed date, and the day stays', () {
      final schedule = WorldSchedule(day: ScheduleDay.monday, next: DateTime.utc(2026, 10, 26));
      expect(scheduleLine(schedule, _now), 'Mondays · Next 26 Oct');
      expect(scheduleLine(schedule, DateTime.utc(2026, 10, 27)), 'Mondays');
      expect(scheduleLine(WorldSchedule(next: DateTime.utc(2026, 10, 20)), _now), isNull);
      expect(scheduleLine(const WorldSchedule(day: ScheduleDay.daily), _now), 'Daily');
    });

    testWidgets('once it plays, it is no longer New', (tester) async {
      await _pump(
        tester,
        location: whispers,
        items: [
          _narration(
            place: Place(locator: 'ch3', position: const Duration(minutes: 2), progress: 0.8, updatedAt: DateTime.utc(2026, 10, 24, 8)),
          ),
        ],
      );
      expect(find.text('New'), findsNothing);
    });
  });

  group('a title’s kind at its corner (P28)', () {
    Finder poster(String line) => find.ancestor(of: find.text(line), matching: find.byType(PosterTile));
    Finder markOf(Finder tile) => find.descendant(of: tile, matching: find.byType(KindMark));
    ProductionKind? kindOn(WidgetTester tester, Finder tile) => markOf(tile).evaluate().isEmpty ? null : tester.widget<KindMark>(markOf(tile)).kind;

    testWidgets('Home: every title’s poster and tile at its top right, 26 across, 22 on a band’s; never a teaser or a character (P28a, P28d)', (tester) async {
      await _pump(tester, location: Routes.home, size: const Size(390, 2400));
      expect(kindOn(tester, poster('Audio drama · The Undersong')), ProductionKind.audioDrama);
      expect(kindOn(tester, poster('Micro drama · The Undersong')), ProductionKind.microDrama);
      expect(kindOn(tester, poster('Film · The Undersong')), ProductionKind.film);
      // An audiobook with its book is marked by how it plays (P28 rule 3).
      final ledger = poster('Audiobook · The Undersong');
      expect(kindOn(tester, ledger), ProductionKind.audiobook);
      expect(find.descendant(of: ledger, matching: find.byIcon(Icons.headphones_outlined)), findsOneWidget);
      expect(tester.getSize(markOf(ledger)), const Size(26, 26));
      expect(tester.getTopRight(markOf(ledger)), tester.getTopRight(ledger) + const Offset(-6, 6));

      final chapter = find.ancestor(of: find.text('Chapter 3 · Legend of Dumah'), matching: find.byType(ProductionTile));
      expect(kindOn(tester, chapter), ProductionKind.audiobook);
      expect(tester.getTopRight(markOf(chapter)), tester.getTopRight(chapter) + const Offset(-6, 6));

      final band = find.descendant(of: find.byType(WorldBand), matching: poster('The Ledger of Nights'));
      expect(kindOn(tester, band), ProductionKind.audiobook);
      expect(tester.getSize(markOf(band)), const Size(22, 22));
      expect(tester.getTopRight(markOf(band)), tester.getTopRight(band) + const Offset(-5, 5));

      expect(markOf(poster('Saltmouth bells')), findsNothing);
      expect(markOf(poster('Maren Kest')), findsNothing);
      expect(find.descendant(of: find.byType(WorldCover), matching: find.byType(KindMark)), findsNothing);
    });

    testWidgets('a world’s Story: each title its own; its People none (P28b, P28c)', (tester) async {
      await _pump(tester, location: Routes.worldsWorld('the-undersong'));
      expect(kindOn(tester, poster('The Ledger of Nights')), ProductionKind.audiobook);
      expect(kindOn(tester, poster('Undertow')), ProductionKind.audioDrama);
      expect(kindOn(tester, poster('The Bell Watch')), ProductionKind.microDrama);
      expect(kindOn(tester, poster('Saltlight')), ProductionKind.film);
      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();
      expect(markOf(poster('Maren Kest')), findsNothing);
    });

    testWidgets('past six, the wide tiles carry it too', (tester) async {
      await _pump(tester, location: Routes.worldsWorld('crowded'), catalogue: [_crowded], size: const Size(390, 2400));
      Finder tile(String title) => find.ancestor(of: find.text(title), matching: find.byType(ProductionTile));
      expect(kindOn(tester, tile('Fourth')), ProductionKind.film);
      expect(kindOn(tester, tile('Fifth')), ProductionKind.microDrama);
      expect(kindOn(tester, tile('Sixth')), ProductionKind.interactiveMovie);
      expect(find.descendant(of: tile('Sixth'), matching: find.byIcon(Icons.call_split_rounded)), findsOneWidget);
      expect(kindOn(tester, poster('Seventh')), ProductionKind.book);
    });

    testWidgets('New and Update app keep the top left, and the mark its corner beside them (P28d)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: arkeTheme(Brightness.dark),
          home: const Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PosterTile(title: 'Fresh', kind: 'Book', width: 172, onOpen: null, fresh: true, mark: ProductionKind.book),
                ProductionTile(
                  title: 'Newer',
                  kind: 'Interactive movie',
                  picture: null,
                  width: 240,
                  onOpen: null,
                  tag: 'Update app',
                  mark: ProductionKind.interactiveMovie,
                ),
              ],
            ),
          ),
        ),
      );
      final fresh = find.byType(PosterTile);
      expect(tester.getTopLeft(find.descendant(of: fresh, matching: find.byType(NewTag))), tester.getTopLeft(fresh) + const Offset(6, 6));
      expect(tester.getTopRight(markOf(fresh)), tester.getTopRight(fresh) + const Offset(-6, 6));
      final newer = find.byType(ProductionTile);
      expect(tester.getTopLeft(find.ancestor(of: find.text('Update app'), matching: find.byType(Positioned))), tester.getTopLeft(newer) + const Offset(6, 6));
      expect(tester.getTopRight(markOf(newer)), tester.getTopRight(newer) + const Offset(-6, 6));
    });

    test('every kind but music has its own icon; a film and a series share the clapperboard (P28 rule 2)', () {
      for (final kind in ProductionKind.values) {
        expect(KindMark.iconOf(kind) == null, kind.takenAs == TakenAs.music, reason: kind.name);
      }
      final icons = [for (final kind in ProductionKind.values) ?KindMark.iconOf(kind)];
      expect(icons.toSet().length, icons.length - 1);
      expect(KindMark.iconOf(ProductionKind.series), KindMark.iconOf(ProductionKind.film));
    });

    testWidgets('a music production given one shows none', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: arkeTheme(Brightness.light),
          home: const Scaffold(
            body: PosterTile(title: 'Tides', kind: 'Album', width: 172, onOpen: null, mark: ProductionKind.album),
          ),
        ),
      );
      expect(find.byType(KindMark), findsNothing);
    });
  });

  testWidgets('Library marks a world with a chapter not yet opened New (P15h)', (tester) async {
    await _pump(tester, location: Routes.library);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Worlds'), findsWidgets);
  });

  testWidgets('Home: Continue leads with New, then New chapters (P15g)', (tester) async {
    await _pump(tester, location: Routes.home);
    expect(find.text('New chapters'), findsOneWidget);
    expect(find.text('Chapter 3 · Legend of Dumah'), findsOneWidget);
    // Continue's card and New chapters' tile.
    expect(find.text('New'), findsNWidgets(2));
  });

  testWidgets('Notify has left ⋯ for the bell (P22 rule 4)', (tester) async {
    await _pump(tester, location: Routes.libraryWorld('legend-of-dumah'), notices: _Notices());
    await tester.tap(find.byIcon(Icons.more_horiz).first);
    await tester.pumpAndSettle();
    expect(find.text('Notify'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Edition'), findsOneWidget);
  });

  group('the bell beside the press (P22 rule 4)', () {
    Future<(Finder, ProviderContainer)> bell(WidgetTester tester, _Notices notices) async {
      await _pump(tester, location: Routes.worldsWorld('the-undersong'), notices: notices);
      final bell = find.byType(NotifyBell);
      return (bell, ProviderScope.containerOf(tester.element(bell)));
    }

    testWidgets('before a world is here as well: asks the phone the first time, filled when on, off again asking nothing', (tester) async {
      final notices = _Notices();
      final (press, container) = await bell(tester, notices);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
      await tester.tap(press);
      await tester.pumpAndSettle();
      expect(notices.asked, 1);
      expect(container.read(settingsProvider).value?.notify, {'the-undersong'});
      expect(find.byIcon(Icons.notifications_rounded), findsOneWidget);
      await tester.tap(press);
      await tester.pumpAndSettle();
      expect(notices.asked, 1);
      expect(container.read(settingsProvider).value?.notify, isEmpty);
    });

    testWidgets('refused by the phone, it stays off', (tester) async {
      final (press, container) = await bell(tester, _Notices()..allow = false);
      await tester.tap(press);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).value?.notify, isEmpty);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    });
  });

  group('a part arriving on its own (R-51)', () {
    final missing = LibraryWorld(
      id: 'legend-of-dumah',
      edition: '2026-10-09',
      name: 'Legend of Dumah',
      byteLength: 88000000,
      installedAt: _installedAt,
      fingerprint: 'e' * 64,
      productions: const [LibraryProduction(id: 'whispers', title: 'Whispers from the Void', narration: 'legend-of-dumah.whispers.listening')],
    );

    ProviderContainer container({required bool wifi, required DeviceSettings settings, required _Installer installer, required _Notices notices}) {
      final made = ProviderContainer(
        overrides: [
          catalogueProvider.overrideWith((ref) async => [_dumah]),
          libraryStoreProvider.overrideWith((ref) async => _MissingStore(missing)),
          libraryRootProvider.overrideWith((ref) async => Directory.systemTemp.createTempSync('arke-parts-')),
          worldInstallerProvider.overrideWith((ref) async => installer),
          settingsProvider.overrideWith(() => _Settings(settings)),
          onWifiProvider.overrideWithValue(() async => wifi),
          noticesProvider.overrideWithValue(notices),
        ],
      );
      addTearDown(made.dispose);
      return made;
    }

    test('over Wi-Fi it comes, and a world whose Notify is on is told', () async {
      final installer = _Installer();
      final notices = _Notices();
      final parts = container(
        wifi: true,
        settings: const DeviceSettings(notify: {'legend-of-dumah'}),
        installer: installer,
        notices: notices,
      );
      final seen = <Map<String, PartArrival>>[];
      parts.listen(partsProvider, (_, next) => seen.add(next));
      await parts.read(partsProvider.notifier).check();
      expect(installer.added, ['d' * 64]);
      expect(seen.any((state) => state['legend-of-dumah']?.line() == 'Chapter 3 · 9 MB of 18 MB'), isTrue);
      expect(parts.read(partsProvider), isEmpty);
      expect(notices.told, ['legend-of-dumah']);
    });

    test('Wi-Fi only, on mobile data, it waits', () async {
      final installer = _Installer();
      final parts = container(wifi: false, settings: const DeviceSettings(), installer: installer, notices: _Notices());
      await parts.read(partsProvider.notifier).check();
      expect(installer.added, isEmpty);
      final waiting = parts.read(partsProvider)['legend-of-dumah']!;
      expect((waiting.waiting, waiting.line()), (true, 'Chapter 3 · 18 MB · Waiting'));
    });

    test('with Wi-Fi only off it comes over any network', () async {
      final installer = _Installer();
      final parts = container(wifi: false, settings: const DeviceSettings(wifiOnly: false), installer: installer, notices: _Notices());
      await parts.read(partsProvider.notifier).check();
      expect(installer.added, ['d' * 64]);
    });
  });

  test('chaptersLabel names one chapter, a run, or episodes', () {
    const one = CataloguePartChapter(id: 'a', number: 24, title: 'The Bell Ropes');
    const two = CataloguePartChapter(id: 'b', number: 25, title: 'Low Water');
    expect(chaptersLabel([one]), 'Chapter 24');
    expect(chaptersLabel([one, two]), 'Chapters 24–25');
    expect(chaptersLabel([one, two], episodes: true), 'Episodes 24–25');
  });
}

class _MissingStore extends LibraryStore {
  _MissingStore(this.world) : super(Directory.systemTemp);
  final LibraryWorld world;

  @override
  List<LibraryWorld> get worlds => [world];
}

class _Settings extends SettingsController {
  _Settings(this.fixed);
  final DeviceSettings fixed;

  @override
  Future<DeviceSettings> build() async => fixed;

  @override
  Future<void> change(DeviceSettings Function(DeviceSettings current) edit) async => state = AsyncData(edit(state.value ?? fixed));
}
