// P30: a film or a series from a world — its one title, its page and its press, the player's chapters
// and titles, and where an episode ends.
import 'dart:async';
import 'dart:io';

import 'package:arke_library/arke_library.dart';
import 'package:arke_player/app/router/routes.dart';
import 'package:arke_player/features/films/application/films.dart';
import 'package:arke_player/features/films/presentation/film_widgets.dart';
import 'package:arke_player/features/parts/application/notices.dart';
import 'package:arke_player/features/players/application/players.dart';
import 'package:arke_player/features/players/presentation/film_screen.dart';
import 'package:arke_player/features/worlds/application/worlds.dart';
import 'package:arke_player/features/worlds/presentation/row_widgets.dart';
import 'package:arke_player/features/worlds/presentation/world_shelf.dart';
import 'package:arke_publication/arke_publication.dart';
import 'package:arke_world/arke_world.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'film_fixture.dart';

final _world = Routes.worldsWorld(jujuId);
final _page = Routes.production(_world, seriesId);
final _player = Routes.open(filmItemId(episode1));
const _turned = Size(844, 390);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

/// A press by its words, the detail after them included.
Finder _press(String text) => find.byWidgetPredicate((widget) => widget is Text && (widget.data ?? widget.textSpan?.toPlainText()) == text);

void main() {
  group('what a film is called', () {
    test('an episode is its own name in its series, and a titled one keeps its number', () {
      expect(episodeName('Na Love or Juju: Episode 1', 'Na Love or Juju', 1), 'Episode 1');
      expect(episodeName('Na Love or Juju', 'Na Love or Juju', 2), 'Episode 2');
      expect(episodeName('Na Love or Juju: The gate', 'Na Love or Juju', 3), '3 · The gate');
      expect(episodeName('Gold on Gold', 'Na Love or Juju', 1), '1 · Gold on Gold');
    });

    test('a length as the list writes it', () {
      expect(filmLength(const Duration(milliseconds: 1666041)), '28 m');
      expect(filmLength(const Duration(minutes: 92)), '1 h 32 m');
      expect(filmLength(const Duration(seconds: 20)), '1 m');
    });
  });

  group('the one its press is for (P30 rule 3)', () {
    FilmTitle title(List<TestEpisode> episodes) => filmTitles(
      listed: jujuListed(episodes),
      world: jujuWorld(episodes),
      items: {
        for (final episode in episodes)
          if (episode.here)
            filmItemId(episode.id): LibraryItem(
              id: filmItemId(episode.id),
              format: FileFormat.mp4,
              title: 'x',
              byteLength: 1,
              addedAt: DateTime.utc(2026, 12, 9),
              file: 'x',
              duration: episode.length,
              finished: episode.watched && episode.at == null,
              place: episode.at == null ? null : Place(position: episode.at, progress: 0.4, updatedAt: DateTime.utc(2026, 12, 9)),
            ),
      },
      saves: {
        for (final episode in episodes)
          if (episode.watched) '$jujuId/${episode.id}': {'watched': true},
      },
    ).single;

    test('the first, then the one being watched, then the next not watched', () {
      expect(title(const [TestEpisode(1), TestEpisode(2)]).inHand!.number, 1);
      expect(title(const [TestEpisode(1, here: true, watched: true), TestEpisode(2)]).inHand!.number, 2);
      expect(title(const [TestEpisode(1, here: true, at: Duration(minutes: 3)), TestEpisode(2, watched: true)]).inHand!.number, 1);
      // Watched to the second and taken off the phone: the third, not back to the first.
      expect(title(const [TestEpisode(1), TestEpisode(2, watched: true), TestEpisode(3)]).inHand!.number, 3);
      // Everything seen: the one never watched, else the last.
      expect(title(const [TestEpisode(1), TestEpisode(2, watched: true)]).inHand!.number, 1);
      expect(title(const [TestEpisode(1, watched: true), TestEpisode(2, watched: true)]).inHand!.number, 2);
    });

    test('one the list has dropped stays, in its place', () {
      final held = jujuWorld(const [TestEpisode(1, here: true), TestEpisode(2, here: true)]);
      final series = filmTitles(listed: jujuListed(const [TestEpisode(2)]), world: held).single;
      expect(series.episodes.map((episode) => episode.number), [1, 2]);
      final unlisted = filmTitles(listed: null, world: held).single;
      expect((unlisted.id, unlisted.title, unlisted.episodes.length), (seriesId, 'Na Love or Juju', 2));
      expect(titlesOf(null, held), 2, reason: 'the book, and the series as one');
    });
  });

  group('Keep going (P30 rule 13)', () {
    LibraryItem narration(List<String> titles) => LibraryItem(
      id: narrationId,
      format: FileFormat.listening,
      title: 'Na love or Juju',
      byteLength: 1,
      addedAt: DateTime.utc(2026),
      file: 'x',
      duration: Duration(minutes: 10 * titles.length),
      chapters: [
        for (final (i, title) in titles.indexed)
          Chapter(
            title: title,
            start: Duration(minutes: 10 * i),
          ),
      ],
    );
    KeepGoing? going(List<String> titles) =>
        keepGoing(reaches: (production: jujuId, chapter: 3), listed: null, world: jujuWorld(const []), items: {narrationId: narration(titles)});

    test('the chapter after the one it reaches, as the book counts them', () {
      final next = going(['One', 'Two', 'Three', 'Four'])!;
      expect((next.title, next.line, next.startAt), ('4 · Four', 'Audiobook · 10 m', const Duration(minutes: 30)));
      // A prologue takes no number (SPEC-047 R-2).
      expect(going(['Prologue', 'One', 'Two', 'Three', 'Four'])!.startAt, const Duration(minutes: 40));
    });

    test('nothing when the book goes no further, or the film names none', () {
      expect(going(['One', 'Two', 'Three']), isNull);
      expect(keepGoing(reaches: null, listed: null, world: null, items: const {}), isNull);
    });

    test('the book itself, before it is on the phone', () {
      final next = keepGoing(reaches: (production: jujuId, chapter: 3), listed: jujuListed(const []), world: null, items: const {})!;
      expect((next.title, next.item), ('Na love or Juju', null));
    });
  });

  test('watched to the end, it keeps its tick and counts as reading that far (P30 rule 14)', () async {
    final dir = await Directory.systemTemp.createTemp('arke_film_watch_');
    final store = LibraryStore(dir);
    await store.load();
    await store.keepStory(jujuId, episode1, {'route': <String>[]});
    await markWatched(store, jujuId, filmProduction(const TestEpisode(1, here: true)));
    expect(store.revealed[jujuId], {jujuId: 3});
    expect(store.stories['$jujuId/$episode1'], {'route': <String>[], 'watched': true});
    await store.close();
    await dir.delete(recursive: true);
  });

  group('Notify (P30j)', () {
    final one = jujuListed(const [TestEpisode(1)]);
    final two = jujuListed(const [TestEpisode(1), TestEpisode(2)]);

    test('what was out when a phone began is not news; the next episode is, once', () {
      final began = filmNews([one], null);
      expect(began.news, isEmpty);
      final later = filmNews([two], began.told);
      expect(later.news.map((news) => (news.title.id, news.film.id)), [(seriesId, 'na-love-or-juju-episode-2')]);
      expect(filmNews([two], later.told).news, isEmpty);
      // A list that loses one and has it back does not tell of it twice.
      expect(filmNews([two], filmNews([one], later.told).told).news, isEmpty);
    });

    test('one already here, or one this Player cannot play, is not news', () {
      final told = filmNews([one], null).told;
      expect(
        filmNews(
          [two],
          told,
          installed: [
            jujuWorld(const [TestEpisode(2, here: true)]),
          ],
        ).news,
        isEmpty,
      );
      expect(
        filmNews([
          jujuListed(const [TestEpisode(1), TestEpisode(2, version: 9)]),
        ], told).news,
        isEmpty,
      );
    });
  });

  group('on its world’s page (P30a)', () {
    testWidgets('a series is one title beside the book, and opens its own page', (tester) async {
      await pumpFilm(tester, _world, size: const Size(390, 1400), episodes: const [TestEpisode(1), TestEpisode(2)]);
      await _settle(tester);
      expect(find.text('Romance · 2 titles'), findsOneWidget);
      expect(find.byType(PosterTile), findsNWidgets(2));
      expect(find.text('Series · 2 episodes'), findsOneWidget);
      await tester.tap(find.text('Series · 2 episodes'));
      await _settle(tester);
      expect(find.text('Episodes'), findsOneWidget);
    });

    testWidgets('before the world is here too', (tester) async {
      await pumpFilm(tester, _world, size: const Size(390, 1400), episodes: const [TestEpisode(1)], installed: false);
      await _settle(tester);
      expect(_press('Start · 1.1 GB'), findsOneWidget, reason: 'Start brings no film');
      await tester.tap(find.text('Series · 1 episode'));
      await _settle(tester);
      expect(_press('Get · 577 MB'), findsOneWidget);
    });

    testWidgets('a world here only for its film still offers Start, and all its titles', (tester) async {
      await pumpFilm(tester, _world, episodes: const [TestEpisode(1, here: true)], bookHere: false);
      await _settle(tester);
      expect(_press('Start · 1.1 GB'), findsOneWidget);
      expect(_press('Update · 1.1 GB'), findsNothing);
      expect(find.byType(PosterTile), findsNWidgets(2));
      expect(find.text('Na love or Juju'), findsOneWidget);
    });
  });

  group('its page (P30b – P30d)', () {
    testWidgets('not here: Get and its size, the trailer, and Get fetches that episode alone', (tester) async {
      final heard = await pumpFilm(tester, _page, episodes: const [TestEpisode(1)]);
      await _settle(tester);
      expect(find.text('Series · 1 episode'), findsOneWidget);
      expect(find.text('Trailer'), findsOneWidget);
      await tester.tap(_press('Get · 577 MB'));
      await _settle(tester);
      expect(heard.asked, [(episode1, 577000000)]);
    });

    testWidgets('an 18+ world asks first, with what Get would bring', (tester) async {
      final heard = await pumpFilm(tester, _page, episodes: const [TestEpisode(1)], adult: false);
      await _settle(tester);
      await tester.tap(_press('Get · 577 MB'));
      await _settle(tester);
      expect(find.text('Romance · 577 MB'), findsOneWidget);
      expect(heard.asked, isEmpty);
      await tester.tap(find.text('I am 18 or older · Get'));
      await _settle(tester);
      expect(heard.asked, [(episode1, 577000000)]);
    });

    testWidgets('coming: its download where the press was', (tester) async {
      await pumpFilm(tester, _page, episodes: const [TestEpisode(1)], installing: {episode1: const Installing(Downloading(288000000, 577000000))});
      await _settle(tester);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.textContaining('Downloading'), findsWidgets);
      expect(_press('Get · 577 MB'), findsNothing);
    });

    testWidgets('here: Continue and the time left, and no trailer', (tester) async {
      await pumpFilm(tester, _page, episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 15, seconds: 41))]);
      await _settle(tester);
      expect(_press('Continue · 12 m left'), findsOneWidget);
      expect(find.text('Trailer'), findsNothing);
    });

    testWidgets('a newer package is an Update under it', (tester) async {
      final heard = await pumpFilm(tester, _page, episodes: const [TestEpisode(1, here: true)], fingerprint: 'f' * 64);
      await _settle(tester);
      await tester.tap(_press('Update · 577 MB'));
      await _settle(tester);
      expect(heard.asked, [(episode1, 577000000)]);
    });

    testWidgets('later: watched, in hand, new and still to come', (tester) async {
      await pumpFilm(
        tester,
        _page,
        size: const Size(390, 1800),
        episodes: const [
          TestEpisode(1, here: true, watched: true),
          TestEpisode(2, here: true, at: Duration(minutes: 20), minutes: 29),
          TestEpisode(3, minutes: 31, megabytes: 610),
        ],
        next: (number: 4, date: DateTime.utc(2027, 1, 23)),
      );
      await _settle(tester);
      expect(_press('Continue · Episode 2'), findsOneWidget);
      final rows = tester.widgetList<FilmEpisodeRow>(find.byType(FilmEpisodeRow)).toList();
      expect(rows, hasLength(4));
      final said = tester
          .widgetList<Semantics>(find.descendant(of: find.byType(FilmEpisodeRow), matching: find.byType(Semantics)))
          .map((semantics) => semantics.properties.label)
          .nonNulls
          .where((label) => label.startsWith('Episode'));
      expect(said, ['Episode 1, 28 m, Watched', 'Episode 2, 9 m left, Play', 'Episode 3, New, 31 m, Get', 'Episode 4, Sat 23 Jan']);
    });

    testWidgets('a date gone by is not shown', (tester) async {
      await pumpFilm(tester, _page, size: const Size(390, 1800), episodes: const [TestEpisode(1)], next: (number: 2, date: DateTime.utc(2026, 12, 8)));
      await _settle(tester);
      expect(find.text('Episode 2'), findsNothing);
    });

    testWidgets('its people are those in it who have been met', (tester) async {
      await pumpFilm(tester, _page, size: const Size(390, 1800), episodes: const [TestEpisode(1, here: true)], reach: const GuideReach());
      await _settle(tester);
      expect(find.text('Musa'), findsOneWidget);
      expect(find.text('Nkechi Obi'), findsNothing, reason: 'she waits for Chapter 2');
      expect(find.text('Kemi'), findsNothing);
    });

    testWidgets('⋯ takes an episode off the phone', (tester) async {
      await pumpFilm(tester, _page, episodes: const [TestEpisode(1, here: true)]);
      await _settle(tester);
      await tester.tap(find.bySemanticsLabel('More').last);
      await _settle(tester);
      expect(find.text('Remove Episode 1'), findsOneWidget);
      expect(find.text('577 MB of 41 GB free'), findsOneWidget);
    });

    testWidgets('text at 200% clips no press', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpFilm(tester, _page, episodes: const [TestEpisode(1), TestEpisode(2)]);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(ShelfPress), findsWidgets);
    });
  });

  group('the player (P30e – P30h)', () {
    testWidgets('names the chapter playing, and its list goes to one', (tester) async {
      final heard = await pumpFilm(tester, _player, episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 7, seconds: 8))]);
      await _settle(tester);
      expect(find.text('NA LOVE OR JUJU'), findsOneWidget);
      expect(find.text('Episode 1 · Gold on Gold'), findsOneWidget);
      await tester.tap(find.byTooltip('Chapters'));
      await _settle(tester);
      await tester.tap(find.text('Suya at Midnight'));
      await _settle(tester);
      expect(heard.reel.seeks.last, const Duration(milliseconds: 667750));
      expect(find.text('Episode 1 · Suya at Midnight'), findsOneWidget);
    });

    testWidgets('turned, the chapters are along the foot', (tester) async {
      final heard = await pumpFilm(
        tester,
        _player,
        size: _turned,
        episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 7))],
      );
      await _settle(tester);
      expect(find.text('7:00 / 27:46'), findsOneWidget);
      await tester.tap(find.byTooltip('Chapters'));
      await _settle(tester);
      expect(find.text('19:10'), findsOneWidget);
      await tester.tap(find.text('Ofada for Two'));
      await _settle(tester);
      expect(heard.reel.seeks.last, const Duration(milliseconds: 1150208));
      expect(find.text('19:10'), findsNothing, reason: 'the strip closes');
    });

    testWidgets('Skip titles shows while they run, without a tap, and goes past them', (tester) async {
      final heard = await pumpFilm(
        tester,
        _player,
        size: _turned,
        episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 2))],
      );
      await _settle(tester);
      expect(find.text('Skip titles'), findsNothing);
      await heard.reel.seek(const Duration(minutes: 2, seconds: 20));
      await tester.pump(const Duration(seconds: 3));
      await _settle(tester);
      expect(find.text('Skip titles'), findsOneWidget);
      await tester.tap(find.text('Skip titles'));
      await _settle(tester);
      expect(heard.reel.position, const Duration(milliseconds: 176917));
      expect(find.text('Skip titles'), findsNothing);
    });

    testWidgets('with no captions there is no button', (tester) async {
      await pumpFilm(tester, _player, episodes: const [TestEpisode(1, here: true)], captions: true);
      await _settle(tester);
      expect(find.byTooltip('Captions'), findsNothing);
      expect(find.byTooltip('Full screen'), findsOneWidget);
    });

    testWidgets('left part way, it keeps the place; left in its credits, it is watched', (tester) async {
      var heard = await pumpFilm(tester, _player, episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 7))]);
      await _settle(tester);
      await tester.pumpWidget(const SizedBox());
      expect(heard.places.last, (filmItemId(episode1), const Duration(minutes: 7), false));
      expect(heard.watched, isEmpty);

      heard = await pumpFilm(tester, _player, episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 27, seconds: 40))]);
      await _settle(tester);
      await tester.pumpWidget(const SizedBox());
      expect(heard.places.last.$3, isTrue);
      expect(heard.watched, [episode1]);
      expect(tester.takeException(), isNull);
    });
  });

  group('when the phone’s player gives out', () {
    testWidgets('a film that stops part way keeps the place it had', (tester) async {
      final heard = await pumpFilm(tester, _player, episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 7))]);
      await _settle(tester);
      heard.places.clear();
      heard.reel.fail();
      await tester.pump();
      expect(find.text('Can’t open this file'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      expect(heard.places, isEmpty);
    });

    testWidgets('left while it opens, its player is closed once it has', (tester) async {
      final opening = Completer<void>();
      final heard = await pumpFilm(tester, _player, episodes: const [TestEpisode(1, here: true)], reel: PictureFilm()..opening = opening);
      await tester.pumpWidget(const SizedBox());
      expect(heard.reel.disposed, isFalse);
      opening.complete();
      await tester.pump();
      expect(heard.reel.disposed, isTrue);
      expect(heard.reel.playing, isFalse);
    });

    testWidgets('a newer package of it waits until it is left', (tester) async {
      await pumpFilm(tester, _player, episodes: const [TestEpisode(1, here: true)]);
      await _settle(tester);
      final films = ProviderScope.containerOf(tester.element(find.byType(FilmScreen))).read(filmsOnScreenProvider);
      var gone = false;
      unawaited(films.gone((item) => item.id == filmItemId(episode1)).then((_) => gone = true));
      await films.gone((item) => item.id == 'another');
      await tester.pump();
      expect(gone, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(gone, isTrue);
    });
  });

  testWidgets('one here plays, though the list has moved on to a version only a newer app plays', (tester) async {
    await pumpFilm(tester, _world, episodes: const [TestEpisode(1, here: true, version: 2)]);
    await _settle(tester);
    expect(find.text('Update app'), findsNothing);
    await pumpFilm(tester, _page, episodes: const [TestEpisode(1, here: true, version: 2)]);
    await _settle(tester);
    expect(find.text('Update app'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsWidgets);
  });

  group('the end (P30i, P30j)', () {
    const both = [TestEpisode(1, here: true, at: Duration(minutes: 20)), TestEpisode(2, here: true, minutes: 29, picture: 'juju-w-tunde.jpg')];

    testWidgets('the ten seconds are ten with the phone’s animations off', (tester) async {
      debugSemanticsDisableAnimations = true;
      final heard = await pumpFilm(tester, _player, episodes: both);
      await _settle(tester);
      heard.reel.end();
      await tester.pump();
      await tester.pump(const Duration(seconds: 9));
      debugSemanticsDisableAnimations = null;
      expect(find.text('Not now'), findsOneWidget);
      expect(heard.reel.opened, isNot(contains('juju-w-tunde.jpg')));
    });

    testWidgets('Not now at the last moment is not now', (tester) async {
      final heard = await pumpFilm(tester, _player, episodes: both);
      await _settle(tester);
      heard.reel.end();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 9900));
      await tester.tap(find.text('Not now'));
      await tester.pump(const Duration(seconds: 3));
      await _settle(tester);
      expect(heard.reel.opened, isNot(contains('juju-w-tunde.jpg')));
    });

    testWidgets('the next episode plays by itself after ten seconds', (tester) async {
      final heard = await pumpFilm(
        tester,
        _player,
        episodes: const [
          TestEpisode(1, here: true, at: Duration(minutes: 20)),
          TestEpisode(2, here: true, minutes: 29, picture: 'juju-w-tunde.jpg'),
        ],
      );
      await _settle(tester);
      heard.reel.end();
      await tester.pump();
      await tester.pump(const Duration(seconds: 9));
      expect(find.text('Episode 2'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
      expect(heard.watched, [episode1]);
      expect(heard.places.last.$3, isTrue);
      await tester.pump(const Duration(seconds: 2));
      await _settle(tester);
      expect(find.text('Not now'), findsNothing);
      expect(heard.reel.opened, contains('juju-w-tunde.jpg'));
    });

    testWidgets('not on the phone, it is got, and nothing counts', (tester) async {
      final heard = await pumpFilm(
        tester,
        _player,
        episodes: const [
          TestEpisode(1, here: true, at: Duration(minutes: 20)),
          TestEpisode(2, minutes: 29, megabytes: 610),
        ],
      );
      await _settle(tester);
      heard.reel.end();
      await tester.pump();
      await tester.pump(const Duration(seconds: 20));
      await tester.tap(_press('Get · 610 MB'));
      await _settle(tester);
      expect(heard.asked, [('na-love-or-juju-episode-2', 610000000)]);
      expect(find.text('Not now'), findsOneWidget);
    });

    testWidgets('with none to come: Caught up, Notify, the book from where it stops, and who was in it', (tester) async {
      final heard = await pumpFilm(
        tester,
        _player,
        size: const Size(390, 1200),
        episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 20))],
      );
      await _settle(tester);
      heard.reel.end();
      await tester.pump();
      await _settle(tester);
      expect(find.text('Caught up'), findsOneWidget);
      expect(find.text('Notify'), findsOneWidget);
      expect(find.text('4 · My Friend Ade'), findsOneWidget);
      expect(find.text('Audiobook · 29 m'), findsOneWidget);
      expect(find.text('Tunde'), findsOneWidget);
    });

    testWidgets('a date, once the next has one', (tester) async {
      final heard = await pumpFilm(
        tester,
        _player,
        size: const Size(390, 1200),
        episodes: const [TestEpisode(1, here: true, at: Duration(minutes: 20))],
        next: (number: 2, date: DateTime.utc(2027, 1, 23)),
      );
      await _settle(tester);
      heard.reel.end();
      await tester.pump();
      await _settle(tester);
      expect(find.text('Episode 2 · Sat 23 Jan'), findsOneWidget);
    });
  });
}
