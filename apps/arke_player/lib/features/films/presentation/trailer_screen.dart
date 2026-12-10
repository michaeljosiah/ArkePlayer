import 'package:arke_library/arke_library.dart';
import 'package:arke_publication/arke_publication.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/services.dart';
import '../../../app/theme/tokens.dart';
import '../../players/presentation/film_screen.dart';
import '../application/films.dart';

/// A film's or a series' trailer (P30 rule 5), before any of it is downloaded: fetched once and
/// checked, then in the film player, which closes at its end.
class TrailerScreen extends ConsumerWidget {
  const TrailerScreen({required this.worldId, required this.filmId, super.key});

  final String worldId;
  final String filmId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final film = ref.watch(filmTitleProvider((worldId, filmId)));
    final trailer = film?.trailer;
    final store = ref.watch(libraryStoreProvider).value;
    final file = trailer == null ? null : ref.watch(trailerFileProvider(trailer.sha256));
    if (file != null && file.hasValue && store != null) {
      return FilmScreen(
        trailerOf: film!.title,
        store: store,
        item: LibraryItem(
          id: '_trailer',
          format: FileFormat.mp4,
          title: 'Trailer',
          byteLength: trailer!.byteLength,
          addedAt: DateTime.fromMillisecondsSinceEpoch(0),
          // Beside the library rather than in it, where the store's own paths start.
          file: '../trailers/${file.requireValue.uri.pathSegments.last}',
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: file == null || file.hasError
                ? const Text('No connection', style: TextStyle(color: ArkeColors.mediaOverlayForeground))
                : const CircularProgressIndicator(color: ArkeColors.mediaOverlayForeground),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Close',
                  color: ArkeColors.mediaOverlayForeground,
                  icon: const Icon(Icons.keyboard_arrow_down, size: 28),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
