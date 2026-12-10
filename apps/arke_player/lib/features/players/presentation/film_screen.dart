import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:arke_library/arke_library.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../app/router/routes.dart';
import '../../../app/theme/tokens.dart';
import '../../films/application/films.dart';
import '../../films/presentation/chapter_strip.dart';
import '../../films/presentation/film_end.dart';
import '../../films/presentation/film_widgets.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/domain/device_settings.dart';
import '../../stories/application/stories.dart';
import '../application/players.dart';
import 'chrome.dart';

const _fg = ArkeColors.mediaOverlayForeground;
const _bg = ArkeColors.mediaOverlayBackground;

/// A film in the film player (P3a held upright, P3b turned, P3e captions; P30e – P30j). The picture is
/// the page: letterboxed, never cropped, on black, so a film's own bars disappear into the screen.
/// The chrome is type and icons over two scrims; it rests after 2.5 s while playing and never while
/// paused (Studio 156). The scrubber runs across the whole film, since a film has a length (P3 rule
/// 2), broken where its chapters begin.
///
/// A film that came with a world (P30) also names the chapter playing, lists them, offers a way past
/// its titles, and at its end goes to the next episode or is caught up.
class FilmScreen extends ConsumerStatefulWidget {
  const FilmScreen({required this.item, required this.store, this.startAt, this.trailerOf, super.key});

  final LibraryItem item;
  final LibraryStore store;

  /// Where a chapter's row opens it, in place of where it was left.
  final Duration? startAt;

  /// Set when this is a trailer, of this title: it keeps no place, and closes at its end.
  final String? trailerOf;

  @override
  ConsumerState<FilmScreen> createState() => _FilmScreenState();
}

class _FilmScreenState extends ConsumerState<FilmScreen> {
  /// The last of a film is its credits: left there, it was watched.
  static const _credits = Duration(seconds: 20);

  late final StoryReel _reel = ref.read(storyReelProvider)();

  /// Held from the start: leaving keeps the place and what was watched, when `ref` can no longer be
  /// asked. Asked then, it threw, and the film's place and its player went unkept and unclosed.
  late final _keeper = ref.read(placeKeeperProvider);
  late final _watchedIt = ref.read(filmWatchedProvider);
  late final _onScreen = ref.read(filmsOnScreenProvider);
  late final Future<void> _opening;

  List<Caption> _captions = const [];
  bool _ready = false;
  bool _failed = false;
  bool _chrome = true;
  bool _fullScreen = false;
  bool _chapters = false;
  bool _ended = false;
  bool _handingOn = false;
  Timer? _rest;
  DateTime _lastKept = DateTime.fromMillisecondsSinceEpoch(0);

  /// The film this plays, once known, for what its end must keep when this is no longer built.
  ({FilmTitle title, FilmEpisode episode})? _film;

  bool get _trailer => widget.trailerOf != null;
  Duration get _position => _reel.position;
  Duration get _length => _reel.length > Duration.zero ? _reel.length : (widget.item.duration ?? Duration.zero);

  @override
  void initState() {
    super.initState();
    _keeper;
    _watchedIt;
    _onScreen.show(this, widget.item);
    _reel.changes.addListener(_onTick);
    if (ref.read(filmHandOnProvider).take()) {
      _fullScreen = true;
      unawaited(_fillScreen());
    }
    unawaited(_opening = _open());
  }

  Future<void> _open() async {
    try {
      if (widget.item.captions case final captions?) _captions = await _loadCaptions(widget.store.resolve(captions));
      if (!mounted) return;
      await _reel.open(widget.store.resolve(widget.item.file));
      if (!mounted) return;
      final from = widget.startAt ?? (widget.item.finished ? null : widget.item.place?.position);
      if (from != null) await _reel.seek(from);
      if (!mounted) return;
      await _reel.play();
      if (!mounted) return;
      _keepAwake(true);
      setState(() => _ready = true);
      _scheduleRest();
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  static Future<List<Caption>> _loadCaptions(String path) async {
    try {
      final text = utf8.decode(await File(path).readAsBytes(), allowMalformed: true);
      final file = path.toLowerCase().endsWith('.vtt') ? WebVTTCaptionFile(text) : SubRipCaptionFile(text);
      return file.captions;
    } on Object {
      // Captions that cannot be read are no captions, never no film.
      return const [];
    }
  }

  String get _caption {
    final at = _position;
    return _captions.where((caption) => caption.start <= at && at < caption.end).firstOrNull?.text.trim() ?? '';
  }

  void _keepAwake(bool on) => unawaited((on ? WakelockPlus.enable() : WakelockPlus.disable()).catchError((Object _) {}));

  void _onTick() {
    if (!_ready || !mounted || _ended) return;
    if (_reel.length <= Duration.zero) {
      // It stopped being a film: the phone took its decoder for another, or could not go on with it.
      _ready = false;
      _keepAwake(false);
      setState(() => _failed = true);
      return;
    }
    if (_length > Duration.zero && _position >= _length - const Duration(milliseconds: 500) && !_reel.playing) {
      _end();
    } else if (DateTime.now().difference(_lastKept) > const Duration(seconds: 5)) {
      _keep();
    }
    if (mounted) setState(() {});
  }

  /// At the end: a trailer closes, a file waits where it is, and a world's film is watched.
  void _end() {
    _keep(finished: true);
    // Awake still while the next one waits to play: the screen would go dark before it did.
    _keepAwake(!_trailer && (_film?.title.after(_film!.episode.productionId)?.here ?? false));
    if (_trailer) {
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      return;
    }
    final film = _film;
    if (film == null) return;
    _watched(film);
    _rest?.cancel();
    _ended = true;
  }

  void _watched(({FilmTitle title, FilmEpisode episode}) film) {
    final held = film.episode.held;
    if (held != null) unawaited(_watchedIt(film.title.worldId, held).catchError((Object _) {}));
  }

  void _keep({bool finished = false}) {
    // A player that has failed says it is at the start of nothing: the place kept stays as it was.
    if (!_ready || _trailer || _reel.length <= Duration.zero) return;
    _lastKept = DateTime.now();
    final total = _length.inMilliseconds;
    unawaited(
      _keeper(
        widget.item.id,
        Place(position: _position, progress: total == 0 ? 0 : (_position.inMilliseconds / total).clamp(0, 1), updatedAt: DateTime.now().toUtc()),
        finished: finished,
      ),
    );
  }

  /// The chrome rests after 2.5 s of stillness while playing, and never while paused.
  void _scheduleRest() {
    _rest?.cancel();
    if (_reel.playing) _rest = Timer(ArkeSizes.chromeRest, () => mounted ? setState(() => _chrome = false) : null);
  }

  void _wake() {
    if (!mounted) return;
    setState(() => _chrome = true);
    _scheduleRest();
  }

  Future<void> _toggle() async {
    _reel.playing ? await _reel.pause() : await _reel.play();
    _keepAwake(_reel.playing);
    _wake();
  }

  Future<void> _seekTo(Duration at) async {
    await _reel.seek(at < Duration.zero ? Duration.zero : (at > _length ? _length : at));
    _wake();
  }

  Future<void> _seekBy(int seconds) => _seekTo(_position + Duration(seconds: seconds));

  /// Full screen turns the phone and hides the system's bars; leaving it gives both back.
  Future<void> _toggleFullScreen() async {
    _fullScreen = !_fullScreen;
    _fullScreen ? await _fillScreen() : await _restoreSystem();
    _wake();
  }

  static Future<void> _fillScreen() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }

  static Future<void> _restoreSystem() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(const []);
  }

  /// The next episode, as this one was: full screen if it was.
  void _playNext(FilmEpisode next) {
    if (!mounted || next.item == null) return;
    // This page goes only once the next is drawn over it, so what the next has set is not undone.
    _handingOn = true;
    if (_fullScreen) ref.read(filmHandOnProvider).keepFullScreen();
    context.pushReplacement(Routes.open(next.item!.id));
  }

  @override
  void dispose() {
    _rest?.cancel();
    _reel.changes.removeListener(_onTick);
    if (_ready && !_ended && _reel.length > Duration.zero) {
      // Left in its credits, it was watched; a short clip has none to speak of.
      final watched = _length > const Duration(minutes: 5) && _position >= _length - _credits;
      _keep(finished: watched);
      if (_film case final film? when watched) _watched(film);
    }
    // Left while it opens, the player it is making is still its own to close.
    unawaited(_opening.whenComplete(_reel.dispose));
    if (!_handingOn) _keepAwake(false);
    _onScreen.leave(this);
    if (_fullScreen && !_handingOn) unawaited(_restoreSystem());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value ?? const DeviceSettings();
    final film = _film = _trailer ? null : ref.watch(filmOfItemProvider(widget.item.id));
    final loaded = film == null ? null : ref.watch(loadedFilmProvider((film.title.worldId, film.episode.productionId))).value;
    if (_ended && film != null) {
      return Scaffold(
        backgroundColor: _bg,
        body: FilmEnd(
          film: film.title,
          productionId: film.episode.productionId,
          onClose: () => Navigator.of(context).maybePop(),
          onPlay: _playNext,
          onCaughtUp: () {
            if (!_fullScreen) return;
            _fullScreen = false;
            unawaited(_restoreSystem());
          },
        ),
      );
    }
    final turned = MediaQuery.orientationOf(context) == Orientation.landscape;
    final caption = settings.captions ? _caption : '';
    final titles = loaded?.document.titles;
    // A second before they end there is nothing left to skip.
    final skip = _ready && titles != null && _position >= titles.start && _position < titles.end - const Duration(seconds: 1);
    final chapter = loaded == null || loaded.document.chapters.length < 2 ? null : chapterAt(loaded.document, _position);
    final chrome = _chrome && !_chapters;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_chapters) {
            setState(() => _chapters = false);
          } else if (_chrome) {
            setState(() => _chrome = false);
          } else {
            _wake();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: _failed
                  ? const Text('Can’t open this file', style: TextStyle(color: _fg))
                  : _ready
                  ? AspectRatio(aspectRatio: _shape, child: _reel.view())
                  : const CircularProgressIndicator(color: _fg),
            ),
            if (caption.isNotEmpty)
              Positioned(
                left: 24,
                right: 24,
                bottom: chrome ? (turned ? 104 : 196) : 40,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: const Color(0x9E0A0A0A), borderRadius: BorderRadius.circular(ArkeRadius.md)),
                    child: Text(
                      caption,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _fg, fontSize: settings.captionSize.points, height: 1.35),
                    ),
                  ),
                ),
              ),
            IgnorePointer(
              ignoring: !chrome,
              child: ExcludeSemantics(
                excluding: !chrome,
                child: AnimatedOpacity(
                  opacity: chrome ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: _controls(context, settings, film: film, loaded: loaded, chapter: chapter, turned: turned),
                ),
              ),
            ),
            if (skip && !_chapters)
              Positioned(
                right: turned ? _beside(context) + 24 : 20,
                bottom: MediaQuery.paddingOf(context).bottom + (chrome ? (turned ? 108 : 186) : 28),
                child: _SkipTitles(onPressed: () => _seekTo(titles.end)),
              ),
            if (_chapters && loaded != null)
              Align(
                alignment: Alignment.bottomCenter,
                child: ChapterStrip(
                  film: loaded,
                  position: _position,
                  onClose: () => setState(() => _chapters = false),
                  onOpen: (at) {
                    setState(() => _chapters = false);
                    unawaited(_seekTo(at));
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  double get _shape => _reel.size.height > 0 ? _reel.size.width / _reel.size.height : 16 / 9;

  /// Held sideways, how far the film's own edge is in from the screen's.
  double _beside(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return ((screen.width - screen.height * _shape) / 2).clamp(0.0, double.infinity);
  }

  Widget _controls(
    BuildContext context,
    DeviceSettings settings, {
    required ({FilmTitle title, FilmEpisode episode})? film,
    required LoadedFilm? loaded,
    required int? chapter,
    required bool turned,
  }) {
    final captions = _captions.isEmpty
        ? null
        : PlayerPress(icon: Icons.closed_caption_outlined, label: 'Captions', on: settings.captions, onPressed: () => _captionsSheet(context));
    final (eyebrow, title) = switch (film) {
      null => (widget.trailerOf ?? widget.item.author ?? widget.item.format.label, widget.item.title),
      (:final title, :final episode) => (
        title.series ? title.title : title.worldName,
        [episode.name, if (chapter != null) loaded!.document.chapters[chapter].title].join(' · '),
      ),
    };
    final starts = [for (final chapter in widget.item.chapters) chapter.start];
    final full = PlayerPress(
      icon: _fullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
      label: _fullScreen ? 'Leave full screen' : 'Full screen',
      onPressed: _toggleFullScreen,
    );
    final back = PlayerPress(icon: Icons.replay_10, label: 'Back 10 seconds', onPressed: () => _seekBy(-10), size: 26);
    final forward = PlayerPress(icon: Icons.forward_10, label: 'Forward 10 seconds', onPressed: () => _seekBy(10), size: 26);
    return Stack(
      fit: StackFit.expand,
      children: [
        const _Scrims(),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: turned ? 36 : 0),
            child: Column(
              children: [
                PlayerTop(
                  eyebrow: eyebrow,
                  title: title,
                  actions: [
                    if (loaded != null && loaded.document.chapters.length > 1)
                      PlayerPress(
                        icon: Icons.format_list_bulleted_rounded,
                        label: 'Chapters',
                        onPressed: () => turned ? setState(() => _chapters = true) : _chaptersSheet(context, loaded),
                      ),
                    if (turned) ?captions,
                  ],
                ),
                const Spacer(),
                Padding(
                  padding: EdgeInsets.fromLTRB(turned ? 8 : 20, 0, turned ? 8 : 20, turned ? 4 : 12),
                  child: Column(
                    children: [
                      Scrubber(
                        position: _position,
                        length: _length,
                        chapters: starts.length > 1 ? starts : const [],
                        times: !turned,
                        onSeek: (position) {
                          unawaited(_reel.seek(position));
                          _wake();
                        },
                      ),
                      const SizedBox(height: 10),
                      if (turned)
                        Row(
                          children: [
                            PlayerPress(
                              icon: _reel.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              label: _reel.playing ? 'Pause' : 'Play',
                              onPressed: _toggle,
                              size: 26,
                            ),
                            back,
                            forward,
                            const SizedBox(width: 8),
                            Text(
                              '${formatClock(_position)} / ${formatClock(_length)}',
                              style: Theme.of(
                                context,
                              ).textTheme.bodyMedium?.copyWith(color: _fg.withValues(alpha: 0.82), fontFeatures: const [FontFeature.tabularFigures()]),
                            ),
                            const Spacer(),
                            full,
                          ],
                        )
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // With no captions there is no button, and the rest keep their places.
                            captions ?? const SizedBox(width: ArkeSizes.press),
                            back,
                            PlayPause(playing: _reel.playing, onPressed: _toggle),
                            forward,
                            full,
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Upright, the chapters in a sheet (P5b).
  Future<void> _chaptersSheet(BuildContext context, LoadedFilm film) => showPlayerSheet<void>(
    context,
    title: 'Chapters',
    count: '${film.document.chapters.length}',
    builder: (sheet) => ListView(
      shrinkWrap: true,
      children: [
        for (final (i, chapter) in film.document.chapters.indexed)
          FilmChapterRow(
            film: film,
            index: i,
            on: chapterAt(film.document, _position) == i,
            onOpen: () {
              Navigator.of(sheet).pop();
              unawaited(_seekTo(chapter.start));
            },
          ),
      ],
    ),
  );

  /// Captions (P3e): Off or On for the film's own track, and the size, kept on the device.
  Future<void> _captionsSheet(BuildContext context) => showPlayerSheet<void>(
    context,
    title: 'Captions',
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final settings = ref.watch(settingsProvider).value ?? const DeviceSettings();
        final controller = ref.read(settingsProvider.notifier);
        return ListView(
          shrinkWrap: true,
          children: [
            for (final on in [false, true])
              ListTile(
                title: Text(on ? 'On' : 'Off', style: const TextStyle(color: _fg)),
                trailing: settings.captions == on ? const Icon(Icons.check, color: _fg) : null,
                onTap: () => controller.change((current) => current.copyWith(captions: on)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Text(
                'Size',
                style: TextStyle(color: _fg.withValues(alpha: 0.7), fontSize: ArkeType.sizeBase),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<CaptionSize>(
                segments: [for (final size in CaptionSize.values) ButtonSegment(value: size, label: Text(size.label))],
                selected: {settings.captionSize},
                showSelectedIcon: false,
                onSelectionChanged: (value) => controller.change((current) => current.copyWith(captionSize: value.first)),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// A way past the titles while they run (P30f): it comes without a tap, and goes with them.
class _SkipTitles extends StatelessWidget {
  const _SkipTitles({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, ArkeSizes.press),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      backgroundColor: _bg.withValues(alpha: 0.58),
      foregroundColor: _fg,
      side: BorderSide(color: _fg.withValues(alpha: 0.24)),
      textStyle: const TextStyle(fontFamily: ArkeType.family, fontSize: ArkeType.sizeBase, fontWeight: FontWeight.w500),
    ),
    child: const Text('Skip titles'),
  );
}

/// The two scrims the chrome sits on: 168 at the top, 300 at the foot (Studio 156); shorter on a
/// phone held sideways, where they would meet.
class _Scrims extends StatelessWidget {
  const _Scrims();

  @override
  Widget build(BuildContext context) {
    final low = MediaQuery.sizeOf(context).height < 500;
    return Column(
      children: [
        SizedBox(
          height: low ? 140 : 168,
          width: double.infinity,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xBD0A0A0A), Color(0x000A0A0A)]),
            ),
          ),
        ),
        const Spacer(),
        SizedBox(
          height: low ? 170 : 300,
          width: double.infinity,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xE60A0A0A), Color(0x000A0A0A)],
                stops: [0.12, 1],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
