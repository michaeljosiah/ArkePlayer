import 'dart:io';
import 'dart:math' show max;

import 'package:arke_library/arke_library.dart';
import 'package:arke_world/arke_world.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/services.dart';
import '../../stories/application/stories.dart';
import '../../worlds/application/worlds.dart';

/// `28 m`, `1 h 32 m`: a film's length as the list's kind line writes it.
String filmLength(Duration length) {
  final minutes = max(1, (length.inSeconds / 60).round());
  return minutes < 60 ? '$minutes m' : '${minutes ~/ 60} h ${minutes % 60} m';
}

/// One film, or an episode of a series (P30 rule 6): what Arke's list says of it, and what of it is
/// here.
class FilmEpisode {
  const FilmEpisode({required this.productionId, required this.name, this.number, this.listed, this.held, this.item, this.watched = false});

  final String productionId;

  /// What its row and the player call it: `Episode 1`, the author's own title for it, or a film's.
  final String name;

  /// Its number in its series; null for a film alone.
  final int? number;
  final CatalogueProduction? listed;

  /// The installed production, once it is here as a film. An episode an older Player installed as a
  /// story is not: it is still to get.
  final LibraryProduction? held;

  /// What it plays as.
  final LibraryItem? item;

  /// Watched to its end once, whether or not it is still on the phone.
  final bool watched;

  bool get here => item != null;

  /// What Get fetches.
  CataloguePackage? get pin => listed?.pin;

  /// Here, and Arke's list names a newer package of it.
  bool get newer => here && pin?.fingerprint != null && held?.package != null && pin!.fingerprint != held!.package!.fingerprint;

  bool get begun => item?.inProgress ?? false;

  /// How far through it is, for its line; null until it is begun.
  double? get progress => begun ? item!.place!.progress : null;

  /// `12 m left`, `28 m`, or nothing known of it.
  String? get line {
    if (begun) {
      if ((item!.position, item!.duration) case (final at?, final length?)) return '${filmLength(length - at)} left';
    }
    if (held?.film case final film?) return filmLength(film.length);
    // `Film · 28 m`: what the list's kind line says after the kind.
    final said = listed?.kind.split(' · ').last;
    return said != null && said.contains(RegExp(r'\d')) ? said : null;
  }
}

/// A film or a series as one title (P30 rule 1): its world, its episodes in order, what comes next, and
/// the one its press is for.
class FilmTitle {
  const FilmTitle({
    required this.worldId,
    required this.worldName,
    required this.id,
    required this.title,
    required this.series,
    required this.episodes,
    this.world,
    this.listedWorld,
    this.listed,
    this.next,
  });

  /// The world its pages and downloads go by: the installed one's id, else the listed one's.
  final String worldId;
  final String worldName;
  final String id;
  final String title;
  final bool series;

  /// In order. A film alone is the one.
  final List<FilmEpisode> episodes;
  final LibraryWorld? world;
  final CatalogueWorld? listedWorld;

  /// Its entry in Arke's list: the series, or the film.
  final CatalogueProduction? listed;

  /// The next to come, once it has a date.
  final ({int number, DateTime date})? next;

  CatalogueTrailer? get trailer => listed?.trailer;

  /// `Series · 3 episodes`, `Film · 1 h 32 m`.
  String get kindLine => series
      ? 'Series · ${episodes.length == 1 ? '1 episode' : '${episodes.length} episodes'}'
      : ['Film', ?episodes.firstOrNull?.line?.replaceFirst(' left', '')].join(' · ');

  /// The one the press is for (P30 rule 3): the one being watched, else the first not yet watched
  /// after the last that was, else the last.
  FilmEpisode? get inHand {
    final begun = episodes.where((episode) => episode.begun).toList()..sort((a, b) => b.item!.place!.updatedAt.compareTo(a.item!.place!.updatedAt));
    if (begun.isNotEmpty) return begun.first;
    final after = episodes.lastIndexWhere((episode) => episode.watched) + 1;
    return episodes.skip(after).firstOrNull ?? episodes.where((episode) => !episode.watched).firstOrNull ?? episodes.lastOrNull;
  }

  /// Its newest episode came out in the last fortnight and has not been got or watched (P15a's `New`).
  bool fresh(DateTime now) {
    final newest = episodes.lastOrNull;
    final edition = newest?.pin?.edition;
    final out = edition == null || edition.length < 10 ? null : parseDay(edition.substring(0, 10));
    return newest != null && !newest.here && !newest.watched && out != null && now.difference(out) < const Duration(days: 14);
  }

  /// The episode after one of them, when there is one out.
  FilmEpisode? after(String productionId) => episodes.skipWhile((episode) => episode.productionId != productionId).skip(1).firstOrNull;
}

/// An episode's own name in its series: `Na Love or Juju: Episode 1` is `Episode 1`; one its author
/// titled keeps its number, `2 · The gate`.
String episodeName(String title, String series, int number) {
  final own = title.startsWith(series) ? title.substring(series.length).replaceFirst(RegExp(r'^\s*[:·–—-]\s*'), '').trim() : title.trim();
  if (own.isEmpty || own.toLowerCase() == 'episode $number') return 'Episode $number';
  return '$number · $own';
}

/// Every film and series of a world, from Arke's list and from what is here (P30 rule 1). Something
/// here that the list no longer names is kept, as everything the person has is.
List<FilmTitle> filmTitles({
  required CatalogueWorld? listed,
  required LibraryWorld? world,
  Map<String, LibraryItem> items = const {},
  Map<String, Map<String, Object?>> saves = const {},
}) {
  if (listed == null && world == null) return const [];
  final worldId = world?.id ?? listed!.id;
  final worldName = world?.name ?? listed!.name;
  final held = {
    for (final production in world?.productions ?? const <LibraryProduction>[])
      if (production.film != null) production.id: production,
  };
  final taken = <String>{};

  FilmEpisode episodeOf(String id, String title, {CatalogueProduction? entry, LibraryProduction? production, String? series, int? number}) {
    final item = items[production?.film?.item];
    taken.add(id);
    return FilmEpisode(
      productionId: id,
      name: series == null || number == null ? title : episodeName(title, series, number),
      number: number,
      listed: entry,
      held: production,
      item: item,
      watched: saves[LibraryStore.storyKey(worldId, id)]?['watched'] == true || (item?.finished ?? false),
    );
  }

  FilmTitle titleOf(String id, String title, List<FilmEpisode> episodes, {required bool series, CatalogueProduction? entry}) => FilmTitle(
    worldId: worldId,
    worldName: worldName,
    id: id,
    title: title,
    series: series,
    episodes: List.unmodifiable(episodes),
    world: world,
    listedWorld: listed,
    listed: entry,
    next: entry?.next,
  );

  final titles = <FilmTitle>[];
  for (final entry in listed?.productions ?? const <CatalogueProduction>[]) {
    if (!entry.isFilm || entry.id == null) continue;
    if (!entry.isSeries) {
      titles.add(
        titleOf(
          entry.id!,
          entry.title,
          [episodeOf(entry.id!, entry.title, entry: entry, production: held[entry.id])],
          series: false,
          entry: entry,
        ),
      );
      continue;
    }
    final episodes = [
      for (final episode in entry.episodes)
        if (episode.id case final id?) episodeOf(id, episode.title, entry: episode, production: held[id], series: entry.title, number: episode.episode!.number),
      // One of its own the list has dropped.
      for (final production in held.values)
        if (production.film!.series?.id == entry.id && !entry.episodes.any((episode) => episode.id == production.id))
          episodeOf(production.id, production.title, production: production, series: entry.title, number: production.film!.series!.number),
    ]..sort((a, b) => a.number!.compareTo(b.number!));
    titles.add(titleOf(entry.id!, entry.title, episodes, series: true, entry: entry));
  }
  // What is here and the list does not name.
  final rest = held.values.where((production) => !taken.contains(production.id)).toList();
  final series = <String, List<LibraryProduction>>{};
  for (final production in rest) {
    if (production.film!.series case final own?) {
      (series[own.id] ??= []).add(production);
    } else {
      titles.add(titleOf(production.id, production.title, [episodeOf(production.id, production.title, production: production)], series: false));
    }
  }
  for (final MapEntry(:key, value: productions) in series.entries) {
    final name = productions.first.film!.series!.title;
    titles.add(
      titleOf(
        key,
        name,
        [
          for (final production in productions)
            episodeOf(production.id, production.title, production: production, series: name, number: production.film!.series!.number),
        ]..sort((a, b) => a.number!.compareTo(b.number!)),
        series: true,
      ),
    );
  }
  return titles;
}

/// Whether an installed production is part of a film's title, so a shelf shows the title in its
/// place: a film, or one the list now says is one.
bool isOfFilm(LibraryProduction production, CatalogueWorld? listed) =>
    production.film != null ||
    (listed?.productions.any((entry) => entry.isFilm && (entry.id == production.id || entry.episodes.any((episode) => episode.id == production.id))) ?? false);

/// How many titles a world's page counts: what it holds, with what the list says is still to come,
/// a series as one.
int titlesOf(CatalogueWorld? listed, LibraryWorld? world) {
  final here = (world?.productions.where((production) => !isOfFilm(production, listed)).length ?? 0) + filmTitles(listed: listed, world: world).length;
  return max(here, listed?.productions.length ?? 0);
}

/// A world's films and series, by world id.
final filmTitlesProvider = Provider.family<List<FilmTitle>, String>((ref, worldId) {
  final world = ref.watch(installedWorldProvider(worldId));
  final catalogue = ref.watch(catalogueProvider).value ?? const <CatalogueWorld>[];
  return filmTitles(
    listed: listedFor(catalogue, world?.id ?? worldId),
    world: world,
    items: {for (final item in ref.watch(libraryItemsProvider).value ?? const <LibraryItem>[]) item.id: item},
    saves: ref.watch(storySavesProvider).value ?? const {},
  );
});

/// A film or a series by its own id, or by the id of one of its episodes; null when a world has none.
final filmTitleProvider = Provider.family<FilmTitle?, (String, String)>((ref, key) {
  final (worldId, id) = key;
  return ref.watch(filmTitlesProvider(worldId)).where((title) => title.id == id || title.episodes.any((episode) => episode.productionId == id)).firstOrNull;
});

/// The film or episode an item plays, for the player it is opened in; null for an added file.
final filmOfItemProvider = Provider.family<({FilmTitle title, FilmEpisode episode})?, String>((ref, itemId) {
  final worlds = ref.watch(libraryWorldsProvider).value ?? const <LibraryWorld>[];
  final world = worlds.where((world) => world.productions.any((production) => production.film?.item == itemId)).firstOrNull;
  if (world == null) return null;
  for (final title in ref.watch(filmTitlesProvider(world.id))) {
    for (final episode in title.episodes) {
      if (episode.item?.id == itemId) return (title: title, episode: episode);
    }
  }
  return null;
});

/// An installed film, read (SPEC-058 R-105): its document, and where its stills are on the phone.
class LoadedFilm {
  const LoadedFilm({required this.production, required this.document, required this.pathOf});

  final LibraryProduction production;
  final FilmDocument document;

  /// An asset id's file.
  final String Function(String assetId) pathOf;
}

/// A film here, by world and production id; null when it is not, or its document cannot be read.
final loadedFilmProvider = FutureProvider.family<LoadedFilm?, (String, String)>((ref, key) async {
  final (worldId, productionId) = key;
  final world = ref.watch(installedWorldProvider(worldId));
  final production = world?.productions.where((production) => production.id == productionId).firstOrNull;
  final film = production?.film;
  final package = production?.package;
  if (production == null || film == null || package == null) return null;
  final store = await ref.watch(libraryStoreProvider.future);
  final separator = Platform.pathSeparator;
  final folder = store.resolve(package.folder);
  try {
    final manifest = switch (readWorldManifest(await File('$folder$separator$worldManifestFile').readAsString())) {
      WorldManifestOk(:final manifest) => manifest,
      WorldManifestRefused() => null,
    };
    if (manifest == null) return null;
    final document = switch (readFilm(await File(store.resolve(film.document)).readAsString(), manifest.assets)) {
      FilmOk(:final document) => document,
      FilmRefused() => null,
    };
    if (document == null) return null;
    return LoadedFilm(
      production: production,
      document: document,
      pathOf: (assetId) => '$folder$separator${manifest.assets[assetId]!.path.replaceAll('/', separator)}',
    );
  } on FileSystemException {
    return null;
  }
});

/// A film watched to its end (P30 rule 14): it keeps its tick, and counts as reading the book as far
/// as it goes, so the people and places met by then are found. The book's own place does not move.
Future<void> markWatched(LibraryStore store, String worldId, LibraryProduction production) async {
  final kept = store.stories[LibraryStore.storyKey(worldId, production.id)];
  if (kept?['watched'] != true) await store.keepStory(worldId, production.id, {...?kept, 'watched': true});
  if (production.film?.reaches case final reaches?) await store.reveal(worldId, reaches.production, reaches.chapter);
}

/// [markWatched], for the player. Replaced in tests.
final filmWatchedProvider = Provider<Future<void> Function(String worldId, LibraryProduction production)>(
  (ref) =>
      (worldId, production) async => markWatched(await ref.read(libraryStoreProvider.future), worldId, production),
);

/// What a person goes on to once the last episode out is watched (P30 rule 13): the world's own book,
/// from the chapter after the one the film reaches. Null when the film names none, or the book has no
/// such chapter.
class KeepGoing {
  const KeepGoing({required this.production, required this.title, required this.line, this.item, this.startAt});

  /// The book's production id.
  final String production;

  /// `4 · My Friend Ade`, or the book's own title before it is on the phone.
  final String title;

  /// `Audiobook · 29 m`.
  final String line;

  /// What it plays, and where; null while the book is not on the phone.
  final LibraryItem? item;
  final Duration? startAt;
}

KeepGoing? keepGoing({
  required ({String production, int chapter})? reaches,
  required CatalogueWorld? listed,
  required LibraryWorld? world,
  required Map<String, LibraryItem> items,
}) {
  if (reaches == null) return null;
  final held = world?.productions.where((production) => production.id == reaches.production).firstOrNull;
  if (items[held?.narration] case final narration?) {
    for (var i = 0; i < narration.chapters.length; i++) {
      if (chapterNumber(narration.chapters, i) != reaches.chapter + 1) continue;
      final start = narration.chapters[i].start;
      final end = i + 1 < narration.chapters.length ? narration.chapters[i + 1].start : narration.duration;
      return KeepGoing(
        production: reaches.production,
        title: numberedTitle(narration.chapters, i),
        line: ['Audiobook', if (end != null) filmLength(end - start)].join(' · '),
        item: narration,
        startAt: start,
      );
    }
    return null;
  }
  // A book alone opens where it was left; its chapters are places in its text, not times.
  if (items[held?.book] case final book?) return KeepGoing(production: reaches.production, title: book.title, line: 'Book', item: book);
  final entry = listed?.productions.where((production) => production.id == reaches.production).firstOrNull;
  return entry == null ? null : KeepGoing(production: reaches.production, title: entry.title, line: entry.kind);
}

/// A trailer on the phone, fetched the first time it is asked for, by its SHA-256.
final trailerFileProvider = FutureProvider.autoDispose.family<File, String>((ref, sha256) async {
  final catalogue = await ref.watch(catalogueProvider.future);
  final pin = catalogue
      .expand((world) => world.productions)
      .expand((production) => [production, ...production.episodes])
      .map((production) => production.trailer)
      .nonNulls
      .firstWhere((trailer) => trailer.sha256 == sha256);
  final installer = await ref.read(worldInstallerProvider.future);
  final cancel = InstallCancel();
  ref.onDispose(cancel.cancel);
  return installer.fetchTrailer(pin, cancel: cancel);
});

/// Whether the next episode opens full screen, as the one before it ended: set as it hands on, and
/// taken once.
class FilmHandOn {
  bool _full = false;
  void keepFullScreen() => _full = true;
  bool take() {
    final full = _full;
    _full = false;
    return full;
  }
}

final filmHandOnProvider = Provider<FilmHandOn>((ref) => FilmHandOn());
