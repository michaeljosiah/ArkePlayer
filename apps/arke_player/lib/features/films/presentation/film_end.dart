import 'package:arke_library/arke_library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../app/services.dart';
import '../../../app/theme/tokens.dart';
import '../../players/presentation/episode_rows.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/domain/device_settings.dart';
import '../../worlds/application/discover.dart';
import '../../worlds/application/worlds.dart';
import '../../worlds/presentation/world_shelf.dart';
import '../../worlds/presentation/world_widgets.dart';
import '../application/films.dart';
import 'film_title_screen.dart';

const _fg = ArkeColors.mediaOverlayForeground;
const _bg = ArkeColors.mediaOverlayBackground;

/// Where an episode ends (P30 rules 12 and 13): the next one, which plays by itself; or, with none
/// out yet, Caught up.
class FilmEnd extends ConsumerWidget {
  const FilmEnd({required this.film, required this.productionId, required this.onClose, required this.onPlay, required this.onCaughtUp, super.key});

  final FilmTitle film;

  /// The episode just watched.
  final String productionId;
  final VoidCallback onClose;

  /// Opens the next episode.
  final ValueChanged<FilmEpisode> onPlay;

  /// Nothing follows: the phone goes back upright.
  final VoidCallback onCaughtUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = film.after(productionId);
    if (next != null && (next.here || next.pin != null)) {
      return _Next(film: film, episode: next, onClose: onClose, onPlay: () => onPlay(next));
    }
    return _CaughtUp(film: film, productionId: productionId, onClose: onClose, onShown: onCaughtUp);
  }
}

/// The next episode's still over the whole screen, and its press filling as it waits (P30i, call 61):
/// after ten seconds it plays. One not on the phone offers Get in its place, and nothing counts.
class _Next extends ConsumerStatefulWidget {
  const _Next({required this.film, required this.episode, required this.onClose, required this.onPlay});

  final FilmTitle film;
  final FilmEpisode episode;
  final VoidCallback onClose;
  final VoidCallback onPlay;

  @override
  ConsumerState<_Next> createState() => _NextState();
}

class _NextState extends ConsumerState<_Next> with SingleTickerProviderStateMixin {
  static const _wait = Duration(seconds: 10);
  late final AnimationController _count;
  bool _played = false;

  @override
  void initState() {
    super.initState();
    // Made here, whether or not it counts: made late, it would be made as this goes.
    // Ten seconds to say no, not an animation: it is no shorter with the phone's animations off.
    _count = AnimationController(vsync: this, duration: _wait, animationBehavior: AnimationBehavior.preserve)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _play();
      });
    if (widget.episode.here) _count.forward();
  }

  @override
  void didUpdateWidget(_Next old) {
    super.didUpdateWidget(old);
    // It has just arrived: it counts from now.
    if (widget.episode.here && !old.episode.here) _count.forward();
  }

  void _play() {
    if (_played || !mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _played = true;
    widget.onPlay();
  }

  /// Not now: nothing plays while this goes.
  void _close() {
    _count.stop();
    _played = true;
    widget.onClose();
  }

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final film = widget.film;
    final episode = widget.episode;
    final store = ref.watch(libraryStoreProvider).value;
    final still =
        libraryPicture(store, episode.held?.picture) ?? (film.listedWorld == null ? null : ref.pictureOf(film.listedWorld!, episode.listed ?? film.listed));
    final key = (film.worldId, episode.productionId);
    final state = ref.watch(productionInstallProvider(key));
    ref.listen(productionInstallProvider(key), (previous, next) {
      if (next is InstallFailed && previous is! InstallFailed && film.listedWorld != null && episode.listed != null) {
        showInstallRefusal(context, ref, film.listedWorld!, next.refusal, production: episode.listed);
      }
    });
    final notNow = FilledButton(
      onPressed: _close,
      style: FilledButton.styleFrom(
        minimumSize: const Size(132, ArkeSizes.widePress),
        backgroundColor: _fg.withValues(alpha: 0.16),
        foregroundColor: _fg,
        textStyle: const TextStyle(fontFamily: ArkeType.family, fontSize: ArkeType.sizeBase, fontWeight: FontWeight.w500),
      ),
      child: const Text('Not now'),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (still != null) Image(image: still, fit: BoxFit.cover, errorBuilder: (context, error, stack) => const SizedBox.shrink()),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xEB0A0A0A), Color(0x000A0A0A)], stops: [0.08, 0.78]),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.center, colors: [Color(0x990A0A0A), Color(0x000A0A0A)]),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: IconButton(onPressed: _close, tooltip: 'Close', color: _fg, icon: const Icon(Icons.keyboard_arrow_down, size: 28)),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(film.title, style: text.bodyMedium?.copyWith(color: _fg.withValues(alpha: 0.78))),
                    const SizedBox(height: 2),
                    Semantics(
                      header: true,
                      child: Text(episode.name, style: text.headlineLarge?.copyWith(color: _fg)),
                    ),
                    if (episode.line case final line?) ...[
                      const SizedBox(height: 6),
                      Text(
                        line,
                        style: text.bodyMedium?.copyWith(color: _fg.withValues(alpha: 0.78), fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (state case final Installing installing)
                      InstallProgress(state: installing, top: 0, onCancel: () => ref.read(productionInstallProvider(key).notifier).cancel())
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (episode.here)
                            _FillingPress(count: _count, onPressed: _play)
                          else
                            ShelfPress(
                              primary: true,
                              icon: Icons.download_rounded,
                              label: 'Get',
                              detail: formatBytes(episode.pin!.byteLength),
                              fg: _fg,
                              bg: _bg,
                              onPressed: () => getEpisode(context, ref, film, episode),
                            ),
                          notNow,
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Play, filling from the left as it waits.
class _FillingPress extends StatelessWidget {
  const _FillingPress({required this.count, required this.onPressed});
  final Animation<double> count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Play',
    onTap: onPressed,
    child: ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ArkeRadius.pill),
        child: Material(
          color: _fg.withValues(alpha: 0.72),
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: 132,
              height: ArkeSizes.widePress,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedBuilder(
                    animation: count,
                    builder: (context, _) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: count.value,
                      child: const ColoredBox(color: _fg),
                    ),
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.play_arrow_rounded, size: 18, color: _bg),
                      SizedBox(width: 8),
                      Text(
                        'Play',
                        style: TextStyle(fontFamily: ArkeType.family, fontSize: ArkeType.sizeBase, fontWeight: FontWeight.w500, color: _bg),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// With none out yet (P30j): the date of the next once it has one, Notify, then Keep going — the
/// world's own book from the chapter after the one the series has reached — and the people in it.
class _CaughtUp extends ConsumerStatefulWidget {
  const _CaughtUp({required this.film, required this.productionId, required this.onClose, required this.onShown});

  final FilmTitle film;
  final String productionId;
  final VoidCallback onClose;
  final VoidCallback onShown;

  @override
  ConsumerState<_CaughtUp> createState() => _CaughtUpState();
}

class _CaughtUpState extends ConsumerState<_CaughtUp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown();
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final film = widget.film;
    final store = ref.watch(libraryStoreProvider).value;
    final held = film.episodes.where((episode) => episode.productionId == widget.productionId).firstOrNull?.held;
    final cover =
        ref.tallOf(film.listed) ??
        libraryPicture(store, held?.film?.tall) ??
        libraryPicture(store, held?.picture) ??
        (film.listedWorld == null ? null : ref.keyArtOf(film.listedWorld!));
    final now = ref.watch(clockProvider)();
    final next = film.next == null || film.next!.date.isBefore(DateTime.utc(now.year, now.month, now.day)) ? null : film.next;
    final notify = (ref.watch(settingsProvider).value ?? const DeviceSettings()).notify.contains(film.worldId);
    final going = keepGoing(
      reaches: held?.film?.reaches,
      listed: film.listedWorld,
      world: film.world,
      items: {for (final item in ref.watch(libraryItemsProvider).value ?? const <LibraryItem>[]) item.id: item},
    );
    final book = going == null ? null : film.listedWorld?.productions.where((production) => production.id == going.production).firstOrNull;
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (cover != null) BlurOf(picture: cover),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.only(top: top + 56, bottom: MediaQuery.paddingOf(context).bottom + 24),
              children: [
                if (cover != null)
                  Center(
                    child: Container(
                      width: 132,
                      height: 198,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(ArkeRadius.lg),
                        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 32, offset: Offset(0, 16))],
                      ),
                      child: Image(image: cover, fit: BoxFit.cover, errorBuilder: (context, error, stack) => const SizedBox.shrink()),
                    ),
                  ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    film.series ? 'Caught up' : film.title,
                    textAlign: TextAlign.center,
                    style: text.headlineLarge?.copyWith(color: _fg),
                  ),
                ),
                if (next != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Episode ${next.number} · ${shortDay(next.date)}',
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(color: _fg.withValues(alpha: 0.8), fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
                if (film.series) ...[
                  const SizedBox(height: 18),
                  Center(
                    child: FilledButton.icon(
                      onPressed: () => setNotify(ref, film.worldId, !notify),
                      icon: Icon(notify ? Icons.notifications_rounded : Icons.notifications_none_rounded, size: 18),
                      label: Text(notify ? 'Notify on' : 'Notify'),
                      style: FilledButton.styleFrom(minimumSize: const Size(180, ArkeSizes.press), backgroundColor: _fg, foregroundColor: _bg),
                    ),
                  ),
                ],
                if (going != null) ...[
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text('Keep going', style: text.titleMedium?.copyWith(color: _fg)),
                  ),
                  Semantics(
                    button: true,
                    label: '${going.title}, ${going.line}',
                    child: ExcludeSemantics(
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          onTap: () => going.item == null
                              ? context.go(Routes.worldsWorld(film.worldId))
                              : context.pushReplacement(Routes.open(going.item!.id, startAt: going.startAt)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                            child: Row(
                              children: [
                                EpisodeThumb(picture: ref.tallOf(book) ?? (film.listedWorld == null ? null : ref.pictureOf(film.listedWorld!, book))),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        going.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.bodyMedium?.copyWith(fontSize: ArkeType.sizeBase, color: _fg),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        going.line,
                                        style: text.labelSmall?.copyWith(
                                          color: _fg.withValues(alpha: 0.66),
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(going.item == null ? Icons.chevron_right_rounded : Icons.play_arrow_rounded, size: 22, color: _fg.withValues(alpha: 0.66)),
                                const SizedBox(width: 4),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                FilmPeople(film: film, worldLocation: Routes.worldsWorld(film.worldId), ink: _fg),
              ],
            ),
          ),
        ),
        Positioned(
          left: 4,
          top: top + 4,
          child: IconButton(
            onPressed: widget.onClose,
            tooltip: 'Close',
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _fg, size: 28),
          ),
        ),
      ],
    );
  }
}
