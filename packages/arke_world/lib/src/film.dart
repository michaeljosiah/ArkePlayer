import 'dart:convert';

import 'manifest.dart';

/// A film's document (SPEC-058 R-105; P30): its one video, how long it runs, its chapters, where its
/// titles are, its captions, the series it is an episode of, and how far into one of the world's
/// books it goes. The Studio writes it (ArkeStudio contracts `readFilm` is the other reader of the
/// same fixtures).
const filmMediaType = 'application/vnd.arke.film+json';
const filmFormat = 'arke-film';
const filmVersion = 1;

/// The film document versions this Player plays (R-106): Arke's list offers a film only to a Player
/// that can play it, and shows `Update app` otherwise.
const supportedFilmVersions = {filmVersion};

const filmVideoMediaTypes = {'video/mp4'};
const filmCaptionMediaTypes = {'text/vtt'};

const maxFilmChapters = 200;
const maxFilmLength = Duration(hours: 12);
const maxFilmEpisode = 9999;
const maxFilmPeople = 64;

class FilmChapter {
  const FilmChapter({required this.title, required this.start, this.still});
  final String title;
  final Duration start;

  /// A picture of it, an asset id, for the Chapters list.
  final String? still;
}

/// The series an episode belongs to, as its package names it, and its number in it.
class FilmSeries {
  const FilmSeries({required this.id, required this.title, required this.number});
  final String id;
  final String title;
  final int number;
}

/// How far into one of the world's books a film goes (P30 rule 14): watched to its end, it counts as
/// reading through that chapter.
class FilmReach {
  const FilmReach({required this.production, required this.chapter});
  final String production;
  final int chapter;
}

class FilmDocument {
  const FilmDocument({
    required this.video,
    required this.length,
    required this.chapters,
    this.titles,
    this.captions,
    this.captionsLanguage,
    this.series,
    this.reaches,
    this.people = const [],
  });

  /// An asset id: an MP4.
  final String video;
  final Duration length;

  /// In order, the first at the start; none when the film has no chapters.
  final List<FilmChapter> chapters;

  /// Where its titles run (P30 rule 10).
  final ({Duration start, Duration end})? titles;

  /// An asset id: WebVTT.
  final String? captions;
  final String? captionsLanguage;
  final FilmSeries? series;
  final FilmReach? reaches;

  /// Who is in it, by the ids the world's guide knows them by, in the order to show them (P30 rule 7).
  final List<String> people;

  /// Every asset the document names.
  Set<String> get assetIds => {video, ?captions, for (final chapter in chapters) ?chapter.still};
}

sealed class FilmRead {
  const FilmRead();
}

class FilmOk extends FilmRead {
  const FilmOk(this.document);
  final FilmDocument document;
}

class FilmRefused extends FilmRead {
  const FilmRefused(this.refusal, this.reason);
  final WorldRefusal refusal;

  /// For a log, never the screen.
  final String reason;
}

final _slug = RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$');

class _Refuse implements Exception {
  const _Refuse(this.refusal, this.reason);
  final WorldRefusal refusal;
  final String reason;
}

/// Reads a film document against its package's inventory, as strictly as a comic's: an unknown key,
/// a newer version or a required capability is `Made with a newer Arke`; a video, still or captions
/// that are not the package's own of that kind, chapters that do not start at the beginning and run
/// in order inside the film, or titles that end before they start, is not an Arke package. Only
/// `metadata` is ignorable.
FilmRead readFilm(String text, Map<String, WorldAsset> assets) {
  try {
    return FilmOk(_read(text, assets));
  } on _Refuse catch (refused) {
    return FilmRefused(refused.refusal, refused.reason);
  }
}

Never _notAPackage(String reason) => throw _Refuse(WorldRefusal.notAPackage, reason);
Never _newer(String reason) => throw _Refuse(WorldRefusal.newerArke, reason);

Map<String, Object?> _object(Object? value, String what, Set<String> keys) {
  if (value is! Map<String, Object?>) _notAPackage('$what is not an object');
  final unknown = value.keys.where((key) => !keys.contains(key) && key != 'metadata');
  if (unknown.isNotEmpty) _newer('$what keys ${unknown.join(', ')}');
  return value;
}

String _text(Object? value, String what) => value is String && value.trim().isNotEmpty && value.length <= 200 ? value : _notAPackage(what);

String _id(Object? value, String what) => value is String && _slug.hasMatch(value) ? value : _notAPackage(what);

int _number(Object? value, String what, {required int min, required int max}) => value is int && value >= min && value <= max ? value : _notAPackage(what);

FilmDocument _read(String text, Map<String, WorldAsset> assets) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    _notAPackage('the film document is not JSON');
  }
  if (decoded is! Map<String, Object?> || decoded['format'] != filmFormat) _notAPackage('not an $filmFormat');
  final version = decoded['version'];
  if (version is! int) _notAPackage('no version');
  if (version > filmVersion) _newer('film version $version');
  if (version != filmVersion) _notAPackage('film version $version');
  final requires = decoded['requires'] ?? const <Object?>[];
  if (requires is! List<Object?>) _notAPackage('requires is not a list');
  if (requires.isNotEmpty) _newer('requires ${requires.join(', ')}');
  final json = _object(decoded, 'the film document', {
    'format',
    'version',
    'requires',
    'video',
    'durationMs',
    'chapters',
    'titles',
    'captions',
    'series',
    'reaches',
    'people',
  });

  String asset(Object? value, Set<String> mediaTypes, String what) {
    final id = _id(value, what);
    final found = assets[id];
    if (found == null || !mediaTypes.contains(found.mediaType)) _notAPackage(what);
    return id;
  }

  final longest = maxFilmLength.inMilliseconds;
  final video = asset(json['video'], filmVideoMediaTypes, 'video');
  final length = _number(json['durationMs'], 'durationMs', min: 1, max: longest);

  final rawChapters = json['chapters'];
  if (rawChapters is! List<Object?> || rawChapters.length > maxFilmChapters) _notAPackage('chapters');
  final chapters = <FilmChapter>[];
  var before = -1;
  for (final (index, raw) in rawChapters.indexed) {
    final c = _object(raw, 'a chapter', {'title', 'startMs', 'still'});
    final title = _text(c['title'], 'chapter ${index + 1} title');
    final start = _number(c['startMs'], 'chapter ${index + 1} start', min: 0, max: longest);
    if ((index == 0 && start != 0) || start <= before || start >= length) _notAPackage('chapter ${index + 1} start');
    before = start;
    chapters.add(
      FilmChapter(
        title: title,
        start: Duration(milliseconds: start),
        still: c['still'] == null ? null : asset(c['still'], pictureMediaTypes, 'chapter ${index + 1} still'),
      ),
    );
  }

  ({Duration start, Duration end})? titles;
  if (json['titles'] != null) {
    final t = _object(json['titles'], 'the titles', {'startMs', 'endMs'});
    final start = _number(t['startMs'], 'titles start', min: 0, max: longest);
    final end = _number(t['endMs'], 'titles end', min: 0, max: longest);
    if (start >= end || end > length) _notAPackage('titles');
    titles = (start: Duration(milliseconds: start), end: Duration(milliseconds: end));
  }

  String? captions;
  String? captionsLanguage;
  if (json['captions'] != null) {
    final c = _object(json['captions'], 'the captions', {'file', 'language'});
    captions = asset(c['file'], filmCaptionMediaTypes, 'captions');
    final language = c['language'];
    if (language is! String || language.length < 2 || language.length > 35) _notAPackage('captions language');
    captionsLanguage = language;
  }

  FilmSeries? series;
  if (json['series'] != null) {
    final s = _object(json['series'], 'the series', {'id', 'title', 'number'});
    series = FilmSeries(
      id: _id(s['id'], 'series id'),
      title: _text(s['title'], 'series title'),
      number: _number(s['number'], 'series number', min: 1, max: maxFilmEpisode),
    );
  }

  FilmReach? reaches;
  if (json['reaches'] != null) {
    final r = _object(json['reaches'], 'reaches', {'production', 'chapter'});
    reaches = FilmReach(production: _id(r['production'], 'reaches production'), chapter: _number(r['chapter'], 'reaches chapter', min: 1, max: 9999));
  }

  final people = json['people'] ?? const <Object?>[];
  if (people is! List<Object?> || people.length > maxFilmPeople) _notAPackage('people');

  return FilmDocument(
    video: video,
    length: Duration(milliseconds: length),
    chapters: List.unmodifiable(chapters),
    titles: titles,
    captions: captions,
    captionsLanguage: captionsLanguage,
    series: series,
    reaches: reaches,
    people: List.unmodifiable([for (final id in people) _id(id, 'people')]),
  );
}
