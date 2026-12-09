import 'package:arke_library/arke_library.dart';
import 'package:arke_world/arke_world.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../app/services.dart';
import '../../../app/theme/tokens.dart';
import '../../../app/widgets/shelf.dart';
import '../../worlds/application/discover.dart';
import '../../worlds/application/guides.dart';
import '../../worlds/application/worlds.dart';
import '../../worlds/presentation/guide_widgets.dart';
import '../../worlds/presentation/production_screen.dart' show shortDate;
import '../../worlds/presentation/row_widgets.dart';
import '../../worlds/presentation/world_screen.dart';
import '../../worlds/presentation/world_shelf.dart';
import '../../worlds/presentation/world_widgets.dart';
import '../application/films.dart';
import 'film_widgets.dart';

const _fg = ArkeColors.mediaOverlayForeground;
const _bg = ArkeColors.mediaOverlayBackground;

/// A film's or a series' page (P30b – P30d, P30k): its Tall cover edge to edge, lettered with its
/// name, melting into the page; under it what it is, its age and one press — Get, Play, Continue —
/// with its trailer until the first of it is here and the world's Notify. Then its episodes, each a
/// row, and who is in it. A film alone has its chapters where the episodes would be.
///
/// On a tablet held sideways the cover keeps to the left, as a world does.
class FilmTitleScreen extends ConsumerWidget {
  const FilmTitleScreen({required this.film, required this.worldLocation, super.key});

  final FilmTitle film;

  /// The world page's path, which this page and the people's are under.
  final String worldLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A refused download says so wherever it was pressed, once (P9e).
    for (final episode in film.episodes) {
      ref.listen(productionInstallProvider((film.worldId, episode.productionId)), (previous, next) {
        final listed = film.listedWorld;
        if (next is InstallFailed && previous is! InstallFailed && listed != null && episode.listed != null) {
          showInstallRefusal(context, ref, listed, next.refusal, updating: episode.here, production: episode.listed);
        }
      });
    }
    void more() => showFilmMenu(context, ref, film);
    final contents = [
      if (film.series || film.episodes.any((episode) => !episode.here)) _Episodes(film: film) else _Chapters(film: film),
      FilmPeople(film: film, worldLocation: worldLocation),
    ];

    if (MediaQuery.sizeOf(context).width >= WindowBands.wide) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: WorldPane.width,
              child: ColoredBox(
                color: _bg,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SingleChildScrollView(
                      padding: EdgeInsets.only(bottom: footRoom(context)),
                      child: _Hero(film: film, pane: true),
                    ),
                    Align(
                      alignment: Alignment.topCenter,
                      child: _Over(onMore: more),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SafeArea(
                left: false,
                bottom: false,
                child: ListView(padding: EdgeInsets.fromLTRB(12, 0, 12, footRoom(context) + 24), children: contents),
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: ScrolledHead(
        title: film.title,
        onMore: more,
        // The name is in the cover's lettering, near its foot.
        after: 480,
        resting: _Over(onMore: more),
        child: ListView(
          padding: EdgeInsets.only(bottom: footRoom(context) + 24),
          children: [
            _Hero(film: film),
            ...contents,
          ],
        ),
      ),
    );
  }
}

/// Back and ⋯, over the cover.
class _Over extends StatelessWidget {
  const _Over({required this.onMore});
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 8, 12, 0),
    child: Row(
      children: [
        if (context.canPop()) GlassPress(icon: Icons.chevron_left_rounded, label: 'Back', onPressed: () => context.pop()),
        const Spacer(),
        GlassPress(icon: Icons.more_horiz, label: 'More', onPressed: onMore),
      ],
    ),
  );
}

/// The cover and what is under it. With no Tall cover, the Wide one and the name (P30 rule 2).
class _Hero extends ConsumerWidget {
  const _Hero({required this.film, this.pane = false});
  final FilmTitle film;

  /// At the left of a tablet held sideways.
  final bool pane;

  /// How far the words come up over the cover's faded foot.
  static const _over = 24.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final store = ref.watch(libraryStoreProvider).value;
    final held = film.episodes.map((episode) => episode.held).nonNulls.firstOrNull;
    final tall = ref.tallOf(film.listed) ?? libraryPicture(store, held?.film?.tall);
    final wide = film.listedWorld == null ? libraryPicture(store, held?.picture) : ref.pictureOf(film.listedWorld!, film.listed);
    final cover = tall ?? wide;
    final age = film.listedWorld?.age;

    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tall == null) ...[
          Semantics(
            header: true,
            child: Text(film.title, style: text.headlineLarge?.copyWith(color: _fg)),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                film.kindLine,
                style: text.bodyMedium?.copyWith(color: _fg.withValues(alpha: 0.84), fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ),
            if (age != null) AgeTag(age, color: _fg),
          ],
        ),
        FilmPress(film: film),
      ],
    );

    return ColoredBox(
      color: _bg,
      child: LayoutBuilder(
        builder: (context, box) {
          // No wider than a world's pane, so on a tablet held upright or a Fold open the cover does not
          // stand taller than the screen before its one press.
          final width = box.maxWidth.clamp(0.0, WorldPane.width);
          final height = tall == null
              ? width * 9 / 16 + 60
              : pane
              ? (MediaQuery.sizeOf(context).height - 168).clamp(320.0, width * 1.5)
              : width * 556 / 390;
          return Stack(
            children: [
              if (cover != null && box.maxWidth > width) Positioned.fill(child: BlurOf(picture: cover)),
              Center(
                child: SizedBox(
                  width: width,
                  child: Stack(
                    children: [
                      if (cover != null)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: height,
                          child: _Melted(
                            foot: tall == null ? const [0.5, 1] : const [0.88, 0.99],
                            // Over its own blur, its sides melt too.
                            sides: box.maxWidth > width,
                            child: Image(
                              image: cover,
                              fit: BoxFit.cover,
                              // Its lettering is at its foot, so what is cropped comes off the top.
                              alignment: tall == null ? Alignment.center : Alignment.bottomCenter,
                              semanticLabel: film.title,
                              errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      Padding(padding: EdgeInsets.fromLTRB(pane ? 24 : 16, height - _over, pane ? 24 : 16, 14), child: words),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A cover melting into the page at its foot and, over its own blur, at its sides.
class _Melted extends StatelessWidget {
  const _Melted({required this.foot, required this.sides, required this.child});

  /// Where the foot begins to go, and where it has gone.
  final List<double> foot;
  final bool sides;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final melted = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: foot,
        colors: const [Colors.black, Colors.transparent],
      ).createShader(bounds),
      child: SizedBox.expand(child: child),
    );
    if (!sides) return melted;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) =>
          const LinearGradient(stops: [0, 0.14, 0.86, 1], colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent]).createShader(bounds),
      child: melted,
    );
  }
}

/// The page's one press (P30 rule 3): Get and its size, which fetches that episode alone; the download
/// in its place, with Cancel; Play; Continue, with the time left or, in a series, the episode. Beside
/// it the trailer, until any of it is here, and Notify.
class FilmPress extends ConsumerWidget {
  const FilmPress({required this.film, super.key});
  final FilmTitle film;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coming = film.episodes
        .map((episode) => (episode, ref.watch(productionInstallProvider((film.worldId, episode.productionId)))))
        .where((pair) => pair.$2 is Installing)
        .firstOrNull;
    if (coming case (final episode, final Installing state)) {
      return InstallProgress(
        state: state,
        top: 16,
        onCancel: () => ref.read(productionInstallProvider((film.worldId, episode.productionId)).notifier).cancel(),
      );
    }
    final episode = film.inHand;
    final online = ref.watch(onlineProvider).value ?? true;
    final several = film.episodes.length > 1;
    final Widget? press;
    if (episode == null) {
      press = null;
    } else if (episode.here) {
      press = ShelfPress(
        primary: true,
        icon: Icons.play_arrow_rounded,
        label: episode.begun ? 'Continue' : 'Play',
        detail: several ? episode.name : (episode.begun ? episode.line : null),
        fg: _fg,
        bg: _bg,
        onPressed: () => context.push(Routes.open(episode.item!.id)),
      );
    } else if (episode.pin case final pin?) {
      press = ShelfPress(
        primary: true,
        icon: online ? Icons.download_rounded : null,
        label: 'Get',
        detail: online ? [if (several) episode.name, formatBytes(pin.byteLength)].join(' · ') : 'No connection',
        fg: _fg,
        bg: _bg,
        onPressed: online ? () => getEpisode(context, ref, film, episode) : null,
      );
    } else {
      press = null;
    }
    final newer = episode != null && episode.newer ? episode.pin : null;
    final trailer = film.trailer == null || film.episodes.any((episode) => episode.here)
        ? null
        : ShelfPress(icon: Icons.movie_outlined, label: 'Trailer', fg: _fg, bg: _bg, onPressed: () => context.push(Routes.trailer(film.worldId, film.id)));
    final bell = NotifyBell(worldId: film.worldId);
    // In large type three will not sit side by side: the press has a row to itself.
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        if (large && press != null) ...[press, const SizedBox(height: 8)],
        Row(
          children: [
            if (!large && press != null) Expanded(child: press) else if (!large || trailer == null) const Spacer(),
            if (trailer != null) ...[
              if (large) Expanded(child: trailer) else ...[const SizedBox(width: 8), trailer],
            ],
            const SizedBox(width: 8),
            bell,
          ],
        ),
        if (newer != null)
          HeroSecondPress(
            icon: Icons.download_rounded,
            label: 'Update',
            detail: formatBytes(newer.byteLength),
            onPressed: () => getEpisode(context, ref, film, episode!, press: 'Update'),
          ),
      ],
    );
  }
}

/// Get (P30 rule 4): the age question where the world needs it, then that episode alone.
Future<void> getEpisode(BuildContext context, WidgetRef ref, FilmTitle film, FilmEpisode episode, {String press = 'Get'}) async {
  final (listed, entry, pin) = (film.listedWorld, episode.listed, episode.pin);
  if (listed == null || entry == null || pin == null) return;
  if (!await mayOpen(context, ref, listed, press: press, bytes: pin.byteLength) || !context.mounted) return;
  await ref.read(productionInstallProvider((film.worldId, episode.productionId)).notifier).start(listed, entry);
}

class _Episodes extends ConsumerWidget {
  const _Episodes({required this.film});
  final FilmTitle film;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    // A date gone by is dropped, so nothing shown is stale (SPEC-058 R-53).
    final next = film.next == null || film.next!.date.isBefore(DateTime.utc(now.year, now.month, now.day)) ? null : film.next;
    if (film.episodes.isEmpty && next == null) return const SizedBox.shrink();
    final store = ref.watch(libraryStoreProvider).value;
    final newest = film.episodes.lastOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (film.series) const SectionHead('Episodes') else const SizedBox(height: 16),
        for (final episode in film.episodes)
          FilmEpisodeRow(
            episode: episode,
            picture:
                libraryPicture(store, episode.held?.picture) ??
                (film.listedWorld == null ? null : ref.pictureOf(film.listedWorld!, episode.listed ?? film.listed)),
            // The one just out, to someone who has another.
            fresh:
                identical(episode, newest) &&
                !episode.watched &&
                !episode.here &&
                film.episodes.any((other) => !identical(other, episode) && (other.watched || other.here)),
            state: ref.watch(productionInstallProvider((film.worldId, episode.productionId))),
            onOpen: episode.here
                ? () => context.push(Routes.open(episode.item!.id))
                : episode.pin == null
                ? null
                : () => getEpisode(context, ref, film, episode),
            onCancel: () => ref.read(productionInstallProvider((film.worldId, episode.productionId)).notifier).cancel(),
          ),
        if (next != null) FilmEpisodeRow.soon(name: 'Episode ${next.number}', line: shortDay(next.date)),
      ],
    );
  }
}

/// `Sat 23 Jan`.
String shortDay(DateTime day) => '${const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day.weekday - 1]} ${shortDate(day)}';

/// A film alone, once it is here: its chapters in the episodes' place (P30 rule 15).
class _Chapters extends ConsumerWidget {
  const _Chapters({required this.film});
  final FilmTitle film;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episode = film.episodes.firstOrNull;
    if (episode == null) return const SizedBox.shrink();
    final loaded = ref.watch(loadedFilmProvider((film.worldId, episode.productionId))).value;
    if (loaded == null || loaded.document.chapters.length < 2) return const SizedBox.shrink();
    final at = episode.begun ? episode.item!.position : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHead('Chapters'),
        for (final (i, chapter) in loaded.document.chapters.indexed)
          FilmChapterRow(
            film: loaded,
            index: i,
            on: at != null && chapterAt(loaded.document, at) == i,
            ink: context.surface.foreground,
            onOpen: () => context.push(Routes.open(episode.item!.id, startAt: chapter.start)),
          ),
      ],
    );
  }
}

/// Who is in it (P30 rule 7), each opening their page; one still waiting for a chapter is not shown.
/// Before any of it is here, those the world's guide shows from the start.
class FilmPeople extends ConsumerWidget {
  const FilmPeople({required this.film, required this.worldLocation, this.ink, super.key});

  final FilmTitle film;
  final String worldLocation;

  /// On the player's end, the overlay's ink.
  final Color? ink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guide = ref.watch(worldGuideProvider(film.worldId)).value;
    if (guide == null) return const SizedBox.shrink();
    final reach = ref.watch(guideReachProvider(film.worldId)).value ?? GuideReach.none;
    final ids = <String>{
      for (final episode in film.episodes)
        if (episode.here) ...?ref.watch(loadedFilmProvider((film.worldId, episode.productionId))).value?.document.people,
    };
    final people = ids.isEmpty
        ? guide.guide.characters.where((character) => character.after == null).toList()
        : [for (final id in ids) ?guide.guide.characters.where((character) => character.id == id && reach.shows(character.after)).firstOrNull];
    if (people.isEmpty) return const SizedBox.shrink();
    final wide = MediaQuery.sizeOf(context).width >= WindowBands.wide;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilmHead('People', ink: ink),
        TileRow(
          children: [
            for (final character in people)
              PosterTile(
                title: character.name,
                kind: character.role ?? 'Character',
                tall: guidePicture(guide, character),
                initials: initials(character.name),
                pictureAlignment: const Alignment(0, -0.6),
                width: wide ? 148 : RowSizes.small(context),
                onMedia: ink != null,
                // From the player it leaves for the world's own page, as an episode's Here does.
                onOpen: () {
                  final page = Routes.guideEntry(worldLocation, character.id);
                  ink == null ? context.push(page) : context.go(page);
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// ⋯ on a film's page: the space it takes, and removing what has been watched. Its world stays.
Future<void> showFilmMenu(BuildContext context, WidgetRef ref, FilmTitle film) async {
  final held = film.episodes.where((episode) => episode.held?.package != null).toList();
  // What is here; before any of it is, what its press would bring.
  final size = held.isEmpty ? film.inHand?.pin?.byteLength ?? 0 : held.fold<int>(0, (sum, episode) => sum + episode.held!.package!.byteLength);
  final choice = await showArkeSheet<FilmEpisode>(
    context,
    title: film.title,
    scrollable: true,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final free = ref.watch(volumeProvider).value?.free;
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GroupRows(rows: [(label: 'Space', value: free == null ? formatBytes(size) : '${formatBytes(size)} of ${formatBytes(free)} free')]),
              const SizedBox(height: 8),
              for (final episode in held)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: Text(film.series ? 'Remove ${episode.name}' : 'Remove'),
                  trailing: Text(formatBytes(episode.held!.package!.byteLength)),
                  onTap: () => Navigator.of(context).pop(episode),
                ),
            ],
          ),
        );
      },
    ),
  );
  if (choice == null || !context.mounted) return;
  final confirmed = await showArkeSheet<bool>(
    context,
    title: null,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Remove ${film.series ? choice.name : film.title}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            formatBytes(choice.held!.package!.byteLength),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.surface.mutedForeground),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(ArkeSizes.widePress), backgroundColor: context.surface.destructive),
            child: const Text('Remove'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(ArkeSizes.widePress), foregroundColor: context.surface.foreground),
            child: const Text('Cancel'),
          ),
        ],
      ),
    ),
  );
  if (confirmed != true) return;
  final store = await ref.read(libraryStoreProvider.future);
  await store.removeProduction(film.worldId, choice.productionId);
}
