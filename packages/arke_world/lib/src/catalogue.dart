import 'dart:convert';

import 'package:arke_library/arke_library.dart';

import 'comic.dart';
import 'film.dart';
import 'manifest.dart';
import 'music.dart';
import 'story.dart';

/// What a production is, as the design writes it (P1 rule 6): `Audiobook · Book · 2 h 3 m` for a
/// book with its narration, `Audiobook · 6 h 12 m` for narration alone, `Book` for a book alone.
String productionKind({required bool book, required bool narration, Duration? length}) =>
    [if (narration) 'Audiobook', if (book) 'Book', if (narration && length != null) formatLength(length)].join(' · ');

/// A picture published beside Arke's list (SPEC-058 rev 10): where it is and the bytes it must have,
/// pinned as a package is. It comes with the list, so a new or changed picture needs no new app.
/// It rides under `pins`, never in place of the bundle path beside it: every Player before it reads
/// `picture` as a string, and would throw on an object there and ignore the whole list.
class PicturePin {
  const PicturePin({required this.url, required this.byteLength, required this.sha256});

  final Uri url;
  final int byteLength;
  final String sha256;

  /// A cover at 1024 × 1536 is well under a megabyte; anything near this is not a picture for a row.
  static const maxBytes = 4 * 1024 * 1024;

  @override
  bool operator ==(Object other) => other is PicturePin && other.url == url && other.byteLength == byteLength && other.sha256 == sha256;

  @override
  int get hashCode => Object.hash(url, byteLength, sha256);
}

/// A production a catalogue world holds, as its page shows it before the world is installed
/// (P9c's Inside): a title, its kind line and a picture bundled with the app.
class CatalogueProduction {
  const CatalogueProduction({
    required this.title,
    required this.kind,
    this.picture,
    this.tall,
    this.picturePin,
    this.tallPin,
    this.id,
    this.schedule,
    this.package,
    this.music,
    this.story,
    this.comic,
    this.film,
    this.episode,
    this.episodes = const [],
    this.trailer,
    this.next,
  });

  final String title;
  final String kind;

  /// An asset path in the app's bundle.
  final String? picture;

  /// Its Tall cover, an asset path in the app's bundle (SPEC-058 rev 9, Player P16 call 14): what a
  /// poster and a phone's feature show. Without one they show [picture] whole over its blur.
  final String? tall;

  /// The same pictures published beside the list (SPEC-058 rev 10): shown in place of [picture] and
  /// [tall] once fetched and checked.
  final PicturePin? picturePin;
  final PicturePin? tallPin;

  /// Its id in the world's package, so a tile opens the world's page at it; absent in older lists.
  final String? id;

  /// When its author says new chapters come (SPEC-058 R-48, R-53), as `pin_world` copied it.
  final WorldSchedule? schedule;

  /// Its own production package, published alone beside the world's edition (SPEC-058 R-71), pinned
  /// as an edition is, with its edition label and fingerprint; null when it is in the edition.
  final CataloguePackage? package;

  /// What kind of music it is (R-71), so its tile is square and it sits under Music; null when it is
  /// not music.
  final MusicKind? music;

  /// Its story package (SPEC-058 R-82), an interactive movie or a visual novel published alone: pinned
  /// as [package] is, under a key of its own, since every Player of rev 11 installs every `package` it
  /// reads and would fetch a story it cannot play. Null when it is not a story.
  final CatalogueStory? story;

  /// Its graphic novel's package (SPEC-064 R-51, P20 call 28), pinned under a key of its own for the
  /// same reason as [story]. Null when it is not a graphic novel.
  final CatalogueStory? comic;

  /// Its film's package (SPEC-058 R-106, P30), or an episode's, pinned under a key of its own. Unlike
  /// the others it is never fetched on its own: only when someone presses Get (call 60).
  final CatalogueFilm? film;

  /// The series it is an episode of, by id, and its number in it, as the list writes it. [parseCatalogue]
  /// gathers a series' episodes into one title, so a listed world's productions hold the series, and
  /// its [episodes] hold these.
  final ({String series, int number})? episode;

  /// A series' episodes in order (P30 rule 1): set on the series itself, the one title its world
  /// shows for all of them.
  final List<CatalogueProduction> episodes;

  /// A film's or a series' trailer (P30 rule 5), played before anything is downloaded.
  final CatalogueTrailer? trailer;

  /// The next episode to come, once it has a date (P30 rule 6).
  final ({int number, DateTime date})? next;

  /// A series: one title, its episodes inside it.
  bool get isSeries => episodes.isNotEmpty || next != null;

  /// A film or a series, which opens the film's own page (P30).
  bool get isFilm => film != null || isSeries;

  /// The package pressed for or fetched: [alone], or a film this Player plays, on Get.
  CataloguePackage? get pin => alone ?? (film != null && film!.playable ? film : null);

  /// The package this Player installs for it on its own (SPEC-058 R-72, R-83): its production package,
  /// or its story or graphic novel when this Player reads the document's version. One it does not read
  /// is never fetched (R-82).
  CataloguePackage? get alone => film != null
      ? null
      : package ?? (story != null && story!.playable ? story : null) ?? (comic != null && supportedComicVersions.contains(comic!.version) ? comic : null);

  /// A story, graphic novel or film listed in a version this Player does not read: its tile says
  /// `Update app` (P18 rule 7, P20h). A series does only when none of its episodes can be played.
  bool get needsNewerApp {
    if (isSeries) return episodes.isNotEmpty && episodes.every((episode) => episode.needsNewerApp);
    // A film beside a story is the same thing for an older Player, so the film alone decides.
    if (film case final film?) return !film.playable;
    return (story != null && !story!.playable) || (comic != null && !supportedComicVersions.contains(comic!.version));
  }
}

/// Where a world's package is and the bytes it must have. The digest is pinned by the build, as
/// the Studio pins its Sample world: the package the app downloads is the one it was built to
/// expect, or it is refused.
class CataloguePackage {
  const CataloguePackage({required this.url, required this.byteLength, required this.sha256, this.edition, this.fingerprint});

  final Uri url;
  final int byteLength;
  final String sha256;

  /// The package's edition label (SPEC-058 R-30), as its `world.json` names it.
  final String? edition;

  /// The edition's fingerprint, as `editionFingerprint` makes it: what an installed world is
  /// compared by to see an update (P12 rule 2, P10 rule 2).
  final String? fingerprint;

  /// The parts released since this edition, in release order (SPEC-058 R-49). Empty for a guide.
  List<CataloguePart> get parts => const [];
}

/// A story package's pin (SPEC-058 R-82): a production package's, with the version of the story
/// document inside, so a later document can be listed without a Player fetching what it cannot play.
class CatalogueStory extends CataloguePackage {
  const CatalogueStory({
    required super.url,
    required super.byteLength,
    required super.sha256,
    required String super.edition,
    required String super.fingerprint,
    required this.version,
  });

  /// The story document's version.
  final int version;

  /// Whether this Player plays it. One it does not shows `Update app` and is never fetched (P18 rule 7,
  /// call 21).
  bool get playable => supportedStoryVersions.contains(version);
}

/// A film package's pin (SPEC-058 R-106), with the version of the film document inside, as a story's is.
class CatalogueFilm extends CataloguePackage {
  const CatalogueFilm({
    required super.url,
    required super.byteLength,
    required super.sha256,
    required String super.edition,
    required String super.fingerprint,
    required this.version,
  });

  /// The film document's version.
  final int version;

  /// Whether this Player plays it. One it does not shows `Update app` and is never fetched.
  bool get playable => supportedFilmVersions.contains(version);
}

/// A trailer published beside the list: one MP4, pinned as a package is.
class CatalogueTrailer extends CataloguePackage {
  const CatalogueTrailer({required super.url, required super.byteLength, required super.sha256});

  /// A minute or two at a phone's size; anything past this is not a trailer.
  static const maxBytes = 64 * 1024 * 1024;
}

/// A chapter a part brings, as Discover, New and a notification name it before it is fetched.
class CataloguePartChapter {
  const CataloguePartChapter({required this.id, required this.number, required this.title});
  final String id;
  final int number;
  final String title;
}

/// A part pinned as a package is (SPEC-058 R-49): the chapters released after an edition, with
/// the day it was released and what it brings.
class CataloguePart extends CataloguePackage {
  const CataloguePart({
    required super.url,
    required super.byteLength,
    required super.sha256,
    required String super.edition,
    required String super.fingerprint,
    required this.released,
    required this.production,
    required this.chapters,
  });

  /// UTC midnight of the day it was released.
  final DateTime released;
  final String production;
  final List<CataloguePartChapter> chapters;
}

/// An edition's pin with the parts released since it.
class CatalogueEdition extends CataloguePackage {
  const CatalogueEdition({required super.url, required super.byteLength, required super.sha256, super.edition, super.fingerprint, this.parts = const []});

  @override
  final List<CataloguePart> parts;
}

/// A world a person can install (P9 rule 1). The list ships with the app, so it shows offline and
/// needs no Arke cloud; it is also fetched from Arke's address (P12 rule 1), so a newer edition
/// shows without an update.
class CatalogueWorld {
  const CatalogueWorld({
    required this.id,
    required this.name,
    required this.productions,
    this.logline,
    this.keyArt,
    this.keyArtPin,
    this.package,
    this.guide,
    this.replaces = const [],
    this.genres = const [],
    this.age,
    this.start,
  });

  final String id;
  final String name;
  final String? logline;

  /// What Worlds' chips and Search's cards sort it by, as the list names them (P22 rule 8, call 41).
  final List<String> genres;

  /// Its age as the list names it: `16+`, `18+` (P22 rule 9, call 42). Shown on its cover, card and
  /// page; an adult one stays in plain view and asks only when someone wants the title itself.
  final String? age;

  /// The production Start opens, by id (P22 rule 3, call 39). Null: the list's first that is not music.
  final String? start;

  /// An age of 18 or more: Start, Play and Read ask first (P22e, call 42).
  bool get adult => (int.tryParse(age?.replaceAll('+', '') ?? '') ?? 0) >= 18;

  /// What Start opens (call 39): the production the list names, else its first story. Never a film by
  /// itself, which Start does not bring (P30 rule 4).
  CatalogueProduction? get startsAt =>
      productions.where((production) => production.id != null && production.id == start).firstOrNull ??
      productions.where((production) => production.music == null && !production.isFilm).firstOrNull ??
      productions.where((production) => production.music == null).firstOrNull ??
      productions.firstOrNull;

  /// An asset path in the app's bundle.
  final String? keyArt;

  /// The key art published beside the list (SPEC-058 rev 10), shown in place of [keyArt] once
  /// fetched and checked.
  final PicturePin? keyArtPin;
  final List<CatalogueProduction> productions;

  /// The world's edition, when published. Productions may be published first on their own.
  final CataloguePackage? package;

  /// At least one published package this Player understands, including a standalone story. A film is
  /// got on its own page, so a world of films alone has nothing for Start to bring.
  bool get installable => package != null || productions.any((production) => production.alone != null);

  /// All supported packages needed for a first install.
  int get downloadBytes =>
      (package?.byteLength ?? 0) +
      (package?.parts ?? const <CataloguePart>[]).fold<int>(0, (sum, part) => sum + part.byteLength) +
      productions.fold<int>(0, (sum, production) => sum + (production.alone?.byteLength ?? 0));

  /// The world's guide alone, pinned as its package is, so the world can be explored before it is
  /// installed (SPEC-059 R-10, R-23). Null when the world has none.
  final CataloguePackage? guide;

  /// The ids this world was once published under (SPEC-058 R-30): a world installed under one of
  /// them is an older edition of this one, so it is offered `Update`, not a second world.
  final List<String> replaces;

  /// Whether a world installed under [id] is this one, under this id or one it replaces.
  bool covers(String id) => id == this.id || replaces.contains(id);
}

/// The production Discover opens on (SPEC-058 rev 9, Player P16 call 15): a world, and one of its
/// productions or, unnamed, its first.
class CatalogueFeature {
  const CatalogueFeature({required this.world, this.production});
  final String world;
  final String? production;
}

/// A list of Arke's worlds (SPEC-058 R-30): its [serial] rises with every list published, so of two
/// lists the one with the higher serial is the newer. It may name Discover's [feature] and the world
/// of its [band] (P16 call 15); a name that matches no world is the reader's to ignore.
class Catalogue {
  const Catalogue({required this.serial, required this.worlds, this.feature, this.band});
  final int serial;
  final List<CatalogueWorld> worlds;
  final CatalogueFeature? feature;
  final String? band;

  static const empty = Catalogue(serial: 0, worlds: []);
}

final _slug = RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$');
final _digest = RegExp(r'^[a-f0-9]{64}$');

/// An entry's `pins` (SPEC-058 rev 10): a map from the bundle-path key it stands beside to a pin.
/// Keys it does not know are left for a newer reader; a known one must be a pin.
Map<String, Object?> _pins(Object? value, String what) => switch (value) {
  null => const {},
  final Map<String, Object?> pins => pins,
  _ => throw FormatException('$what pins'),
};

PicturePin? _picturePin(Map<String, Object?> pins, String key, String what) {
  final value = pins[key];
  if (value == null) return null;
  if (value case {'url': final String url, 'byteLength': final int byteLength, 'sha256': final String sha256}) {
    final uri = Uri.tryParse(url);
    // A picture comes over HTTPS only, as a world does, and is checked by its length and digest.
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && byteLength > 0 && byteLength <= PicturePin.maxBytes && _digest.hasMatch(sha256)) {
      return PicturePin(url: uri, byteLength: byteLength, sha256: sha256);
    }
  }
  throw FormatException('$what pins $key');
}

/// A listed production's own package (SPEC-058 R-71): pinned as an edition is, by its address, length
/// and SHA-256, and its edition label and fingerprint, which a phone compares to see that production's
/// update. Both are required: a production package is never offered without them.
CataloguePackage? _productionPackage(Object? value, String what) {
  if (value == null) return null;
  if (value case {
    'url': final String url,
    'byteLength': final int byteLength,
    'sha256': final String sha256,
    'edition': final String edition,
    'fingerprint': final String fingerprint,
  }) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.scheme == 'https' && byteLength > 0 && _digest.hasMatch(sha256) && edition.trim().isNotEmpty && _digest.hasMatch(fingerprint)) {
      return CataloguePackage(url: uri, byteLength: byteLength, sha256: sha256, edition: edition, fingerprint: fingerprint);
    }
  }
  throw FormatException('$what package');
}

/// A listed production's story (R-82): its package's pin and the document's version. A version this
/// Player does not play still reads, so its tile can say `Update app`; a pin that is malformed is, as a
/// production package's is.
CatalogueStory? _story(Object? value, String what) {
  if (value == null) return null;
  final pin = _productionPackage(value, '$what story')!;
  final version = (value as Map<String, Object?>)['version'];
  if (version is! int || version < 1) throw FormatException('$what story version');
  return CatalogueStory(url: pin.url, byteLength: pin.byteLength, sha256: pin.sha256, edition: pin.edition!, fingerprint: pin.fingerprint!, version: version);
}

/// A listed production's film (SPEC-058 R-106), as [_story] reads a story's.
CatalogueFilm? _film(Object? value, String what) {
  final pin = _story(value, what);
  if (pin == null) return null;
  return CatalogueFilm(
    url: pin.url,
    byteLength: pin.byteLength,
    sha256: pin.sha256,
    edition: pin.edition!,
    fingerprint: pin.fingerprint!,
    version: pin.version,
  );
}

CatalogueTrailer? _trailer(Object? value, String what) {
  if (value == null) return null;
  if (value case {'url': final String url, 'byteLength': final int byteLength, 'sha256': final String sha256}) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && byteLength > 0 && byteLength <= CatalogueTrailer.maxBytes && _digest.hasMatch(sha256)) {
      return CatalogueTrailer(url: uri, byteLength: byteLength, sha256: sha256);
    }
  }
  throw FormatException('$what trailer');
}

({String series, int number})? _episode(Object? value, String what) {
  if (value == null) return null;
  if (value case {'id': final String id, 'number': final int number} when _slug.hasMatch(id) && number > 0 && number <= maxFilmEpisode) {
    return (series: id, number: number);
  }
  throw FormatException('$what series');
}

/// Gathers each of a world's series into one title (SPEC-058 R-106, P30 rule 1), where its first
/// episode was listed; a series with none out yet goes last, once it has a date. The list writes the
/// episodes as productions of their own, so a Player from before films still shows them.
List<CatalogueProduction> _gathered(List<CatalogueProduction> productions, Object? raw, String what) {
  if (raw == null) return productions;
  if (raw is! List<Object?>) throw FormatException('$what series');
  final gathered = [...productions];
  final ids = {for (final production in productions) ?production.id};
  for (final value in raw) {
    if (value is! Map<String, Object?>) throw FormatException('$what series');
    final id = value['id'];
    final title = value['title'];
    if (id is! String || !_slug.hasMatch(id) || !ids.add(id) || title is! String || title.trim().isEmpty) throw FormatException('$what series $id');
    final pins = _pins(value['pins'], '$what series $id');
    final next = switch (value['next']) {
      null => null,
      {'number': final int number, 'date': final Object? date} when number > 0 && number <= maxFilmEpisode && parseDay(date) != null => (
        number: number,
        date: parseDay(date)!,
      ),
      _ => throw FormatException('$what series $id next'),
    };
    final episodes = productions.where((production) => production.episode?.series == id).toList()
      ..sort((a, b) => a.episode!.number.compareTo(b.episode!.number));
    if (episodes.isEmpty && next == null) continue;
    final first = episodes.isEmpty ? gathered.length : gathered.indexOf(episodes.reduce((a, b) => gathered.indexOf(a) < gathered.indexOf(b) ? a : b));
    final series = CatalogueProduction(
      title: title,
      kind: 'Series · ${episodes.length == 1 ? '1 episode' : '${episodes.length} episodes'}',
      id: id,
      picture: value['picture'] as String? ?? episodes.firstOrNull?.picture,
      tall: value['tall'] as String? ?? episodes.firstOrNull?.tall,
      picturePin: _picturePin(pins, 'picture', '$what series $id') ?? episodes.firstOrNull?.picturePin,
      tallPin: _picturePin(pins, 'tall', '$what series $id') ?? episodes.firstOrNull?.tallPin,
      episodes: List.unmodifiable(episodes),
      trailer: _trailer(value['trailer'], '$what series $id'),
      next: next,
    );
    gathered
      ..insert(first, series)
      ..removeWhere((production) => production.episode?.series == id);
  }
  return gathered;
}

/// A listed production's music kind (R-71), one of the three a music document names. A kind this
/// Player does not know reads as none, so the production is simply not placed under Music: refusing
/// it would make every released Player ignore the whole fetched list, editions and parts included,
/// the trap R-64 keeps `pins` out of. A value that is not a word at all is still malformed.
MusicKind? _musicKind(Object? value, String what) => switch (value) {
  null => null,
  final String kind => MusicKind.values.where((known) => known.name == kind).firstOrNull,
  _ => throw FormatException('$what music'),
};

/// Reads a list of Arke's worlds: the one the app ships (`assets/worlds/catalogue.json`) or one
/// fetched from Arke's address. Version 1 has no serial and no editions. Throws [FormatException]
/// when it is malformed: the app's own list is a build error, a fetched one is ignored.
Catalogue parseCatalogue(String text) {
  final json = jsonDecode(text);
  if (json is! Map<String, Object?> || json['worlds'] is! List<Object?>) throw const FormatException('catalogue');
  final version = json['version'];
  if (version != 1 && version != 2) throw const FormatException('catalogue version');
  final serial = version == 1 ? 0 : json['serial'];
  if (serial is! int || serial < 0) throw const FormatException('catalogue serial');
  final worlds = <CatalogueWorld>[];
  final ids = <String>{};
  for (final raw in json['worlds']! as List<Object?>) {
    if (raw is! Map<String, Object?>) throw const FormatException('catalogue world');
    final id = raw['id'];
    final name = raw['name'];
    if (id is! String || !_slug.hasMatch(id) || !ids.add(id) || name is! String || name.isEmpty) throw FormatException('catalogue world $id');
    final productions = [
      for (final production in raw['productions'] as List<Object?>? ?? const [])
        if (production case {'title': final String title, 'kind': final String kind})
          CatalogueProduction(
            title: title,
            kind: kind,
            picture: production['picture'] as String?,
            tall: switch (production['tall']) {
              null => null,
              final String tall when tall.isNotEmpty => tall,
              _ => throw FormatException('catalogue world $id production tall'),
            },
            picturePin: _picturePin(_pins(production['pins'], 'catalogue world $id production'), 'picture', 'catalogue world $id production'),
            tallPin: _picturePin(_pins(production['pins'], 'catalogue world $id production'), 'tall', 'catalogue world $id production'),
            id: switch (production['id']) {
              null => null,
              final String productionId when _slug.hasMatch(productionId) => productionId,
              _ => throw FormatException('catalogue world $id production id'),
            },
            schedule: production['schedule'] == null ? null : WorldSchedule.read(production['schedule']),
            package: _productionPackage(production['package'], 'catalogue world $id production'),
            music: _musicKind(production['music'], 'catalogue world $id production'),
            story: _story(production['story'], 'catalogue world $id production'),
            comic: _story(production['comic'], 'catalogue world $id production comic'),
            film: _film(production['film'], 'catalogue world $id production film'),
            episode: _episode(production['series'], 'catalogue world $id production'),
            trailer: _trailer(production['trailer'], 'catalogue world $id production'),
          )
        else
          throw FormatException('catalogue world $id production'),
    ];
    (Uri, int, String, String?, String?) pinOf(Object? value, String what) {
      if (value case {'url': final String url, 'byteLength': final int byteLength, 'sha256': final String sha256}) {
        final uri = Uri.parse(url);
        // A world arrives over HTTPS only (P2 rule 5's Paste a link holds the same line).
        if (uri.scheme != 'https' || byteLength <= 0 || !_digest.hasMatch(sha256)) throw FormatException('catalogue world $id $what');
        final pin = value as Map<String, Object?>;
        final edition = pin['edition'];
        final fingerprint = pin['fingerprint'];
        if (edition != null && (edition is! String || edition.trim().isEmpty)) throw FormatException('catalogue world $id $what edition');
        if (fingerprint != null && (fingerprint is! String || !_digest.hasMatch(fingerprint))) throw FormatException('catalogue world $id $what fingerprint');
        return (uri, byteLength, sha256, edition as String?, fingerprint as String?);
      }
      throw FormatException('catalogue world $id $what');
    }

    // A part names its day, its production and its chapters, so Discover, New and a notification
    // show it before it is fetched (SPEC-058 R-49).
    CataloguePart partOf(Object? value, int index) {
      final what = 'part ${index + 1}';
      final (url, byteLength, sha256, edition, fingerprint) = pinOf(value, what);
      final pin = value! as Map<String, Object?>;
      final released = parseDay(pin['released']);
      final production = pin['production'];
      final chapters = pin['chapters'];
      if (edition == null || fingerprint == null || released == null || production is! String || !_slug.hasMatch(production) || chapters is! List<Object?>) {
        throw FormatException('catalogue world $id $what');
      }
      return CataloguePart(
        url: url,
        byteLength: byteLength,
        sha256: sha256,
        edition: edition,
        fingerprint: fingerprint,
        released: released,
        production: production,
        chapters: List.unmodifiable([
          for (final chapter in chapters)
            if (chapter case {
              'id': final String chapterId,
              'number': final int number,
              'title': final String title,
            } when _slug.hasMatch(chapterId) && number > 0)
              CataloguePartChapter(id: chapterId, number: number, title: title)
            else
              throw FormatException('catalogue world $id $what chapter'),
        ]),
      );
    }

    CataloguePackage? pinned(String key) {
      if (raw[key] == null) return null;
      final (url, byteLength, sha256, edition, fingerprint) = pinOf(raw[key], key);
      if (key != 'package') return CataloguePackage(url: url, byteLength: byteLength, sha256: sha256, edition: edition, fingerprint: fingerprint);
      final parts = (raw[key]! as Map<String, Object?>)['parts'] ?? const <Object?>[];
      if (parts is! List<Object?>) throw FormatException('catalogue world $id parts');
      return CatalogueEdition(
        url: url,
        byteLength: byteLength,
        sha256: sha256,
        edition: edition,
        fingerprint: fingerprint,
        parts: List.unmodifiable([for (final (index, part) in parts.indexed) partOf(part, index)]),
      );
    }

    final replaces = raw['replaces'] ?? const <Object?>[];
    if (replaces is! List<Object?> || replaces.any((old) => old is! String || !_slug.hasMatch(old) || old == id)) {
      throw FormatException('catalogue world $id replaces');
    }
    final genres = raw['genres'] ?? const <Object?>[];
    if (genres is! List<Object?> || genres.any((genre) => genre is! String || genre.isEmpty)) throw FormatException('catalogue world $id genres');
    final age = raw['age'];
    if (age != null && (age is! String || !RegExp(r'^\d{1,2}\+$').hasMatch(age))) throw FormatException('catalogue world $id age');
    final start = raw['start'];
    if (start != null && (start is! String || !_slug.hasMatch(start))) throw FormatException('catalogue world $id start');
    worlds.add(
      CatalogueWorld(
        id: id,
        name: name,
        genres: List.unmodifiable(genres.cast<String>()),
        age: age as String?,
        start: start as String?,
        logline: raw['logline'] as String?,
        keyArt: raw['keyArt'] as String?,
        keyArtPin: _picturePin(_pins(raw['pins'], 'catalogue world $id'), 'keyArt', 'catalogue world $id'),
        productions: List.unmodifiable(_gathered(productions, raw['series'], 'catalogue world $id')),
        package: pinned('package'),
        guide: pinned('guide'),
        replaces: List.unmodifiable(replaces.cast<String>()),
      ),
    );
  }
  // Discover's feature and band (P16 call 15) are names, kept even when no listed world answers to them,
  // so a list that names a world before it is published still reads.
  final feature = switch (json['feature']) {
    null => null,
    {'world': final String world} && final Map<String, Object?> named when _slug.hasMatch(world) => CatalogueFeature(
      world: world,
      production: switch (named['production']) {
        null => null,
        final String production when _slug.hasMatch(production) => production,
        _ => throw const FormatException('catalogue feature production'),
      },
    ),
    _ => throw const FormatException('catalogue feature'),
  };
  final band = switch (json['band']) {
    null => null,
    final String world when _slug.hasMatch(world) => world,
    _ => throw const FormatException('catalogue band'),
  };
  return Catalogue(serial: serial, worlds: List.unmodifiable(worlds), feature: feature, band: band);
}

/// The worlds of the list the app ships, as [parseCatalogue] reads them.
List<CatalogueWorld> readCatalogue(String text) => parseCatalogue(text).worlds;

/// The list Worlds shows (SPEC-058 R-31): of the list the app ships and the list it fetched and
/// kept, the one with the higher serial, so it never goes back to an older one. Bundle paths come
/// from the app: a fetched list names paths it cannot know are in this build, so a world's key art
/// and its productions' pictures and Tall covers are the shipped list's. Their pins are the newer
/// list's (SPEC-058 rev 10): a pin is an address, not a path, so a fetched list can bring a picture
/// this build never shipped, for a world it does not ship too. Discover's feature and band, a
/// production's own package and music kind (rev 11), and its story (rev 12), are the newer list's.
Catalogue newestCatalogue(Catalogue shipped, Catalogue? kept) {
  if (kept == null || kept.serial <= shipped.serial) return shipped;
  final bundled = {for (final world in shipped.worlds) world.id: world};
  // A world the app ships under an id the fetched one replaces keeps its pictures.
  CatalogueWorld? shippedAs(CatalogueWorld world) => bundled[world.id] ?? world.replaces.map((id) => bundled[id]).nonNulls.firstOrNull;
  CatalogueProduction? shippedProduction(CatalogueWorld world, CatalogueProduction production) =>
      // By id where both have one: a series and the book it is made from may have one title.
      shippedAs(world)?.productions.where((shipped) => shipped.id != null && shipped.id == production.id).firstOrNull ??
      shippedAs(world)?.productions
          .where((shipped) => (shipped.id == null || production.id == null || !shipped.isSeries && !production.isSeries) && shipped.title == production.title)
          .firstOrNull;
  // An episode the app ships, inside its series.
  CatalogueProduction? shippedEpisode(CatalogueWorld world, CatalogueProduction episode) =>
      shippedAs(world)?.productions.expand((production) => production.episodes).where((shipped) => shipped.id == episode.id && shipped.id != null).firstOrNull;
  CatalogueProduction dressed(CatalogueWorld world, CatalogueProduction production, CatalogueProduction? shipped) => CatalogueProduction(
    title: production.title,
    kind: production.kind,
    picture: shipped?.picture,
    tall: shipped?.tall,
    picturePin: production.picturePin,
    tallPin: production.tallPin,
    id: production.id,
    schedule: production.schedule,
    package: production.package,
    music: production.music,
    story: production.story,
    comic: production.comic,
    film: production.film,
    episode: production.episode,
    episodes: List.unmodifiable([for (final episode in production.episodes) dressed(world, episode, shippedEpisode(world, episode))]),
    trailer: production.trailer,
    next: production.next,
  );
  return Catalogue(
    serial: kept.serial,
    feature: kept.feature,
    band: kept.band,
    worlds: List.unmodifiable([
      for (final world in kept.worlds)
        CatalogueWorld(
          id: world.id,
          name: world.name,
          genres: world.genres,
          age: world.age,
          start: world.start,
          logline: world.logline,
          keyArt: shippedAs(world)?.keyArt,
          keyArtPin: world.keyArtPin,
          productions: List.unmodifiable([for (final production in world.productions) dressed(world, production, shippedProduction(world, production))]),
          package: world.package,
          guide: world.guide,
          replaces: world.replaces,
        ),
    ]),
  );
}

/// Available (P9 rule 2): every world whose package is published and that is not installed, under
/// its id or one it replaces.
List<CatalogueWorld> availableWorlds(Iterable<CatalogueWorld> catalogue, Iterable<LibraryWorld> installed) {
  return [
    for (final world in catalogue)
      if (world.installable && !installed.any((installedWorld) => world.covers(installedWorld.id))) world,
  ];
}

/// The list's entry for a world installed under [installedId]: its own, or the one replacing it.
CatalogueWorld? listedFor(Iterable<CatalogueWorld> catalogue, String installedId) =>
    catalogue.where((world) => world.id == installedId).firstOrNull ?? catalogue.where((world) => world.replaces.contains(installedId)).firstOrNull;

/// Whether the list names a newer edition of an installed world (SPEC-058 R-32, P12 rule 2): its
/// fingerprint is not the installed one's, or, for a world installed before fingerprints were kept,
/// its label is not. A list entry that names no edition offers none.
/// The parts the list names that an installed world lacks, in order (SPEC-058 R-51): none for a
/// world whose list entry is a newer edition, which waits for Update instead.
List<CataloguePart> missingParts(CatalogueWorld listed, LibraryWorld installed) {
  final package = listed.package;
  if (package == null || hasUpdate(listed, installed)) return const [];
  final have = {for (final part in installed.parts) part.fingerprint};
  return [
    for (final part in package.parts)
      if (!have.contains(part.fingerprint)) part,
  ];
}

/// The installed production a listed one is: by its id, or by its title in a list from before ids.
LibraryProduction? installedProduction(CatalogueProduction listed, LibraryWorld installed) =>
    installed.productions.where((production) => listed.id != null ? production.id == listed.id : production.title == listed.title).firstOrNull;

/// Whether an installed production lacks what its list entry says it is: a graphic novel installed
/// without its comic. Players before the fix to `installProduction` installed one that way, with
/// nothing to open; it is fetched again as if missing, and replaces itself.
bool incomplete(CatalogueProduction listed, LibraryProduction installed) => listed.comic != null && installed.comic == null;

/// The productions published on their own that an installed world lacks (SPEC-058 R-72, R-83): each
/// arrives as a part does, on its own — an album, or a story this Player plays. One the edition
/// already holds is not missing, unless it came without what makes it what it is ([incomplete]).
List<CatalogueProduction> missingProductions(CatalogueWorld listed, LibraryWorld installed) => [
  for (final production in listed.productions)
    if (production.alone != null && (installedProduction(production, installed) == null || incomplete(production, installedProduction(production, installed)!)))
      production,
];

/// The productions whose own package in the list is not the one installed (R-72, R-83): each is that
/// production's Update, pressed as an edition's is (P12 call 9). A series' are its episodes'.
List<CatalogueProduction> productionUpdates(CatalogueWorld listed, LibraryWorld installed) => [
  for (final production in listed.productions.expand((production) => production.isSeries ? production.episodes : [production]))
    if ((production.pin, installedProduction(production, installed)?.package) case (final pin?, final held?) when pin.fingerprint != held.fingerprint)
      production,
];

bool hasUpdate(CatalogueWorld listed, LibraryWorld installed) {
  final package = listed.package;
  if (package == null || !listed.covers(installed.id)) return false;
  // A world installed under an id this one replaces is always an older edition of it.
  if (listed.id != installed.id) return true;
  if (package.fingerprint != null && installed.fingerprint != null) return package.fingerprint != installed.fingerprint;
  return package.edition != null && package.edition != installed.edition;
}
