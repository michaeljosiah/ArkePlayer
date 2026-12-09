import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:arke_library/arke_library.dart';
import 'package:arke_media/arke_media.dart';
import 'package:arke_publication/arke_publication.dart';
import 'package:crypto/crypto.dart';

import 'catalogue.dart';
import 'listening.dart';
import 'manifest.dart';
import 'package.dart';

/// Where an install is (P9 rule 4): the download, then the check of every file.
sealed class InstallStep {
  const InstallStep();
}

class Downloading extends InstallStep {
  const Downloading(this.received, this.total);
  final int received;
  final int total;
}

/// A package added from a file being copied into the Player's own storage (P2d).
class Copying extends InstallStep {
  const Copying(this.copied, this.total);
  final int copied;
  final int total;
}

class Checking extends InstallStep {
  const Checking(this.checked, this.total);
  final int checked;
  final int total;
}

/// Why a world was not installed, in the one clause the sheet shows (P9 rule 5). Nothing partial
/// is kept after any of them.
sealed class InstallRefusal implements Exception {
  const InstallRefusal();
  String get clause;

  @override
  String toString() => clause;
}

class NoConnection extends InstallRefusal {
  const NoConnection();
  @override
  String get clause => 'No connection';
}

class DownloadStopped extends InstallRefusal {
  const DownloadStopped();
  @override
  String get clause => 'Download stopped';
}

class NeedsSpace extends InstallRefusal {
  const NeedsSpace(this.needed, this.free);
  final int needed;
  final int free;
  @override
  String get clause => 'Needs ${formatBytes(needed)} · ${formatBytes(free)} free';
}

class FilesDoNotMatch extends InstallRefusal {
  const FilesDoNotMatch(this.count);
  final int count;
  @override
  String get clause => count == 1 ? '1 file does not match' : '$count files do not match';
}

class NotAPackage extends InstallRefusal {
  const NotAPackage();
  @override
  String get clause => 'Not an Arke package';
}

class NewerArke extends InstallRefusal {
  const NewerArke();
  @override
  String get clause => 'Made with a newer Arke';
}

/// The person pressed Cancel: not a refusal, so no sheet.
class InstallCancelled extends InstallRefusal {
  const InstallCancelled();
  @override
  String get clause => '';
}

/// Cancel for one install. What has come is deleted (P9 rule 4).
class InstallCancel {
  bool _cancelled = false;
  final _listeners = <void Function()>[];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final listener in _listeners) {
      listener();
    }
  }

  void _whenCancelled(void Function() listener) => _listeners.add(listener);

  void _check() {
    if (_cancelled) throw const InstallCancelled();
  }
}

/// A production checked on its own and not yet in the library: its files are in [content].
typedef _Made = ({LibraryProduction production, List<LibraryItem> items, Directory content});

class _DigestSink implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

/// Installs a world from Available (P9), in the order the rules bind:
///
/// 1. Check the space before the first byte. The download and what it unpacks to are both on the
///    phone until the download is deleted, so twice the package is needed.
/// 2. Download into a staging folder beside the installed worlds, hashing as it comes. Its length
///    and SHA-256 must be the catalogue's, which the app was built with.
/// 3. Read the package's directory and manifest ([readWorldPackage]) and refuse what is not a
///    world package, or one made with a newer Arke.
/// 4. Extract each file and check it against the manifest, as a package from a file is (P2 rule 6).
///    Nothing plays before every file matches.
/// 5. Read the book and the narration as an added file is read, then move the folder into place
///    and name the world and its items in one write of the library's index.
///
/// Every refusal, and Cancel, deletes the staging folder; a crash leaves one the library clears on
/// its next load.
class WorldInstaller {
  WorldInstaller({required this.store, required this.freeBytes, HttpClient Function()? httpClient, this.idle = const Duration(seconds: 60)})
    : _httpClient = httpClient ?? HttpClient.new;

  final LibraryStore store;
  final Future<int?> Function(String path) freeBytes;
  final HttpClient Function() _httpClient;

  /// A download that receives nothing for this long has stopped.
  final Duration idle;

  /// Space kept free beyond the world, as for an added file.
  static const reserve = 64 * 1000 * 1000;

  /// Progress is reported at most this often while downloading or copying.
  static const _progressStep = 256 * 1024;

  Future<void> _joining = Future.value();

  /// What has been checked joins the library one at a time, and reads it as it then is. A download
  /// takes minutes, and a film, its world and a part may all be on their way at once: one that wrote
  /// from the library it saw before it began would undo whatever came meanwhile, places included.
  Future<T> _join<T>(Future<T> Function() task) {
    final result = _joining.then((_) => task());
    _joining = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  LibraryWorld? _held(String id) => store.worlds.where((world) => world.id == id).firstOrNull;

  /// Adds a checked world, in place of what is there of it, with the productions published on their own
  /// that it does not hold (R-72): its films among them, which nothing else would bring back.
  Future<LibraryWorld> _joinWorld(LibraryWorld world, List<LibraryItem> items, Directory content) => _join(() async {
    final (next, carried) = await _carry(world, items, content);
    await store.addWorld(next, carried, content);
    return next;
  });

  /// Adds productions checked on their own to their world as it now is; with none of the world here, a
  /// container of its own (R-107).
  Future<LibraryWorld> _joinProductions(CatalogueWorld listed, List<_Made> made, Directory staging, InstallCancel control) => _join(() async {
    control._check();
    var world = store.worlds.where((existing) => listed.covers(existing.id)).firstOrNull;
    if (world == null) {
      // A film comes before its world; anything else was of a world removed while it downloaded.
      if (listed.package != null && made.any((one) => one.production.film == null)) throw const InstallCancelled();
      return _joinContainer(listed, made, staging);
    }
    for (final (:production, :items, :content) in made) {
      final earlier = world!.productions.where((existing) => existing.id == production.id).firstOrNull;
      // Pressed twice, or fetched by two checks: it is already here, whole.
      if (earlier?.package?.fingerprint == production.package!.fingerprint &&
          (earlier!.comic == null) == (production.comic == null) &&
          (earlier.film == null) == (production.film == null)) {
        continue;
      }
      world = world.copyWith(
        productions: [for (final existing in world.productions) existing.id == production.id ? production : existing, if (earlier == null) production],
        byteLength: world.byteLength - (earlier?.package?.byteLength ?? 0) + production.package!.byteLength,
      );
      await store.addProduction(world, production, items, content);
    }
    return world!;
  });

  /// Installs a world from Available (P9): download, check, and add at once.
  Future<LibraryWorld> install(CatalogueWorld world, {void Function(InstallStep step)? onStep, InstallCancel? cancel}) async {
    final package = world.package;
    if (!world.installable) throw const NotAPackage();
    // What came alone before its world (R-107) is not the world: this still brings it.
    final here = _held(world.id);
    if (here != null && !(here.withoutEdition && package != null)) return here;
    final control = cancel ?? InstallCancel();
    // The edition, every part since it and every production published on its own, a story this Player
    // plays among them: the world is installed when all of them are (R-50, R-72, R-83).
    final needed = await _checkSpace(world.downloadBytes);
    final staging = await store.stageWorld();
    try {
      if (package == null) {
        final alone = [
          for (final production in world.productions)
            if (production.alone != null) production,
        ];
        return await _joinProductions(world, await _stageProductions(world.id, alone, staging, onStep, control), staging, control);
      }
      final zip = '${staging.path}${Platform.pathSeparator}package.zip';
      await _download(package, zip, onStep, control);
      control._check();
      final prepared = await _prepare(zip, staging, needed, onStep, control);
      if (prepared.manifest.id != world.id) throw const NotAPackage();
      final alone = [
        for (final production in world.productions)
          if (production.alone != null && (here == null || installedProduction(production, here) == null)) production,
      ];
      final whole = await _withProductions(await _withParts(prepared, package.parts, onStep, control), alone, onStep, control);
      control._check();
      return await _joinWorld(whole.world, whole.items, whole.content);
    } on FileSystemException catch (error) {
      throw await _full(error, needed);
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
  }

  /// A first standalone production creates a local world container, not a fabricated edition. Every one
  /// of [made] is checked before this container becomes visible in the library.
  Future<LibraryWorld> _joinContainer(CatalogueWorld listed, List<_Made> made, Directory staging) async {
    final separator = Platform.pathSeparator;
    final content = Directory('${staging.path}${separator}world');
    for (final (:production, items: _, content: checked) in made) {
      final to = Directory('${content.path}${separator}_productions$separator${production.id}');
      await to.parent.create(recursive: true);
      await checked.rename(to.path);
    }
    // Keep a checked cover independently of a production's folder, which a later update replaces.
    final picture = made.map((one) => one.production.picture).whereType<String>().firstOrNull;
    String? keyArt;
    var coverBytes = 0;
    if (picture != null) {
      final relative = picture.substring('worlds/${listed.id}/'.length);
      final cover = await File('${content.path}/${relative.replaceAll('/', separator)}').copy('${content.path}/_cover');
      coverBytes = await cover.length();
      keyArt = 'worlds/${listed.id}/_cover';
    }
    final installed = LibraryWorld(
      id: listed.id,
      edition: '',
      name: listed.name,
      logline: listed.logline,
      keyArt: keyArt,
      byteLength: made.fold(coverBytes, (sum, one) => sum + one.production.package!.byteLength),
      installedAt: DateTime.now().toUtc(),
      productions: List.unmodifiable([for (final one in made) one.production]),
    );
    await store.addWorld(installed, [for (final one in made) ...one.items], content);
    return installed;
  }

  /// Adds a part to an installed world (SPEC-058 R-51): its pin's length and SHA-256, every file
  /// checked, then the part beside what is there in one write, so nothing being played changes and
  /// nothing is ever half-added. A part already installed changes nothing. [from] is the part
  /// already fetched by [fetchPart], so nothing is downloaded again.
  Future<LibraryWorld> installPart(
    CatalogueWorld world,
    CataloguePart pin, {
    void Function(InstallStep step)? onStep,
    InstallCancel? cancel,
    File? from,
  }) async {
    final installed = store.worlds.where((existing) => existing.id == world.id).firstOrNull;
    if (installed == null) throw const NotAPackage();
    if (installed.parts.any((part) => part.fingerprint == pin.fingerprint)) return installed;
    final control = cancel ?? InstallCancel();
    final needed = await _checkSpace(pin.byteLength);
    final staging = await store.stageWorld();
    try {
      final zip = '${staging.path}${Platform.pathSeparator}part.zip';
      if (from != null && await from.exists() && await from.length() == pin.byteLength) {
        await from.copy(zip);
        if ((await sha256.bind(File(zip).openRead()).first).toString() != pin.sha256) throw const FilesDoNotMatch(1);
      } else {
        await _download(pin, zip, onStep, control);
      }
      control._check();
      final content = Directory('${staging.path}${Platform.pathSeparator}world');
      final manifest = await _check(zip, content, onStep, control);
      return await _join(() async {
        control._check();
        // The world as it now is, not as it was before the download.
        final now = _held(world.id);
        if (now == null) throw const InstallCancelled();
        if (now.parts.any((part) => part.fingerprint == pin.fingerprint)) return now;
        final released = await installedListening(store, now, manifest.productions.single.id);
        final (next, part, changed) = await _describePart(
          manifest,
          content,
          now,
          {for (final item in store.items) item.id: item},
          [for (final source in released) source.document],
          DateTime.now().toUtc(),
        );
        if (part.fingerprint != pin.fingerprint) throw const FilesDoNotMatch(1);
        await store.addPart(next, part, changed, content);
        return next;
      });
    } on FileSystemException catch (error) {
      throw await _full(error, needed);
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
  }

  /// Adds a production published on its own to an installed world (SPEC-058 R-72, R-83), or brings it
  /// to the package its list entry now pins (its Update): the pin's length and SHA-256, every file
  /// checked, then the production beside the edition in one write. A production already installed
  /// from the same package changes nothing. [beforeSwap] is awaited before an earlier package gives
  /// way, so a caller can wait for it to stop playing. [from] is the package already on the phone,
  /// checked against the pin as a part fetched ahead is, so nothing is downloaded again. A story is
  /// installed so only when this Player plays its version (R-82).
  Future<LibraryWorld> installProduction(
    CatalogueWorld world,
    CatalogueProduction listed, {
    void Function(InstallStep step)? onStep,
    InstallCancel? cancel,
    Future<void> Function()? beforeSwap,
    File? from,
  }) async {
    final pin = listed.pin;
    final installed = store.worlds.where((existing) => world.covers(existing.id)).firstOrNull;
    if (pin == null) throw const NotAPackage();
    // A film comes alone before anything else of its world (R-107), whose page still offers Start;
    // everything else joins a world that is here.
    if (installed == null && listed.film == null) throw const NotAPackage();
    // A world held under an id this one replaces is brought to it first: a package is of one world.
    if (installed != null && installed.id != world.id) throw const NotAPackage();
    final present = installed == null ? null : installedProduction(listed, installed);
    if (present?.package?.fingerprint case final held? when held == pin.fingerprint && !incomplete(listed, present!)) return installed!;
    final control = cancel ?? InstallCancel();
    final needed = await _checkSpace(pin.byteLength);
    final staging = await store.stageWorld();
    try {
      final zip = '${staging.path}${Platform.pathSeparator}production.zip';
      if (from != null && await from.exists() && await from.length() == pin.byteLength) {
        await from.copy(zip);
        if ((await sha256.bind(File(zip).openRead()).first).toString() != pin.sha256) throw const FilesDoNotMatch(1);
      } else {
        await _download(pin, zip, onStep, control);
      }
      control._check();
      final content = Directory('${staging.path}${Platform.pathSeparator}production');
      final (production, items) = await _describeProduction(zip, content, world.id, listed, onStep, control);
      if (production.package!.fingerprint != pin.fingerprint) throw const FilesDoNotMatch(1);
      if (_held(world.id)?.productions.any((existing) => existing.id == production.id) ?? false) await beforeSwap?.call();
      return await _joinProductions(world, [(production: production, items: items, content: content)], staging, control);
    } on FileSystemException catch (error) {
      throw await _full(error, needed);
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
  }

  /// Downloads and checks each production a world's list entry pins on its own, after a checked
  /// edition, into the edition's folder at `_productions/<id>`, so they join the library with it in
  /// one write (R-72).
  Future<PreparedWorld> _withProductions(
    PreparedWorld prepared,
    List<CatalogueProduction> listed,
    void Function(InstallStep step)? onStep,
    InstallCancel control,
  ) async {
    var world = prepared.world;
    final items = [...prepared.items];
    final missing = [
      for (final production in listed)
        if (installedProduction(production, world) == null) production,
    ];
    for (final (production: added, items: addedItems, content: checked) in await _stageProductions(world.id, missing, prepared.staging, onStep, control)) {
      final to = Directory('${prepared.content.path}${Platform.pathSeparator}_productions${Platform.pathSeparator}${added.id}');
      await to.parent.create(recursive: true);
      await checked.rename(to.path);
      world = world.copyWith(productions: [...world.productions, added], byteLength: world.byteLength + added.package!.byteLength);
      items.addAll(addedItems);
    }
    return PreparedWorld(
      manifest: prepared.manifest,
      world: world,
      items: List.unmodifiable(items),
      content: prepared.content,
      staging: prepared.staging,
      installed: prepared.installed,
    );
  }

  /// Downloads and checks productions published on their own, each into a folder of its own in
  /// [staging]. A film is never among a world's: only Get brings one (R-107).
  Future<List<_Made>> _stageProductions(
    String worldId,
    List<CatalogueProduction> listed,
    Directory staging,
    void Function(InstallStep step)? onStep,
    InstallCancel control,
  ) async {
    final made = <_Made>[];
    for (final production in listed) {
      control._check();
      final zip = '${staging.path}${Platform.pathSeparator}production.zip';
      await _download(production.pin!, zip, onStep, control);
      control._check();
      final content = Directory('${staging.path}${Platform.pathSeparator}production-${made.length}');
      final (added, items) = await _describeProduction(zip, content, worldId, production, onStep, control);
      if (added.package!.fingerprint != production.pin!.fingerprint) throw const FilesDoNotMatch(1);
      made.add((production: added, items: items, content: content));
    }
    return made;
  }

  /// Carries the productions an installed world has on their own into its new edition (R-72): a
  /// production published alone is not in the edition, so it would go with the old edition's folder.
  /// Its folder moves across, once the old edition has stopped playing, and its items keep their
  /// places as the edition's do.
  Future<(LibraryWorld, List<LibraryItem>)> _carry(LibraryWorld world, List<LibraryItem> items, Directory content) async {
    final carried = [
      for (final production in _held(world.id)?.productions ?? const <LibraryProduction>[])
        if (production.package != null && !world.productions.any((existing) => existing.id == production.id)) production,
    ];
    if (carried.isEmpty) return (world, items);
    for (final production in carried) {
      final from = Directory(store.resolve(production.package!.folder));
      final to = Directory('${content.path}${Platform.pathSeparator}_productions${Platform.pathSeparator}${production.id}');
      await to.parent.create(recursive: true);
      if (await from.exists()) await from.rename(to.path);
    }
    final ids = {for (final production in carried) ...production.itemIds};
    return (
      world.copyWith(
        productions: [...world.productions, ...carried],
        byteLength: world.byteLength + carried.fold<int>(0, (sum, production) => sum + production.package!.byteLength),
      ),
      List<LibraryItem>.unmodifiable([...items, ...store.items.where((item) => ids.contains(item.id))]),
    );
  }

  /// Checks a production package downloaded to [zip] into [content] and describes it (R-68): it is
  /// a production published alone, of the world it is listed under, holding the production its list
  /// entry names; its files are named under `worlds/<world>/_productions/<production>`, where the
  /// caller moves [content].
  Future<(LibraryProduction, List<LibraryItem>)> _describeProduction(
    String zip,
    Directory content,
    String worldId,
    CatalogueProduction listed,
    void Function(InstallStep step)? onStep,
    InstallCancel control,
  ) async {
    final manifest = await _check(zip, content, onStep, control);
    final production = manifest.productions.single;
    if (!manifest.alone || manifest.id != worldId || (listed.id != null && production.id != listed.id)) throw const NotAPackage();
    // A story is never listed as a production's `package` (SPEC-058 R-82), so one there is a mistake in
    // the list: it is refused, as it was before schema 6, rather than installed under the wrong key.
    // Nor is what its `story` pins anything but a story.
    if ((production.story != null) != (listed.package == null && listed.film == null && listed.story != null)) throw const NotAPackage();
    // And a comic only ever under its own `comic` (SPEC-064 R-51; P20 call 28).
    if ((production.comic != null) != (listed.package == null && listed.film == null && listed.comic != null)) throw const NotAPackage();
    // And a film only ever under its own `film` (R-106).
    if ((production.film != null) != (listed.film != null)) throw const NotAPackage();
    final folder = 'worlds/$worldId/_productions/${production.id}';
    final (described, items) = await _describe(manifest, content, under: folder);
    final bytes = manifest.assets.values.fold(0, (sum, asset) => sum + asset.byteLength);
    return (
      LibraryProduction(
        id: production.id,
        title: production.title,
        author: production.author,
        picture: described.productions.single.picture,
        book: described.productions.single.book,
        narration: described.productions.single.narration,
        music: described.productions.single.music,
        story: described.productions.single.story,
        // Without it a graphic novel published alone arrived as a production with nothing to open: its
        // page showed the title over its first page and nothing else (2026-10-30, The Ledger of Nights,
        // drawn, on the owner's Fold).
        comic: described.productions.single.comic,
        film: described.productions.single.film,
        package: LibraryProductionPackage(
          edition: manifest.edition,
          fingerprint: editionFingerprint(manifest),
          byteLength: bytes,
          installedAt: DateTime.now().toUtc(),
          folder: folder,
        ),
      ),
      items,
    );
  }

  /// Fetches a part to [to] with its pin's length and SHA-256 checked, and adds nothing: the daily
  /// check in the background fetches while the app may be writing the library, so the part waits
  /// there until the app adds it ([installPart] with `from`).
  Future<void> fetchPart(CataloguePart pin, File to, {InstallCancel? cancel}) async {
    await _checkSpace(pin.byteLength);
    await to.parent.create(recursive: true);
    final partial = File('${to.path}.part');
    try {
      await _download(pin, partial.path, null, cancel ?? InstallCancel());
      await partial.rename(to.path);
    } finally {
      if (await partial.exists()) await partial.delete();
    }
  }

  /// Downloads and checks each part after a checked edition, into the edition's folder, so the
  /// edition and its parts join the library in one write (R-50).
  Future<PreparedWorld> _withParts(PreparedWorld prepared, List<CataloguePart> parts, void Function(InstallStep step)? onStep, InstallCancel control) async {
    if (parts.isEmpty) return prepared;
    var world = prepared.world;
    final items = {for (final item in prepared.items) item.id: item};
    final released = <String, List<ListeningDocument>>{
      for (final MapEntry(:key, :value) in prepared.manifest.listening.entries) key: [value],
    };
    for (final pin in parts) {
      final zip = '${prepared.staging.path}${Platform.pathSeparator}part.zip';
      await _download(pin, zip, onStep, control);
      control._check();
      final content = Directory('${prepared.content.path}${Platform.pathSeparator}_parts${Platform.pathSeparator}${world.parts.length + 1}');
      final manifest = await _check(zip, content, onStep, control);
      final production = manifest.productions.single.id;
      final (next, part, changed) = await _describePart(manifest, content, world, items, released[production] ?? const [], world.installedAt);
      if (part.fingerprint != pin.fingerprint) throw const FilesDoNotMatch(1);
      world = next;
      for (final item in changed) {
        items[item.id] = item;
      }
      if (manifest.listening[production] case final document?) released[production] = [...?released[production], document];
    }
    return PreparedWorld(
      manifest: prepared.manifest,
      world: world,
      items: List.unmodifiable(items.values),
      content: prepared.content,
      staging: prepared.staging,
      installed: prepared.installed,
    );
  }

  /// Brings an installed world to the edition its list entry names (SPEC-058 R-33, Player P12): the
  /// download and check of an install, then the Replace of a package added from a file (P10 rule 3),
  /// places kept by chapter. The installed edition stays and plays until the new one is checked in
  /// full; [beforeSwap] is awaited before it gives way, so a caller can wait for its world to stop
  /// playing. A package that turns out to be the installed edition changes nothing.
  Future<LibraryWorld> update(
    CatalogueWorld world, {
    void Function(InstallStep step)? onStep,
    InstallCancel? cancel,
    Future<void> Function()? beforeSwap,
  }) async {
    final package = world.package;
    if (package == null) throw const NotAPackage();
    final replaced = [
      for (final installed in store.worlds)
        if (installed.id != world.id && world.replaces.contains(installed.id)) installed.id,
    ];
    if (!store.worlds.any((installed) => installed.id == world.id)) {
      // Under an id this world replaces (SPEC-058 R-30): installed anew beside it, then the old one
      // goes. Its places do not carry across ids; everything else is as a first install.
      final added = await install(world, onStep: onStep, cancel: cancel);
      if (replaced.isNotEmpty) {
        await beforeSwap?.call();
        for (final id in replaced) {
          await store.removeWorld(id);
        }
      }
      return added;
    }
    final control = cancel ?? InstallCancel();
    final needed = await _checkSpace(package.byteLength);
    final staging = await store.stageWorld();
    try {
      final zip = '${staging.path}${Platform.pathSeparator}package.zip';
      await _download(package, zip, onStep, control);
      control._check();
      final prepared = await _prepare(zip, staging, needed, onStep, control);
      if (prepared.manifest.id != world.id) throw const NotAPackage();
      if (prepared.sameEdition) return prepared.installed!;
      // A new edition holds every chapter released, so the installed parts fall away with the old
      // edition's folder (R-55); parts listed after it come with it.
      final withParts = await _withParts(prepared, package.parts, onStep, control);
      await beforeSwap?.call();
      control._check();
      return await _joinWorld(withParts.world, withParts.items, withParts.content);
    } on FileSystemException catch (error) {
      throw await _full(error, needed);
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
  }

  /// A world's guide being fetched, so a page opened twice fetches it once.
  final _fetching = <String, Future<LibraryGuide>>{};

  /// Fetches a world's guide alone (SPEC-059 R-10, R-18) as a world is installed: its pin's length
  /// and SHA-256, then every file checked, then kept under `guides/` for reading offline. A guide
  /// already kept under the same pin is not fetched again, nor one already being fetched: a second
  /// fetch would replace the folder the first was read from.
  Future<LibraryGuide> fetchGuide(CatalogueWorld world, {InstallCancel? cancel}) =>
      // A block, not an arrow: an arrow would hand whenComplete the removed fetch to wait on, which
      // is the one completing.
      _fetching[world.id] ??= _fetchGuide(world, cancel).whenComplete(() {
        _fetching.remove(world.id);
      });

  Future<LibraryGuide> _fetchGuide(CatalogueWorld world, InstallCancel? cancel) async {
    final pin = world.guide;
    if (pin == null) throw const NotAPackage();
    for (final kept in store.guides) {
      if (kept.worldId == world.id && kept.sha256 == pin.sha256) return kept;
    }
    final control = cancel ?? InstallCancel();
    final needed = await _checkSpace(pin.byteLength);
    final staging = await store.stageGuide();
    try {
      final zip = '${staging.path}${Platform.pathSeparator}package.zip';
      await _download(pin, zip, null, control);
      control._check();
      final prepared = await _prepare(zip, staging, needed, null, control);
      final manifest = prepared.manifest;
      if (manifest.id != world.id || !manifest.isGuideAlone || manifest.guide == null) throw const NotAPackage();
      final guide = LibraryGuide(
        worldId: world.id,
        edition: manifest.edition,
        sha256: pin.sha256,
        guide: 'guides/${world.id}/${manifest.assets[manifest.guide]!.path}',
        fetchedAt: DateTime.now().toUtc(),
      );
      await store.addGuide(guide, prepared.content);
      return guide;
    } on FileSystemException catch (error) {
      throw await _full(error, needed);
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
    }
  }

  /// Fetches a film's trailer (Player P30 rule 5), checked against its pin, and keeps it beside the
  /// library for the next time. One is kept: a trailer is watched before a film, not collected.
  Future<File> fetchTrailer(CatalogueTrailer pin, {InstallCancel? cancel}) async {
    final folder = Directory('${store.root.parent.path}${Platform.pathSeparator}trailers');
    final file = File('${folder.path}${Platform.pathSeparator}${pin.sha256}.mp4');
    if (await file.exists() && await file.length() == pin.byteLength) return file;
    await _checkSpace(pin.byteLength);
    if (await folder.exists()) await folder.delete(recursive: true);
    await folder.create(recursive: true);
    final partial = File('${file.path}.part');
    try {
      await _download(pin, partial.path, null, cancel ?? InstallCancel());
      return await partial.rename(file.path);
    } finally {
      if (await partial.exists()) await partial.delete();
    }
  }

  /// Copies a world package a person added from a file (Player P2c) into staging and checks it in
  /// full (P2d), stopping before it joins the library: the caller shows Ready (P2e), Replace
  /// (P10a) or Already in Library (P10b), then [commit]s or [discard]s.
  Future<PreparedWorld> prepareFile({
    required int size,
    required Stream<List<int>> Function() open,
    void Function(InstallStep step)? onStep,
    InstallCancel? cancel,
  }) async {
    final control = cancel ?? InstallCancel();
    final needed = await _checkSpace(size);
    final staging = await store.stageWorld();
    try {
      final zip = '${staging.path}${Platform.pathSeparator}package.zip';
      final file = await File(zip).open(mode: FileMode.write);
      try {
        var copied = 0;
        var reported = 0;
        onStep?.call(Copying(0, size));
        await for (final chunk in open()) {
          control._check();
          copied += chunk.length;
          await file.writeFrom(chunk);
          if (copied - reported >= _progressStep) {
            reported = copied;
            onStep?.call(Copying(copied, size));
          }
        }
      } finally {
        await file.close();
      }
      control._check();
      return await _prepare(zip, staging, needed, onStep, control);
    } on FileSystemException catch (error) {
      if (await staging.exists()) await staging.delete(recursive: true);
      throw await _full(error, needed);
    } on Object {
      if (await staging.exists()) await staging.delete(recursive: true);
      rethrow;
    }
  }

  /// Adds a checked world to the library in one write, replacing an installed edition of it and
  /// keeping its places (P10 rule 3).
  Future<LibraryWorld> commit(PreparedWorld prepared) async {
    try {
      return await _joinWorld(prepared.world, prepared.items, prepared.content);
    } finally {
      if (await prepared.staging.exists()) await prepared.staging.delete(recursive: true);
    }
  }

  /// Deletes a checked world that was not added: closing Ready, or Cancel.
  Future<void> discard(PreparedWorld prepared) async {
    if (await prepared.staging.exists()) await prepared.staging.delete(recursive: true);
  }

  Future<int> _checkSpace(int packageBytes) async {
    // The package and what it unpacks to are both on the phone until the package is deleted.
    final needed = packageBytes * 2;
    final free = await freeBytes(store.root.parent.path);
    if (free != null && needed + reserve > free) throw NeedsSpace(needed, free);
    return needed;
  }

  /// ENOSPC (28) or ERROR_DISK_FULL (112): the space ran out after it was checked.
  Future<Object> _full(FileSystemException error, int needed) async {
    final code = error.osError?.errorCode;
    if (code == 28 || code == 112) return NeedsSpace(needed, await freeBytes(store.root.parent.path) ?? 0);
    return error;
  }

  Future<PreparedWorld> _prepare(String zip, Directory staging, int needed, void Function(InstallStep step)? onStep, InstallCancel control) async {
    final content = Directory('${staging.path}${Platform.pathSeparator}world');
    final manifest = await _check(zip, content, onStep, control);
    // A part is never a world of its own: it is added to its edition (R-46). Nor is a production
    // published alone (R-68): it lands beside its world's edition, never in its place.
    if (manifest.part != null || manifest.alone) throw const NotAPackage();
    final (world, items) = await _describe(manifest, content);
    control._check();
    final installed = store.worlds.where((existing) => existing.id == world.id).firstOrNull;
    return PreparedWorld(manifest: manifest, world: world, items: items, content: content, staging: staging, installed: installed);
  }

  /// Reads a downloaded package, extracts every file into [content] checked against its manifest,
  /// and keeps the manifest beside them, so a player can read a listening document against it.
  Future<WorldManifest> _check(String zip, Directory content, void Function(InstallStep step)? onStep, InstallCancel control) async {
    final separator = Platform.pathSeparator;
    final WorldManifest manifest;
    try {
      manifest = await Isolate.run(() => readWorldPackage(zip));
    } on WorldPackageRefused catch (refused) {
      throw refused.refusal == WorldRefusal.newerArke ? const NewerArke() : const NotAPackage();
    }

    final total = manifest.assets.length;
    var checked = 0;
    var failed = 0;
    onStep?.call(Checking(0, total));
    for (final asset in manifest.assets.values) {
      control._check();
      final to = '${content.path}$separator${asset.path.replaceAll('/', separator)}';
      if (await Isolate.run(() => extractAsset(zip, asset, to)) != AssetCheck.matches) failed++;
      onStep?.call(Checking(++checked, total));
    }
    if (failed > 0) throw FilesDoNotMatch(failed);
    await File(zip).delete();
    // The manifest goes with the world, so a player can read a listening document against it.
    await File('${content.path}$separator$worldManifestFile').writeAsString(jsonEncode(manifest.toJson()), flush: true);
    return manifest;
  }

  /// What a part adds to [world] (R-46, R-50): it must follow the installed edition, come next in
  /// order and bring chapters the world does not have, after the last released. Its chapters join
  /// the production's narration back to back; its book is read after the edition's. A narration
  /// that was finished moves to the first new chapter, so Continue offers it (P15g).
  Future<(LibraryWorld, LibraryPart, List<LibraryItem>)> _describePart(
    WorldManifest manifest,
    Directory content,
    LibraryWorld world,
    Map<String, LibraryItem> items,
    List<ListeningDocument> released,
    DateTime now,
  ) async {
    final part = manifest.part;
    if (part == null || manifest.id != world.id) throw const NotAPackage();
    if (world.fingerprint == null || part.fingerprint != world.fingerprint || part.number != world.parts.length + 1) throw const NotAPackage();
    final production = manifest.productions.single;
    final target = world.productions.where((existing) => existing.id == production.id).firstOrNull;
    if (target == null) throw const NotAPackage();
    final folder = 'worlds/${world.id}/_parts/${part.number}';
    String stored(WorldAsset asset) => '$folder/${asset.path}';
    final changed = <LibraryItem>[];
    var next = target;

    final document = manifest.listening[production.id];
    if (document != null) {
      final ids = {for (final earlier in released) ...earlier.chapters.map((chapter) => chapter.id)};
      final last = released.expand((earlier) => earlier.chapters).fold(0, (most, chapter) => chapter.order > most ? chapter.order : most);
      if (document.chapters.any((chapter) => ids.contains(chapter.id) || chapter.order <= last)) throw const NotAPackage();
      final id = '${world.id}.${production.id}.listening';
      final bytes = {production.listening!, ...document.assetIds}.fold(0, (sum, assetId) => sum + manifest.assets[assetId]!.byteLength);
      final before = items[id];
      final offset = before?.duration ?? Duration.zero;
      final added = [for (final (i, chapter) in document.chapters.indexed) Chapter(title: chapter.title, start: offset + document.starts[i], id: chapter.id)];
      if (before == null) {
        changed.add(
          LibraryItem(
            id: id,
            format: FileFormat.listening,
            title: production.title,
            author: production.author,
            duration: document.duration,
            byteLength: bytes,
            addedAt: now,
            file: stored(manifest.assets[production.listening]!),
            cover: target.picture ?? world.keyArt,
            chapters: added,
            worldId: world.id,
          ),
        );
        next = next.copyWith(narration: id);
      } else {
        final duration = offset + document.duration;
        final finished = before.finished || (before.place?.progress ?? 0) >= 0.999;
        changed.add(
          before.copyWith(
            chapters: [...before.chapters, ...added],
            duration: duration,
            byteLength: before.byteLength + bytes,
            finished: finished ? false : null,
            place: finished
                ? Place(
                    locator: document.chapters.first.id,
                    position: Duration.zero,
                    progress: duration.inMilliseconds == 0 ? 0 : offset.inMilliseconds / duration.inMilliseconds,
                    updatedAt: now,
                  )
                : null,
          ),
        );
      }
    }

    if (production.book != null) {
      final asset = manifest.assets[production.book]!;
      final path = '${content.path}${Platform.pathSeparator}${asset.path.replaceAll('/', Platform.pathSeparator)}';
      final MediaInfo info;
      try {
        info = await Isolate.run(() => readMediaInfo(path, FileFormat.epub));
      } on UnreadableFile {
        throw const NotAPackage();
      }
      if (info.protectedFile) throw const NotAPackage();
      final id = '${world.id}.${production.id}.book.${part.number}';
      changed.add(
        LibraryItem(
          id: id,
          format: FileFormat.epub,
          title: production.title,
          author: production.author ?? info.author,
          byteLength: asset.byteLength,
          addedAt: now,
          file: stored(asset),
          cover: target.picture ?? world.keyArt,
          chapters: [for (final chapter in info.chapters) Chapter(title: chapter.title, start: chapter.start)],
          worldId: world.id,
        ),
      );
      next = next.copyWith(bookParts: [...next.bookParts, id]);
    }

    final bytes = manifest.assets.values.fold(0, (sum, asset) => sum + asset.byteLength);
    final added = LibraryPart(
      number: part.number,
      edition: manifest.edition,
      fingerprint: editionFingerprint(manifest),
      production: production.id,
      chapters: [...?document?.chapters.map((chapter) => chapter.id)],
      byteLength: bytes,
      installedAt: now,
      folder: folder,
    );
    return (
      world.copyWith(
        productions: [for (final existing in world.productions) existing.id == next.id ? next : existing],
        parts: [...world.parts, added],
        byteLength: world.byteLength + bytes,
      ),
      added,
      changed,
    );
  }

  Future<void> _download(CataloguePackage package, String to, void Function(InstallStep step)? onStep, InstallCancel cancel) async {
    final client = _httpClient()..connectionTimeout = const Duration(seconds: 20);
    cancel._whenCancelled(() => client.close(force: true));
    final file = await File(to).open(mode: FileMode.write);
    final digest = _DigestSink();
    final hasher = sha256.startChunkedConversion(digest);
    try {
      final HttpClientResponse response;
      try {
        response = await (await client.getUrl(package.url)).close();
      } on Object {
        cancel._check();
        throw const NoConnection();
      }
      if (response.statusCode != HttpStatus.ok) throw const DownloadStopped();
      onStep?.call(Downloading(0, package.byteLength));
      var received = 0;
      var reported = 0;
      try {
        await for (final chunk in response.timeout(idle)) {
          received += chunk.length;
          // More than the catalogue says is not the package the app was built to expect.
          if (received > package.byteLength) throw const FilesDoNotMatch(1);
          hasher.add(chunk);
          await file.writeFrom(chunk);
          if (received - reported >= _progressStep) {
            reported = received;
            onStep?.call(Downloading(received, package.byteLength));
          }
        }
      } on InstallRefusal {
        rethrow;
      } on FileSystemException {
        rethrow;
      } on Object {
        cancel._check();
        throw const DownloadStopped();
      }
      cancel._check();
      if (received < package.byteLength) throw const DownloadStopped();
      onStep?.call(Downloading(received, package.byteLength));
      hasher.close();
      if (digest.value.toString() != package.sha256) throw const FilesDoNotMatch(1);
    } finally {
      await file.close();
      client.close(force: true);
    }
  }

  /// Reads each production's book and narration as an added file is read (P7 rule 3), and names
  /// them as library items under the world's folder. A listening document becomes one item whose
  /// chapters are the document's, back to back.
  ///
  /// A music production becomes no item: its tracks play from its document and keep no place (P17
  /// call 20), so it names the document and what a tile says of it. [base] is where the package's
  /// files are, relative to the library's root: the world's folder, or a production's own under it.
  Future<(LibraryWorld, List<LibraryItem>)> _describe(WorldManifest manifest, Directory content, {String? under}) async {
    final separator = Platform.pathSeparator;
    final base = under ?? 'worlds/${manifest.id}';
    String stored(WorldAsset asset) => '$base/${asset.path}';
    final keyArt = manifest.keyArt == null ? null : stored(manifest.assets[manifest.keyArt]!);
    final now = DateTime.now().toUtc();
    final items = <LibraryItem>[];
    final productions = <LibraryProduction>[];
    var coverBytes = 0;

    for (final production in manifest.productions) {
      final picture = production.picture == null ? null : stored(manifest.assets[production.picture]!);
      String? bookId;
      String? narrationId;

      final document = manifest.listening[production.id];
      if (document != null) {
        final id = '${manifest.id}.${production.id}.listening';
        final starts = document.starts;
        final cover = document.cover == null ? null : stored(manifest.assets[document.cover]!);
        items.add(
          LibraryItem(
            id: id,
            format: FileFormat.listening,
            title: production.title,
            author: production.author,
            duration: document.duration,
            byteLength: {production.listening!, ...document.assetIds}.fold(0, (sum, assetId) => sum + manifest.assets[assetId]!.byteLength),
            addedAt: now,
            file: stored(manifest.assets[production.listening]!),
            cover: picture ?? cover ?? keyArt,
            chapters: [for (final (i, chapter) in document.chapters.indexed) Chapter(title: chapter.title, start: starts[i], id: chapter.id)],
            worldId: manifest.id,
          ),
        );
        narrationId = id;
      }

      for (final (role, assetId) in [('narration', production.narration), ('book', production.book)]) {
        if (assetId == null) continue;
        final asset = manifest.assets[assetId]!;
        final format = role == 'book' ? bookMediaTypes[asset.mediaType]! : narrationMediaTypes[asset.mediaType]!;
        final path = '${content.path}$separator${asset.path.replaceAll('/', separator)}';
        final MediaInfo info;
        try {
          info = await Isolate.run(() => readMediaInfo(path, format));
        } on UnreadableFile {
          throw const NotAPackage();
        }
        if (info.protectedFile) throw const NotAPackage();

        final id = '${manifest.id}.${production.id}.$role';
        var cover = picture;
        if (cover == null && info.cover != null) {
          // A package path never starts with `_`, so these never collide with the package's own.
          final name = '_covers/$id.${info.cover!.extension}';
          final file = File('${content.path}$separator${name.replaceAll('/', separator)}');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(info.cover!.bytes, flush: true);
          coverBytes += info.cover!.bytes.length;
          cover = '$base/$name';
        }
        items.add(
          LibraryItem(
            id: id,
            format: format,
            title: production.title,
            author: production.author ?? info.author,
            duration: info.duration,
            byteLength: asset.byteLength,
            addedAt: now,
            file: stored(asset),
            cover: cover ?? keyArt,
            chapters: [for (final chapter in info.chapters) Chapter(title: chapter.title, start: chapter.start)],
            worldId: manifest.id,
          ),
        );
        if (role == 'book') {
          bookId = id;
        } else {
          narrationId = id;
        }
      }
      final music = manifest.music[production.id];
      // A story becomes no item either: it keeps its place by route, apart from the items' (R-88).
      final story = manifest.stories[production.id];
      // Nor does a graphic novel: it keeps its place by page (P20 rule 8).
      final comic = manifest.comics[production.id];
      // A film is an item, as an added one is, so Continue, the player and its place are the same.
      final film = manifest.films[production.id];
      String? filmId;
      if (film != null) {
        final asset = manifest.assets[film.video]!;
        final MediaInfo info;
        try {
          info = await Isolate.run(() => readMediaInfo('${content.path}$separator${asset.path.replaceAll('/', separator)}', FileFormat.mp4));
        } on UnreadableFile {
          throw const NotAPackage();
        }
        if (info.protectedFile) throw const NotAPackage();
        filmId = '${manifest.id}.${production.id}.film';
        items.add(
          LibraryItem(
            id: filmId,
            format: FileFormat.mp4,
            title: production.title,
            author: production.author,
            duration: film.length,
            byteLength: asset.byteLength,
            addedAt: now,
            file: stored(asset),
            cover: picture ?? keyArt,
            captions: film.captions == null ? null : stored(manifest.assets[film.captions]!),
            chapters: [for (final chapter in film.chapters) Chapter(title: chapter.title, start: chapter.start)],
            worldId: manifest.id,
          ),
        );
      }
      productions.add(
        LibraryProduction(
          id: production.id,
          title: production.title,
          author: production.author,
          picture: picture,
          book: bookId,
          narration: narrationId,
          music: music == null
              ? null
              : LibraryMusic(
                  document: stored(manifest.assets[production.music]!),
                  kind: music.kind.name,
                  forProduction: music.forProduction,
                  tracks: music.tracks.length,
                  duration: music.duration,
                ),
          story: story == null
              ? null
              : LibraryStory(
                  document: stored(manifest.assets[production.story]!),
                  kind: story.kind.name,
                  shape: story.shape.label,
                  scenes: story.scenes.length,
                  fingerprint: story.fingerprint,
                  tall: production.tall == null ? null : stored(manifest.assets[production.tall]!),
                ),
          comic: comic == null
              ? null
              : LibraryComic(
                  document: stored(manifest.assets[production.comic]!),
                  reading: comic.reading.name,
                  aspect: comic.aspect,
                  chapters: comic.chapters.length,
                  pages: comic.pages.length,
                ),
          film: film == null
              ? null
              : LibraryFilm(
                  document: stored(manifest.assets[production.film]!),
                  item: filmId!,
                  length: film.length,
                  series: film.series == null ? null : (id: film.series!.id, title: film.series!.title, number: film.series!.number),
                  reaches: film.reaches == null ? null : (production: film.reaches!.production, chapter: film.reaches!.chapter),
                  tall: production.tall == null ? null : stored(manifest.assets[production.tall]!),
                ),
        ),
      );
    }

    final world = LibraryWorld(
      id: manifest.id,
      edition: manifest.edition,
      name: manifest.name,
      logline: manifest.logline,
      keyArt: keyArt,
      byteLength: manifest.assets.values.fold(coverBytes, (sum, asset) => sum + asset.byteLength),
      installedAt: now,
      productions: List.unmodifiable(productions),
      fingerprint: editionFingerprint(manifest),
      guide: manifest.guide == null ? null : stored(manifest.assets[manifest.guide]!),
    );
    return (world, items);
  }
}

/// A production's listening documents as installed (SPEC-058 R-50): the edition's, then each
/// part's, each with the folder its files are in. Played back to back, they are one narration.
Future<List<({ListeningDocument document, Map<String, WorldAsset> assets, String folder})>> installedListening(
  LibraryStore store,
  LibraryWorld world,
  String productionId,
) async {
  final separator = Platform.pathSeparator;
  final sources = <({ListeningDocument document, Map<String, WorldAsset> assets, String folder})>[];
  for (final folder in [store.worldDirectory(world.id).path, for (final part in world.parts) store.resolve(part.folder)]) {
    final file = File('$folder$separator$worldManifestFile');
    if (!await file.exists()) continue;
    final manifest = switch (readWorldManifest(await file.readAsString())) {
      WorldManifestOk(:final manifest) => manifest,
      WorldManifestRefused(:final reason) => throw FormatException(reason),
    };
    final listening = manifest.productions.where((production) => production.id == productionId).firstOrNull?.listening;
    if (listening == null) continue;
    final path = '$folder$separator${manifest.assets[listening]!.path.replaceAll('/', separator)}';
    final document = switch (readListening(await File(path).readAsString(), manifest.assets)) {
      ListeningOk(:final document) => document,
      ListeningRefused(:final reason) => throw FormatException(reason),
    };
    sources.add((document: document, assets: manifest.assets, folder: folder));
  }
  return sources;
}

/// Two packages are one edition when their edition labels and every file's SHA-256 agree (P10
/// rule 2); this is that, as one digest.
String editionFingerprint(WorldManifest manifest) {
  final lines = [manifest.edition, ...(manifest.assets.values.map((asset) => '${asset.path} ${asset.sha256}').toList()..sort())];
  return sha256.convert(utf8.encode(lines.join('\n'))).toString();
}

/// A world package checked in full and waiting in staging (P2e, P10): added by
/// [WorldInstaller.commit], or deleted by [WorldInstaller.discard].
class PreparedWorld {
  const PreparedWorld({required this.manifest, required this.world, required this.items, required this.content, required this.staging, this.installed});

  final WorldManifest manifest;
  final LibraryWorld world;
  final List<LibraryItem> items;
  final Directory content;
  final Directory staging;

  /// The edition of this world already in Library, if any.
  final LibraryWorld? installed;

  /// The same edition is refused (P10b); another offers Replace (P10a).
  bool get sameEdition => installed != null && installed!.fingerprint == world.fingerprint;
}
