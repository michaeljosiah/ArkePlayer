import 'dart:io';

import 'package:arke_library/arke_library.dart';
import 'package:arke_world/arke_world.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/tokens.dart';
import '../../../app/widgets/shelf.dart';
import '../../worlds/application/worlds.dart';
import '../application/films.dart';

const _fg = ArkeColors.mediaOverlayForeground;

/// The chapter a time is in; null for a film with none.
int? chapterAt(FilmDocument film, Duration at) {
  final index = film.chapters.lastIndexWhere((chapter) => chapter.start <= at);
  return index < 0 ? null : index;
}

/// A section's head, on the page's own ground or, with [ink], over a picture.
class FilmHead extends StatelessWidget {
  const FilmHead(this.title, {this.ink, super.key});

  final String title;
  final Color? ink;

  @override
  Widget build(BuildContext context) => ink == null
      ? SectionHead(title)
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: ink)),
          ),
        );
}

/// An episode as a row (P30d): a Wide still, its name and its length, and what a press would do — get
/// it, play it, or the tick of one watched. The one being watched carries its line and the time left;
/// one to come is dashed, with its date.
class FilmEpisodeRow extends StatelessWidget {
  const FilmEpisodeRow({
    required FilmEpisode this.episode,
    required this.picture,
    required this.state,
    required this.onOpen,
    this.onCancel,
    this.fresh = false,
    super.key,
  }) : name = null,
       soon = null;

  const FilmEpisodeRow.soon({required String this.name, required String line, super.key})
    : episode = null,
      picture = null,
      fresh = false,
      state = const NotInstalling(),
      onOpen = null,
      onCancel = null,
      soon = line;

  final FilmEpisode? episode;
  final String? name;
  final String? soon;
  final ImageProvider? picture;
  final InstallState state;
  final bool fresh;

  /// Plays it, or gets it; null where nothing can be done yet.
  final VoidCallback? onOpen;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final surface = context.surface;
    final episode = this.episode;
    final tablet = MediaQuery.sizeOf(context).width >= WindowBands.wide;
    final still = tablet ? const Size(208, 117) : const Size(144, 81);
    final watched = episode != null && episode.watched && !episode.begun;
    // One here plays as it is, whatever the list now names.
    final newerApp = episode != null && !episode.here && (episode.listed?.needsNewerApp ?? false);
    final line = switch (state) {
      final Installing installing => installing.line,
      _ => soon ?? (newerApp ? 'Update app' : episode?.line),
    };
    final (IconData, String)? end = switch (state) {
      Installing() => (Icons.close_rounded, 'Cancel'),
      _ when episode == null || newerApp => null,
      _ when watched => (Icons.check_circle_outline_rounded, 'Watched'),
      _ when episode.here => (Icons.play_arrow_rounded, 'Play'),
      _ when onOpen != null => (Icons.download_rounded, 'Get'),
      _ => null,
    };
    final at = switch (state) {
      final Installing installing => installing.fraction,
      _ => episode?.progress,
    };
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Row(
        children: [
          SizedBox.fromSize(
            size: still,
            child: soon != null
                ? CustomPaint(
                    painter: _DashedBox(surface.foreground.withValues(alpha: 0.26)),
                    child: Icon(Icons.calendar_today_outlined, size: 22, color: surface.mutedForeground),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (picture != null)
                          Image(
                            image: picture!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stack) => ColoredBox(color: surface.secondary),
                          )
                        else
                          ColoredBox(color: surface.secondary),
                        if (fresh) const Positioned(left: 6, top: 6, child: NewTag(onMedia: true)),
                        if (at != null) Positioned(left: 8, right: 8, bottom: 7, child: StillLine(at)),
                      ],
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  episode?.name ?? name!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    fontSize: ArkeType.sizeBase,
                    fontWeight: FontWeight.w500,
                    color: watched || soon != null ? surface.mutedForeground : null,
                  ),
                ),
                if (line != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(color: surface.mutedForeground, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ],
            ),
          ),
          if (end case (final icon, _))
            SizedBox.square(
              dimension: ArkeSizes.press,
              child: Icon(icon, size: 22, color: watched ? surface.mutedForeground : surface.foreground),
            ),
        ],
      ),
    );
    final press = state is Installing ? onCancel : onOpen;
    return Semantics(
      button: press != null,
      label: [episode?.name ?? name, if (fresh) 'New', line, end?.$2].nonNulls.join(', '),
      onTap: press,
      child: ExcludeSemantics(
        child: press == null ? row : InkWell(onTap: press, child: row),
      ),
    );
  }
}

/// A still's thin line: how far through it someone is, or how much of it has come.
class StillLine extends StatelessWidget {
  const StillLine(this.at, {super.key});
  final double at;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(ArkeRadius.pill),
    child: LinearProgressIndicator(value: at.clamp(0.0, 1.0), minHeight: 3, color: _fg, backgroundColor: _fg.withValues(alpha: 0.34)),
  );
}

/// A chapter's still, or its ground when the film gives it none; ringed, with its line, while it plays.
class ChapterStill extends StatelessWidget {
  const ChapterStill({required this.film, required this.index, this.on = false, this.at, super.key});
  final LoadedFilm film;
  final int index;
  final bool on;

  /// How far through the chapter, 0 to 1, under the one playing.
  final double? at;

  @override
  Widget build(BuildContext context) {
    final still = film.document.chapters[index].still;
    return Container(
      foregroundDecoration: on
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: _fg, width: 2, strokeAlign: BorderSide.strokeAlignOutside),
            )
          : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (still == null)
              const ColoredBox(color: ArkeColors.neutral800)
            else
              Image.file(
                File(film.pathOf(still)),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => const ColoredBox(color: ArkeColors.neutral800),
              ),
            if (at != null) Positioned(left: 8, right: 8, bottom: 7, child: StillLine(at!)),
          ],
        ),
      ),
    );
  }
}

/// A chapter as a row: in the Chapters sheet over a film held upright (P5b), and on a film's own page.
class FilmChapterRow extends StatelessWidget {
  const FilmChapterRow({required this.film, required this.index, required this.on, required this.onOpen, this.ink = _fg, super.key});
  final LoadedFilm film;
  final int index;
  final bool on;
  final VoidCallback onOpen;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final chapter = film.document.chapters[index];
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: on,
      label: '${chapter.title}, ${formatClock(chapter.start)}',
      onTap: onOpen,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  height: 54,
                  child: ChapterStill(film: film, index: index, on: on),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chapter.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(fontSize: ArkeType.sizeBase, fontWeight: on ? FontWeight.w600 : FontWeight.w500, color: ink),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formatClock(chapter.start),
                        style: text.labelSmall?.copyWith(color: ink.withValues(alpha: 0.66), fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dashed still of an episode still to come.
class _DashedBox extends CustomPainter {
  const _DashedBox(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(9)).deflate(0.5));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 8) {
        canvas.drawPath(metric.extractPath(at, at + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBox old) => old.color != color;
}
