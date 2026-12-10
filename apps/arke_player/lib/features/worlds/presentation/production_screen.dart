import 'dart:io';

import 'package:arke_library/arke_library.dart';
import 'package:arke_world/arke_world.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../app/services.dart';
import '../../../app/theme/tokens.dart';
import '../../../app/widgets/shelf.dart';
import '../../comics/presentation/comic_production_screen.dart';
import '../../films/application/films.dart';
import '../../films/presentation/film_title_screen.dart';
import '../../players/application/music.dart';
import '../../players/application/players.dart';
import '../../players/presentation/episode_rows.dart';
import '../../players/presentation/music_widgets.dart';
import '../../stories/presentation/story_production_screen.dart';
import '../application/discover.dart';
import '../application/guides.dart';
import '../application/worlds.dart';
import 'album_screen.dart';
import 'guide_widgets.dart';
import 'world_screen.dart';
import 'world_shelf.dart';
import 'world_widgets.dart';

/// The author's schedule as written (SPEC-058 R-53, P15e, P15f): `Fridays`, `Daily`,
/// `Mondays · Next 26 Oct`; a `Next` that has passed is dropped, so nothing shown is stale.
String? scheduleLine(WorldSchedule? schedule, DateTime now) {
  if (schedule == null) return null;
  final day = switch (schedule.day) {
    null => null,
    ScheduleDay.daily => 'Daily',
    final ScheduleDay day => '${day.name[0].toUpperCase()}${day.name.substring(1)}s',
  };
  final next = upcoming(schedule, now);
  final line = [?day, if (next != null) 'Next ${shortDate(next)}'].join(' · ');
  return line.isEmpty ? null : line;
}

/// The schedule's next date, unless it has passed.
DateTime? upcoming(WorldSchedule? schedule, DateTime now) {
  final next = schedule?.next;
  return next == null || next.isBefore(DateTime.utc(now.year, now.month, now.day)) ? null : next;
}

/// `30 Oct`.
String shortDate(DateTime day) => '${day.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][day.month - 1]}';

/// A production of an installed world: P1e's show page, for what the MVP's players open. The
/// picture, the title, one meta line and the author's schedule (P15e), then `Play` — or `Continue ·
/// Chapter 3 · 12:04` when this device holds a place — with `Read` beside it for a book with its
/// narration (P9 rule 7), and the narration's Chapters: each its length and, for one that came in a
/// part, its day; `New` until it plays (R-52); heard ones ticked; the author's next date as a dashed
/// last row (R-53). A book released in parts reads as one: Read opens the part being read, or the
/// first not finished (R-50). What P1e draws for shares (the download and its size) is absent.
///
/// The world's music heard in the production follows its chapters as its **Music**, and a chapter
/// that holds a song carries a note (SPEC-058 R-77, P17g). A music production's page is its album's
/// (R-74).
class ProductionScreen extends ConsumerWidget {
  const ProductionScreen({required this.worldId, required this.productionId, required this.worldLocation, super.key});

  final String worldId;
  final String productionId;

  /// The world page's path, which this page is pushed under.
  final String worldLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Through a world's old id too (SPEC-058 R-30): a link from before it was updated still opens it.
    final world = ref.watch(installedWorldProvider(worldId));
    // A film or a series is one page, whether or not any of it is here yet (P30 rule 2).
    if (ref.watch(filmTitleProvider((worldId, productionId))) case final film?) return FilmTitleScreen(film: film, worldLocation: worldLocation);
    final production = world?.productions.where((production) => production.id == productionId).firstOrNull;
    final store = ref.watch(libraryStoreProvider).value;
    final items = {for (final item in ref.watch(libraryItemsProvider).value ?? const <LibraryItem>[]) item.id: item};
    // A graphic novel opens its own page before it is on the phone, with Get (P21 call 35); one an
    // older Player installed without its comic is as good as not here.
    if (production == null || (production.comic == null && production.music == null && production.story == null)) {
      final listed = listedFor(ref.watch(catalogueProvider).value ?? const [], world?.id ?? worldId);
      final comic = listed?.productions.where((listed) => listed.id == productionId && listed.comic != null).firstOrNull;
      if (listed != null && comic != null) return ComicProductionScreen(world: world, listed: listed, listedProduction: comic);
    }
    if (world == null || production == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Removed')),
      );
    }
    if (production.music != null) return AlbumScreen(world: world, production: production, worldLocation: worldLocation);
    if (production.story != null) return StoryProductionScreen(world: world, production: production);
    if (production.comic != null) return ComicProductionScreen(world: world, production: production);
    final narration = items[production.narration];
    final book = bookNow(production, items);
    final kind = productionKind(book: book != null, narration: narration != null, length: narration?.duration);
    final first = narration ?? book;
    final now = ref.watch(clockProvider)();
    final listed = listedFor(ref.watch(catalogueProvider).value ?? const [], world.id);
    final scheduled = scheduleLine(listed?.productions.where((listed) => listed.id == production.id).firstOrNull?.schedule, now);

    void open(LibraryItem item) => context.push(Routes.open(item.id));

    return Scaffold(
      // Its chapters and its music run long: once the hero has gone, a head says whose they are (P17g).
      body: ScrolledHead(
        title: production.title,
        child: ListView(
          padding: EdgeInsets.only(bottom: footRoom(context)),
          children: [
            WorldHero(
              picture: libraryPicture(store, production.picture ?? narration?.cover ?? book?.cover ?? world.keyArt),
              title: production.title,
              meta: [kind, ?production.author].join(' · '),
              child: first == null && scheduled == null
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (scheduled != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today_outlined, size: 15, color: ArkeColors.mediaOverlayForeground),
                                const SizedBox(width: 6),
                                Text(
                                  scheduled,
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ArkeColors.mediaOverlayForeground.withValues(alpha: 0.74)),
                                ),
                              ],
                            ),
                          ),
                        if (first != null)
                          HeroPress(
                            icon: Icons.play_arrow_rounded,
                            label: first.inProgress ? 'Continue' : (narration != null ? 'Play' : 'Read'),
                            detail: first.inProgress ? _where(first) : null,
                            onPressed: () => open(first),
                          ),
                        if (narration != null && book != null) HeroSecondPress(icon: Icons.menu_book_rounded, label: 'Read', onPressed: () => open(book)),
                      ],
                    ),
            ),
            ProductionContents(world: world, production: production, worldLocation: worldLocation),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  /// `Chapter 3 · 12:04` for narration, the time into its chapter; nothing for a book.
  static String? _where(LibraryItem item) {
    final position = item.position;
    if (position == null) return null;
    final index = _chapterAt(item);
    if (index == null) return formatClock(position);
    return '${chapterName(item.chapters, index)} · ${formatClock(position - item.chapters[index].start)}';
  }

  static int? _chapterAt(LibraryItem item) {
    final position = item.position;
    if (position == null || item.chapters.isEmpty) return null;
    var index = 0;
    for (final (i, chapter) in item.chapters.indexed) {
      if (chapter.start <= position) index = i;
    }
    return index;
  }

  static Duration? _chapterLength(LibraryItem item, int index) {
    final end = index + 1 < item.chapters.length ? item.chapters[index + 1].start : item.duration;
    return end == null ? null : end - item.chapters[index].start;
  }
}

/// A title's Chapters and the world's Music heard in it: on its own page, and on the page of a world
/// that has only it (P22i, call 44).
class ProductionContents extends ConsumerWidget {
  const ProductionContents({required this.world, required this.production, required this.worldLocation, super.key});

  final LibraryWorld world;
  final LibraryProduction production;
  final String worldLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = {for (final item in ref.watch(libraryItemsProvider).value ?? const <LibraryItem>[]) item.id: item};
    final narration = items[production.narration];
    final now = ref.watch(clockProvider)();
    final listed = listedFor(ref.watch(catalogueProvider).value ?? const [], world.id);
    final schedule = listed?.productions.where((listed) => listed.id == production.id).firstOrNull?.schedule;
    // The chapter the next date brings, by the author's numbering: after the last one a part named.
    final lastNamed = [
      for (final part in listed?.package?.parts ?? const <CataloguePart>[])
        if (part.production == production.id) ...part.chapters.map((chapter) => chapter.number),
    ].fold<int?>(null, (most, number) => most == null || number > most ? number : most);
    final next = upcoming(schedule, now);
    final fresh = newChapters(world, production.id, narration);
    // The day each chapter that came in a part was released: its part's label.
    final released = <int, String>{};
    if (narration != null) {
      final parts = world.parts.where((part) => part.production == production.id).toList();
      var index = narration.chapters.length - parts.fold<int>(0, (sum, part) => sum + part.chapters.length);
      for (final part in parts) {
        for (final _ in part.chapters) {
          if (parseDay(part.edition.length >= 10 ? part.edition.substring(0, 10) : part.edition) case final day?) released[index] = shortDate(day);
          index++;
        }
      }
    }
    // The world's music heard here, in album order (R-77), and the chapters that hold a song.
    final heard = tracksHeardIn(ref.watch(worldMusicProvider(world.id)).value ?? const [], production.id);
    final songChapters = {for (final song in heard) song.heard.chapter};
    final engine = ref.watch(audioEngineProvider);
    final guide = ref.watch(worldGuideProvider(world.id)).value?.guide;
    // Its chapters are its episodes until the Studio cuts them (P24 rule 1): upright pictures, once its
    // listening document has been read. A file's chapters, and one that cannot be read, keep their numbers.
    final plan = narration == null ? null : ref.watch(listeningPlanProvider(narration.id)).value;
    final currentAt = narration == null || !narration.inProgress ? null : ProductionScreen._chapterAt(narration);
    Widget row(int i) {
      final chapter = narration!.chapters[i];
      final length = ProductionScreen._chapterLength(narration, i);
      final into = i == currentAt ? narration.position : null;
      return _ChapterRow(
        number: chapterNumber(narration.chapters, i),
        title: chapter.title,
        length: length,
        day: released[i],
        song: songChapters.contains(chapter.id),
        fresh: fresh.contains(i),
        heard: narration.finished || (narration.inProgress && (ProductionScreen._chapterAt(narration) ?? 0) > i),
        current: i == currentAt,
        episode: plan != null,
        picture: plan == null || i >= plan.chapters.length ? null : episodePicture(plan, i),
        into: into == null ? null : into - chapter.start,
        // A chapter is an explicit seek, not a saved-place update that an already
        // loaded player can ignore. The engine keeps the selected chapter after seeking. The one
        // you are in resumes where you left it (P24 rule 2).
        onOpen: () => context.push(i == currentAt && plan != null ? Routes.open(narration.id) : Routes.open(narration.id, startAt: chapter.start)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (narration != null && (narration.chapters.length > 1 || next != null)) ...[
          if (episodeRanges(narration.chapters.length).isEmpty) ...[
            SectionHead(plan == null ? 'Chapters' : 'Episodes'),
            _Rows(first: 0, last: narration.chapters.length - 1, across: plan != null, row: row),
          ] else
            _Ranged(count: narration.chapters.length, startsAt: currentAt ?? 0, row: row),
          if (next != null)
            _ChapterRow.soon(
              number: numberedChapters(narration.chapters) + 1,
              chapter: (lastNamed ?? numberedChapters(narration.chapters)) + 1,
              day: shortDate(next),
              episode: plan != null,
            ),
        ],
        if (heard.isNotEmpty) ...[
          CountHead(title: 'Music', count: heard.length),
          for (final song in heard)
            SongRow(
              title: song.album.tracks[song.track].title,
              line: [
                ?heardPlace(song.heard, world: world, items: items, guide: guide)?.called,
                if (song.album.document.kind == MusicKind.single) 'Single' else song.album.title,
              ].join(' · '),
              cover: song.album.cover == null ? null : FileImage(File(song.album.cover!)),
              onPlay: engine == null ? null : () => playSong(context, ref, world.id, () => engine.openMusic(song.album, index: song.track)),
              onOpen: () => context.push(Routes.production(worldLocation, song.album.production.id)),
            ),
        ],
      ],
    );
  }
}

/// Episodes in ranges of 50 (P24 rule 2), opening on the range you are in.
class _Ranged extends StatefulWidget {
  const _Ranged({required this.count, required this.startsAt, required this.row});

  final int count;
  final int startsAt;
  final Widget Function(int index) row;

  @override
  State<_Ranged> createState() => _RangedState();
}

class _RangedState extends State<_Ranged> {
  late int _range = rangeOf(widget.startsAt);

  @override
  Widget build(BuildContext context) {
    final (first, last) = episodeRanges(widget.count)[_range];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: RangeChips(count: widget.count, selected: _range, onSelect: (value) => setState(() => _range = value)),
        ),
        _Rows(first: first, last: last, across: true, row: widget.row),
      ],
    );
  }
}

/// Rows down the page, or two across on a tablet sideways (P26j).
class _Rows extends StatelessWidget {
  const _Rows({required this.first, required this.last, required this.across, required this.row});

  final int first;
  final int last;
  final bool across;
  final Widget Function(int index) row;

  @override
  Widget build(BuildContext context) {
    if (!across || MediaQuery.sizeOf(context).width < WindowBands.wide) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (var i = first; i <= last; i++) row(i)]);
    }
    return LayoutBuilder(
      builder: (context, box) => Wrap(
        children: [for (var i = first; i <= last; i++) SizedBox(width: box.maxWidth / 2, child: row(i))],
      ),
    );
  }
}

/// A chapter's row (P5b's grammar on the shelves, P15e): its number, its title, and under it `New`
/// and its length and day as data; ticked once heard. The author's next date is the last row,
/// dashed and quiet, `Chapter 4 · 30 Oct`, which opens nothing (R-53).
class _ChapterRow extends StatelessWidget {
  const _ChapterRow({
    required this.number,
    required this.title,
    required this.length,
    required this.current,
    required this.onOpen,
    this.day,
    this.episode = false,
    this.picture,
    this.into,
    this.fresh = false,
    this.heard = false,
    this.song = false,
  }) : soon = false;

  const _ChapterRow.soon({required this.number, required int chapter, required this.day, this.episode = false})
    : title = '${episode ? 'Episode' : 'Chapter'} $chapter',
      length = null,
      current = false,
      onOpen = null,
      fresh = false,
      heard = false,
      song = false,
      picture = null,
      into = null,
      soon = true;

  /// Its chapters are episodes: an upright picture, `3 · Good evening`, and `Resume` on the one you are in (P24a).
  final bool episode;
  final ImageProvider? picture;

  /// How far into the one you are in.
  final Duration? into;

  /// What the chapter is called by: none for a prologue (SPEC-047 R-2).
  final int? number;
  final String title;
  final Duration? length;
  final String? day;
  final bool current;
  final bool fresh;
  final bool heard;
  final bool soon;

  /// The chapter holds a song of the world's music: a note after its data (P17g).
  final bool song;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = context.surface.mutedForeground;
    final data = [if (length != null) formatClock(length!), ?day].join(' · ');
    final left = episode && current && length != null && into != null ? length! - into! : null;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: ArkeSizes.press + 14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            if (episode && !soon) ...[
              EpisodeThumb(picture: picture),
              const SizedBox(width: 12),
            ] else
              SizedBox(
                width: 28,
                child: Text(number == null ? '' : '$number', style: text.bodyMedium?.copyWith(color: muted)),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    episode && !soon && number != null ? '$number · $title' : title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      fontSize: ArkeType.sizeBase,
                      fontWeight: current ? FontWeight.w600 : FontWeight.w500,
                      color: soon ? muted : null,
                    ),
                  ),
                  if (fresh || data.isNotEmpty || song) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (fresh) ...[const NewTag(), const SizedBox(width: 8)],
                        if (data.isNotEmpty) Text(data, style: text.labelSmall?.copyWith(color: muted)),
                        if (left != null) ...[const SizedBox(width: 8), Text('${formatClock(left)} left', style: text.labelSmall?.copyWith(color: muted))],
                        if (song) ...[const SizedBox(width: 5), Icon(Icons.music_note_rounded, size: 13, color: muted)],
                      ],
                    ),
                  ],
                  if (episode && current && length != null) ...[
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(ArkeRadius.pill),
                      child: LinearProgressIndicator(
                        value: length!.inMilliseconds == 0 ? 0 : ((into ?? Duration.zero).inMilliseconds / length!.inMilliseconds).clamp(0.0, 1.0),
                        minHeight: 3,
                        color: context.surface.foreground,
                        backgroundColor: context.surface.foreground.withValues(alpha: 0.16),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (episode && current)
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: IgnorePointer(
                  child: OutlinedButton(
                    onPressed: onOpen,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 13)),
                    child: const Text('Resume'),
                  ),
                ),
              )
            else if (soon)
              Icon(Icons.calendar_today_outlined, size: 20, color: muted)
            else if (heard)
              Icon(Icons.check_circle_outline_rounded, size: 22, color: muted)
            else if (current)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: context.surface.foreground.withValues(alpha: 0.16), width: 2),
                ),
              ),
          ],
        ),
      ),
    );
    final framed = soon
        ? DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.surface.foreground.withValues(alpha: 0.08))),
            ),
            child: CustomPaint(painter: _Dashed(context.surface.foreground.withValues(alpha: 0.16)), child: row),
          )
        : row;
    return Semantics(
      button: onOpen != null,
      label: [title, if (fresh) 'New', ?(data.isEmpty ? null : data), if (song) 'Music', if (heard) 'Heard'].join(', '),
      child: ExcludeSemantics(
        child: onOpen == null ? framed : InkWell(onTap: onOpen, child: framed),
      ),
    );
  }
}

/// The dashed line above the author's next date (P15e).
class _Dashed extends CustomPainter {
  const _Dashed(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 16.0; x < size.width - 16; x += 8) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + 4, 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(_Dashed old) => old.color != color;
}
