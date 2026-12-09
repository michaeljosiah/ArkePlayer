import 'package:arke_library/arke_library.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/tokens.dart';
import '../../players/presentation/chrome.dart';
import '../application/films.dart';
import 'film_widgets.dart';

const _fg = ArkeColors.mediaOverlayForeground;

/// Turned, a film's chapters along its foot (P30h): a still each, the one playing ringed with its line.
class ChapterStrip extends StatefulWidget {
  const ChapterStrip({required this.film, required this.position, required this.onClose, required this.onOpen, super.key});

  final LoadedFilm film;
  final Duration position;
  final VoidCallback onClose;
  final ValueChanged<Duration> onOpen;

  @override
  State<ChapterStrip> createState() => _ChapterStripState();
}

class _ChapterStripState extends State<ChapterStrip> {
  static const _width = 178.0;
  static const _gap = 12.0;

  // Opens with the one playing in view, the one before it at the edge.
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: ((chapterAt(widget.film.document, widget.position) ?? 0) - 1).clamp(0, 1 << 20) * (_width + _gap),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final document = widget.film.document;
    final on = chapterAt(document, widget.position);
    double? through(int i) {
      if (i != on) return null;
      final start = document.chapters[i].start;
      final end = i + 1 < document.chapters.length ? document.chapters[i + 1].start : document.length;
      final length = (end - start).inMilliseconds;
      return length <= 0 ? 0 : ((widget.position - start).inMilliseconds / length).clamp(0.0, 1.0);
    }

    return GestureDetector(
      // Its own taps, so a press between stills does not close it.
      onTap: () {},
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xF00A0A0A), Color(0xF00A0A0A), Color(0x000A0A0A)],
            stops: [0, 0.58, 1],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.only(top: 64, bottom: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 48, right: 36),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Chapters', style: text.titleMedium?.copyWith(color: _fg)),
                      ),
                      PlayerPress(icon: Icons.close_rounded, label: 'Close', onPressed: widget.onClose),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, chapter) in document.chapters.indexed) ...[
                        if (i > 0) const SizedBox(width: _gap),
                        Semantics(
                          button: true,
                          selected: i == on,
                          label: '${chapter.title}, ${formatClock(chapter.start)}',
                          onTap: () => widget.onOpen(chapter.start),
                          child: ExcludeSemantics(
                            child: GestureDetector(
                              onTap: () => widget.onOpen(chapter.start),
                              child: SizedBox(
                                width: _width,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      height: 100,
                                      width: _width,
                                      child: ChapterStill(film: widget.film, index: i, on: i == on, at: through(i)),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      chapter.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.bodyMedium?.copyWith(color: _fg),
                                    ),
                                    Text(
                                      formatClock(chapter.start),
                                      style: text.labelSmall?.copyWith(color: _fg.withValues(alpha: 0.7), fontFeatures: const [FontFeature.tabularFigures()]),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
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
