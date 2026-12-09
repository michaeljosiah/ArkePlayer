# Publishing a world to Available

How a world gets onto Available (P9). The format is [ADR 0005](decisions/0005-world-packages.md), and the code is `packages/arke_world`.

## The steps

1. **Make the files.** In Arke Studio, Publish each production's book as an EPUB and its narration as an M4B (SPEC-048 §2.11). The narration can also be an M4A or MP3. Pick a 16:9 picture for each production and the world's key art, as JPEG or PNG.
2. **Write a spec.** Paths are relative to the spec file:

   ```json
   {
     "id": "undersong",
     "edition": "2026-10-21",
     "name": "The Undersong",
     "logline": "A drowned god still sings beneath the harbour.",
     "keyArt": "key-art.jpg",
     "productions": [
       {
         "id": "ledger-of-nights",
         "title": "The Ledger of Nights",
         "author": "…",
         "picture": "ledger-of-nights.jpg",
         "book": "the-ledger-of-nights.epub",
         "narration": "the-ledger-of-nights.m4b"
       }
     ]
   }
   ```

3. **Pack it.** From the workspace root:

   ```
   dart run arke_world:pack_world undersong.json undersong-r1.zip https://<public host>/undersong-r1.zip
   ```

   This writes the ZIP (`world.json` plus the files, stored) and prints the catalogue entry, with the package's byte length and SHA-256. The packer reads its own manifest back and refuses to write one the Player would refuse.
4. **Publish the ZIP over HTTPS, publicly.** The Player downloads with no login, and the ArkePlayer repository is private, so its release assets need one. Use a public release instead, as the Studio's Sample world does (`github.com/michaeljosiah/ArkeStudio/releases`). Never replace a published file. A changed package is a new file with a new name.
5. **Pin it.** Paste the printed entry into `apps/arke_player/assets/worlds/catalogue.json` in place of the world's `"package": null`. Copy the key art and pictures to the `assets/worlds/<id>/` paths the entry names.
   A world's guide alone (SPEC-059 R-10), the Studio's Export of a world with nothing to play, is pinned the same way beside it, as `"guide": { "url", "byteLength", "sha256" }`. Its world page fetches it the first time it opens and keeps it, so the world can be explored before it is installed; a package installed later that carries the guide supersedes it. A guide with teasers (SPEC-059 R-28, P15) is guide version 2, and a Player from before ArkePlayer PR #11 (24 October 2026) refuses it as made with a newer Arke, and a package carrying it too: pin a guide or package with teasers only once phones have that Player.
   Pin a package made by the Studio's Export → Arke Player with `dart run arke_world:pin_world <package.zip> <https url>`: it prints the same entry with the package's `edition` and `fingerprint`, which is how a phone sees an update (SPEC-058 R-30). Every pin carries them.
   A production may also name `"tall"`, its Tall cover (P16 call 14, SPEC-058 rev 9): an upright picture bundled at `assets/worlds/<id>/`, which a poster in Stories and a world's Listen and Read, and a phone's feature, show. Without one they show its `picture` whole over its own blur. Like `picture`, the bundle path is always the app's own: a fetched list's is ignored. To bring a new or changed picture without a build, pin it beside the path (Pictures with the list, below). Na Love or Juju's is its book cover, cut from the middle of its published cover. The Red Quiet's (list serial 19) was made upright with Codex Image from Ines Marr's and the Mistress's main photos, with its title at the top: the phone's feature takes 51 px from the top of a 1024 × 1536 poster and shades its foot under the Player's own words, so a title must start below row 70. The Studio does not make a Tall cover yet; until it does, make it from the cover by hand.
   The list may name what Discover opens on, `"feature": { "world": "<id>", "production": "<id>" }` (the production is optional: the world's first), and the world across its band, `"band": "<id>"` (P16 call 15). They are read from whichever list is newer, so they can be moved by publishing the list alone. A name no listed world answers to is ignored; with neither named, Discover features the newest part's production and bands the last world that is not the feature's.
   A world names what shows of it before it is here (P22 rules 2, 9, calls 39, 41, 42): `"genres": ["Romance"]`, one chip and card for each; `"age": "18+"`, the mark on its cover, and 18 or over asks once before anything downloads or plays; and `"start": "<production id>"`, the title its press opens, else its first that is not music. All three are optional, a malformed one refuses the list, and older Players ignore them. A list published without them shows no genres and asks nothing, so **every published world must carry its `genres` and `age`**.
6. **Ship a build, and publish the list.** The list ships with the app (P9 rule 1) and is also fetched from Arke's address (`arkeWorldsList` in `features/worlds/application/worlds.dart`, P12 rule 1), at most once a day. Raise the list's `serial` with every change, commit it, and upload the same `catalogue.json` there, the one file that is replaced in place (`gh release upload arke-player-worlds apps/arke_player/assets/worlds/catalogue.json --clobber --repo michaeljosiah/ArkeStudio`; the release, made 22 October 2026 at serial 1, is never marked Latest, so the Studio's own update check never sees it); a phone takes the list with the higher serial, so a new edition shows on installed phones without a build. A world appears on Available, or an installed world shows `Update`, once its package is pinned in the list a phone has.
7. **Check it on a phone:** install it from Available, play the narration, and Read the book.

## A standalone production first (SPEC-058 revision 18)

A world may start with a standalone production before any root edition exists. Home, Worlds and
Search offer it when at least one `package`, supported `story` or supported `comic` is pinned on a
production. Start downloads and verifies every supported production before adding the world in
one write. Stories remain under `story`; never put one under the root `package` just to make an
older Player display it.

The local container has no edition fingerprint and an empty edition label. Each production keeps
its own edition, fingerprint and saved progress. Its verified cover is retained locally, including
after catalogue withdrawal. A root edition published later is a normal Update and preserves the
standalone productions. Worlds containing only unsupported formats are not offered or downloaded.

## Releasing new chapters as a part (SPEC-058 R-43 – R-56, P15)

A world released a chapter at a time is its edition and one part per release. A part is the
Studio's Export → Arke Player with Release · New chapters: a schema 4 package of one production's
chapters read whole since the last release, naming the edition it follows by label and fingerprint
(`part`), with the author's schedule. It carries only its own files: the new chapters' audio,
pictures, phrases and loops, and an EPUB of those chapters alone; never a guide.

1. **Upload it** under its own name to the world's public story release, as a package is. Never
   replace a published part.
2. **Pin it** with the fingerprint of the edition in the world's list entry:

   ```
   dart run arke_world:pin_world <part.zip> <https url> --follows <the entry's package fingerprint>
   ```

   It refuses a part made after another edition, and prints `part` — the pin with `released`,
   `production` and `chapters` — and `production`, its id and schedule.
3. **Add it to the entry:** append `part` to the world's `package.parts`, in release order, and set
   the listed production's `id` and `schedule` from `production`. The list stays `version: 2`: a
   Player from before parts ignores both keys and offers the edition alone.
4. **Raise `serial` and publish the list**, as for an edition. Installed phones fetch the part on
   their own when the app opens (over Wi-Fi only unless You says otherwise), or ahead in the daily
   check while a world's Notify is on; new installs fetch the edition and every part.

A new Whole world edition holds every chapter released: pin it as an edition and empty the entry's
`parts`. Installed phones offer it as `Update`, and their parts fall away once it is checked.

## Pictures with the list (SPEC-058 rev 10)

A world's key art, a production's wide `picture` and its upright `tall` can come with the list
instead of with a build. Each is published like a package and pinned beside its bundle path, under
`pins`, never in place of the path: every Player before this one reads `picture` as a string, and
would throw on an object there and ignore the whole list.

1. **Upload it** under a new name to the public release `arke-player-worlds`, beside
   `catalogue.json` — for example `<world-id>-<slot>-<yyyymmdd>.jpg`. Never replace a published
   picture: a phone keeps it by its SHA-256 and would refuse other bytes at the same address.
   JPEG, PNG or WebP, at most 4 MiB (a 2:3 cover at 1024 × 1536 is well under one).
2. **Pin it:**

   ```
   dart run arke_world:pin_picture <picture> <https url>
   ```

   It refuses anything else and prints `{ "url", "byteLength", "sha256" }`.
3. **Add it to the entry,** beside the path it stands for: a world's `"pins": { "keyArt": … }`, a
   production's `"pins": { "picture": …, "tall": … }`. Keep the bundle paths: they are the floor on a
   first open with no network, and what a Player from before rev 10 shows.
4. **Raise `serial` and publish the list**, as for an edition. Phones fetch the list's pictures
   when they read it — at launch, when a newer list comes, and on Check for updates — one at a
   time on any network, check each by its length, SHA-256 and first bytes, and keep it as
   `pictures/<sha256>.<ext>` beside the library. A row shows the kept file in place of the bundled
   one as soon as it arrives; until then, or if it never comes, the bundled one. A picture no list
   names any more is deleted.

Pins come from the list the phone shows, the fetched one when its serial is higher, so a picture
changes everywhere by publishing the list alone. A world the app does not ship shows its pictures
by their pins alone.

**Published 24 October 2026 at list serial 23.** All 13 pictures the list names were uploaded to
`arke-player-worlds`: each world's key art, each story's wide cover, and the upright covers of The
Red Quiet, Threshold — Book One and Na love or Juju. Each is named `<world id>-<slot>-20261024.jpg`
and is byte for byte the bundled file. Every public copy was downloaded back and matched before it
was pinned. `test/catalogue_test.dart` holds every bundled picture to a pin from that release.

**Serial 24, the same evening.** Legend of Dumah's Tall cover, `legend-of-dumah-tall-20261024.jpg`
(599,305 bytes), its first, uploaded, downloaded back and matched, pinned and bundled as
`assets/worlds/legend-of-dumah/cover-tall.jpg`.

**Serial 25, the same evening.** The Undersong's Tall cover, `the-undersong-tall-20261024.jpg`
(576,958 bytes), its first, uploaded, downloaded back and matched, pinned and bundled as
`assets/worlds/undersong/cover-tall.jpg`.

## A production published alone (SPEC-058 R-68 – R-71)

A world's music (SPEC-060) is published as a production package: a world package of schema 5
holding one production. It is marked `"alone": true` and carries no guide, key art or part. A music
production names its `music` document (format `arke-music`) in place of a book or a narration, and
its square cover as its `picture`. The document holds the tracks in order, each with its AAC audio,
its length, its words with their sections, and where in the world it is heard.

1. **Upload it** under its own name to the world's public story release, as a package is. Never
   replace one.
2. **Pin it as a production**, never as an edition: `pin_world` refuses the one as the other.

   ```
   dart run arke_world:pin_world <production.zip> <https url> --production
   ```

   It prints the production's id, its `package` pin (address, length, SHA-256, edition and
   fingerprint) and, for music, its `music` kind.
3. **Set them on the listed production:** `package` and `music` beside its `title` and `kind`, in
   the world's `productions`, where its tile goes: Music sits after Listen whatever the order. Give
   it the `id` `pin_world` printed: the phone matches the package to the production by it. Its
   `kind` is the line its tile shows before install, `Album · 9 tracks`, `Single · 3:42` or
   `Soundtrack · 14 tracks`; its `picture` (or `picturePin`) is the square cover. The list stays
   `version: 2`, and a Player from before rev 11 ignores both new keys.

   ```json
   { "id": "songs-of-the-drowned-quarter", "title": "Songs of the Drowned Quarter", "kind": "Album · 9 tracks",
     "music": "album",
     "package": { "url": "https://…/the-undersong-songs-of-the-drowned-quarter-2026-10-24.zip", "byteLength": 36000000,
                  "sha256": "…", "edition": "2026-10-24", "fingerprint": "…" } }
   ```
4. **Raise `serial` and publish the list**, as for an edition.

What phones do with it (R-72, P17):

- **Installing the world** fetches the edition, its parts and every listed production package, and
  adds them in one write; the package's files live at `worlds/<world>/_productions/<id>`.
- **Listed after install**, it arrives on its own when the app opens or the list changes, over
  Wi-Fi while `Wi-Fi only` is on, and shows in Downloads as it comes. The daily background check
  fetches parts ahead, not production packages.
- **A new package for it** (a new fingerprint) is that production's `Update`, on its tile and its
  page, pressed by hand as an edition's is. Publish a changed album under a new name and repin it;
  never replace the old file.
- **A new edition of the world** carries its installed production packages across; nothing is
  fetched again.
- A production package is never installed as a world of its own, nor beside another world.

Arke's list does not say what a soundtrack is for: Discover names the production only once the
soundtrack is installed, and its world before that.

## An interactive story (SPEC-058 R-79 – R-82, P18)

An interactive movie or a visual novel (SPEC-063) is published as a production package too: a world
package of **schema 6**, `"alone": true`, holding one production that names its `story` document in
place of a book, a narration, a listening document or music. Its `picture` is the wide cover and its
`tall`, when it has one, the Tall cover; a `tall` on any other production is not an Arke package. A
Player from before schema 6 refuses the package as made with a newer Arke, and the list keeps such a
Player from fetching one (below).

The **story document** (`application/vnd.arke.story+json`, format `arke-story`, version 1) is
compiled by the Studio's contracts from the production's routing, so the Player never needs the
world's script. It holds the `kind` (`movie` or `novel`), the `shape` (`16:9` or `9:16`), the `start`
scene, the `fingerprint` of SPEC-063 R-14 (`sha256:<hex>`), the `facts` with their types, values and
defaults (never their labels: a listener never sees a fact), the `scenes` with a movie's `clips`
(an MP4 asset with `from` and `to` in ms) or a novel's `beats` (`picture`, `tall`, `speaker`, `line`,
`voice`), the `presentation` rows that play a scene's clip or beat only while a guard holds (by its
`index` in the scene), the `choices` in authored order (`id`, `from`, `to`, `label`, `when`,
`effects`, and `unavailable` with its `reason` and optional `label` only when the author wrote one),
and the `endings` with their variants and fallback. `readStory` is as strict as the music reader: an
unknown key or a newer version is newer; an id that repeats, a scene that is not there, a fact or
value that is not declared, an asset missing or of the wrong kind, an ending with an outgoing choice,
or a document past SPEC-063's bounds (32 facts, 16 values, conditions 8 deep and 128 nodes) is not an
Arke package.

**The rules** are `arke_world`'s port of the Studio's evaluator (SPEC-063 R-6). `replayStory`
folds the defaults over a route of choice ids, checking each step's scene and guard, and gives the
`StoryStep` there: the scene, the facts, the `options` in authored order (open, or closed in place with
the author's reason; a closed choice without one is hidden), the `play` indices of the clips or beats
that play in this state, and the resolved ending at an ending scene (exactly one variant that holds,
else the fallback). A route that is not legal is `StoryRouteBroken` at its first bad step, which is
how a saved route is replayed after an `Update` (R-88). `evaluateStory`, `startStory`, `chooseStory`
and `chooseStoryAgain` (cut before a choice and replay what is kept, SPEC-063 R-13) are built on it.
Over them sits one presentation rule, shared with the Studio's player (P19 rules 3 and 4, Studio 246):
a step whose options are exactly one open choice, with no closed choice shown with its reason, is a lone
way (`StoryStep.loneWay`). It is never shown: `takeLoneWays` takes it, and every lone way after it
through scenes that play nothing, as steps of the route with their effects, and `storyChoicesMade`
leaves them out of the route a listener sees. The fixtures pin the rules, not this, so they are
unchanged.
The Studio's contracts write `test/fixtures/story/` (`packages/contracts/scripts/story-fixtures.ts`), and
it is copied here verbatim, never edited: the public stories (Low Water, a 16:9 movie compiled from
legacy routing; Ring Once, the synthetic story that exercises every condition, effect, closed choice,
presentation row and ending variant; Lantern Road, a visual novel), the refused documents and world.json
files in `cases.json` with the `limits` every reader keeps, and for each story every complete route
with every step's scene, facts, open and closed choices and projection, and its ending.
`test/story_test.dart` reproduces every step exactly, and finds the same complete routes (R-81). A
change to either evaluator lands with regenerated fixtures, or not at all. First Contact's 104 routes
run through both in the private qualification (SPEC-063 R-25).

1. **Upload it** under its own name to the world's public story release. Never replace one.
2. **Pin it as a production**, as an album is:

   ```
   dart run arke_world:pin_world <story.zip> <https url> --production
   ```

   For a story it prints the production's id and its `story`: the pin (address, length, SHA-256,
   edition and fingerprint) with `version`, the story document's version.
3. **Set it on the listed production as `story`, never as `package`.** Every Player of rev 11 installs
   each production `package` it reads, and would fetch a story it cannot play. A Player that does not
   know `story` ignores it; one that reads it but not its `version` shows the tile with `Update app`
   and fetches nothing (P18 rule 7, call 21). This Player plays version 1 (`supportedStoryVersions`).

   ```json
   { "id": "low-water", "title": "Low Water", "kind": "Interactive · 16:9",
     "story": { "url": "https://…/the-undersong-story-2026-10-28.zip", "byteLength": 52000000,
                "sha256": "…", "edition": "2026-10-28", "fingerprint": "…", "version": 1 } }
   ```
4. **Raise `serial` and publish the list**, as for an edition.

**Installing it** (R-83, slice 16): a listed production's `story` in a version this Player plays is
its own package (`CatalogueProduction.alone`), so it comes as an album does — with the world's
Install, on its own over Wi-Fi when listed later (`missingProductions`, the parts check), and again,
pressed, on a new fingerprint (`productionUpdates`). It lands in `_productions/<id>` with its
`world.json`, and the library names it as `LibraryProduction.story` (kind, shape, scenes, the
document's fingerprint, the Tall cover). A `story` in another version is never fetched; its tile says
`Update app`.

**Playing it** (P19): a story opens playing, and nothing but a choice of two or more stops it. A movie
plays its scene's clips back to back; a visual novel moves on by itself, a voiced beat 0.6 s after its
voice ends and any other after 1.5 s and 45 ms a character. A tap shows or hides the controls and never
moves on. A lone way is taken straight through, with no pause, label or row. Narration — a novel's
voices — is on wherever the story has any; turned off, it stays off for that story, and each beat holds
for its reading time.

**Where you are** (R-88): the library keeps each story's save in its index beside the places, opaque,
as written (`LibraryStore.keepStory`, `stories`), so it is written as atomically as a place and goes
with its world. `arke_world`'s `StorySave` (version 1) holds the route as choice ids, the scene, the
place (`at` ms into the scene's projected clips, a `beat`, or `choosing`), the save version and the
document's fingerprint — never the facts — and `"narration": false` when Narration is off (P19 call 26;
absent when on, so a save with it on is P18's, and a save from before P19 reads as on). `resumeStory`
replays the route on the document installed: every step legal is `Continue` (at the saved place when
the fingerprint is the save's, else the scene's start); a broken route, or a save it cannot read, is
`Start again`, with the old save kept until it is pressed. A save kept at a lone way, as P18 kept one,
goes straight on through it.

## A graphic novel (SPEC-064 R-50, R-51, P20)

The Studio's Export → Arke Player of a graphic novel makes a production package of **schema 7**,
`"alone": true`, holding one production that names its `comic` document in the inventory
(`application/vnd.arke.comic+json`) and its pages as pictures. A Player from before schema 7 refuses
it as made with a newer Arke. The document (`arke-comic`, version 1, `arke_world` `comic.dart`) holds
how the book reads (`ltr`, `rtl` or `scroll`), its page shape, its language, and its chapters, each
page one picture with its lettering drawn in it and its alt text. Nothing in it is run, and it
carries no panel boundaries: guided view is not in this version (P20 call 29). Its reader is held to
the Studio's by the shared fixtures in `packages/arke_world/test/fixtures/comic`, which ArkeStudio's
`scripts/comic-fixtures.ts` writes.

**Listing it**: run `dart run arke_world:pin_world <comic.zip> <https url> --production`.
The helper prints `production.id` and `production.comic`, including document `version: 1`, URL,
archive byte length and SHA-256, edition and fingerprint. Set that `comic` on the listed production,
never `package` or `story`. The helper reads the package structure and documents and hashes the outer
archive; it does **not** verify every inventory asset. Admission and installation still verify all
asset bytes before use. A Player that does not know `comic` ignores it; this one
installs a `comic` in a version it reads (`supportedComicVersions`, version 1) and shows `Update app`
for one it does not, fetching nothing (P20 call 28, P20h). Its kind line is `Graphic novel · N pages`,
under Read.

**Reading it** (P20b – P20g): a page whole on black and nothing over it; a tap shows the controls and a
second hides them, and they rest after a moment; a tap never turns the page. A swipe turns the page
the way the book reads, right to left for manga, its progress filling the same way; a webtoon scrolls
as one column. Pinch and double-tap zoom. The page a person is on is kept with the stories' places
under `LibraryStore.keepStory`, as `{"comicPage": n}`, so the production's page offers `Continue ·
Page n` and goes with its world.

## A film, or an episode of a series (SPEC-058 R-104 – R-108, P30)

The Studio's export of a film (`scripts/export-arke-player.mts <copy> --film <spec.json>`) makes a
production package of **schema 8**, `"alone": true`, holding one production that names its `film`
document in the inventory (`application/vnd.arke.film+json`), its Wide picture, and its Tall cover
as `tall`. A Player from before schema 8 refuses it as made with a newer Arke. The document
(`arke-film`, version 1, `arke_world` `film.dart`) holds the one MP4 and its length, its chapters with a
still each, where its titles run, its captions (WebVTT), the series it is an episode of and its
number, how far into one of the world's books it goes, and who is in it by their ids in the world's
guide. The reader is held to the Studio's by the shared fixtures in
`packages/arke_world/test/fixtures/film`, which ArkeStudio's `packages/contracts/scripts/film-fixtures.ts`
writes.

**Listing it**: run `dart run arke_world:pin_world <film.zip> <https url> --production`. It prints the
production's `id`, its `film` (the pin with `version`) and, for an episode, its `series` (id and number).
Set them on a listed production of its own, **never as `package`**. The world names the series once:

```json
"series": [ { "id": "na-love-or-juju-series", "title": "Na Love or Juju",
              "pins": { "tall": { "url": "…", "byteLength": 1, "sha256": "…" } },
              "trailer": { "url": "…", "byteLength": 1, "sha256": "…" },
              "next": { "number": 2, "date": "2027-01-23" } } ],
"productions": [ { "id": "na-love-or-juju-episode-1", "title": "Na Love or Juju: Episode 1", "kind": "Film · 28 m",
                   "film": { "…": "…", "version": 1 }, "series": { "id": "na-love-or-juju-series", "number": 1 } } ]
```

`parseCatalogue` gathers a series' episodes into one title, so a world's shelves show one poster (call
59). `pins`, `trailer` and `next` are each optional; `next` shows until its date has passed. A Player
from before films ignores `film`, `series` and the world's `series`, and shows the production as listed:
keep a `story` beside `film` and it still plays there as an interactive movie of one scene.

**Installing it**: never with its world, never on its own (call 60): only Get, through
`installProduction`. Got before its world, it makes a world with no edition
(`LibraryWorld.withoutEdition`), whose page still offers Start. It plays as a library item,
`<world>.<production>.film`, so it keeps a place and shows in Continue. Watched to its end it keeps
`{"watched": true}` under `LibraryStore.keepStory`, and reveals its book's guide through the chapter it
reaches.

## The Undersong

**Current: revised Chapters 1–2, 29 October 2026** (list serial 38). The revised manuscript begins with Chapter 1, *Neap*, in edition `2026-10-29-2`: `the-undersong-player-2026-10-29-2.zip`, 26,508,341 bytes, SHA-256 `6a5ccfb24e844867358254ac2385adf1484448deec57bae1e0c83888b3cb5a0f`, on release `undersong-2026-10-29-revised-chapter-1-portraits`. Its 14 m 31 s narration has 23 reviewed Wide/Tall pairs, including the opening. Chapter 2, *Slack water*, follows as part 1: `the-undersong-part-2026-10-29.zip`, 38,246,282 bytes, SHA-256 `f98c11ecbafcb65537bc9b095c7081c7d64c26410ffa2a94c366606091f21db3`, on release `undersong-2026-10-29-revised-chapter-2`. Its 20 m 24 s narration has 35 reviewed views, including the opening, with nine Tall variants; other moments display their full landscape frame in portrait playback. Three injury views were generated locally; other images used ChatGPT with world references. The Studio exporter and Player reader accepted both packages; anonymous downloads matched their pins and every asset. Chapter 2's captions match the complete native text, and all picture holds are under 69 seconds. Sentence anchors remain estimates. Earlier packages remain immutable; parts from the earlier manuscript do not follow this edition. The Guide, other worlds and The Red Quiet feature are unchanged. Neither story release is Latest.

**Earlier: Chapters 1–5, 27 October 2026** (list serial 33). Chapter 5, *Independent record*, is part 2 after the unchanged Chapters 1–3 edition and Chapter 4 part. Its immutable package is `the-undersong-part-2026-10-27.zip`, 41,776,288 bytes, SHA-256 `daf83567861183d9e43aad8fe19f93ff4c369f7df614c6f5be99619336dde99c`, on story release `undersong-2026-10-27-chapter-5` (not Latest). It contains the chapter EPUB, 18 m 51 s of narration and 28 illustrations: 19 with Tall versions and nine reviewed Wides used in both orientations. All assets were hash-checked, all 168 EPUB paragraphs matched the manuscript, and the native Player reader accepted the package. Recorded audio lengths set the clock; sentence anchors remain estimated. The longest picture hold is 73.246 seconds. Private world sources and the Guide are absent. Earlier packages, the Guide pin, other worlds and The Red Quiet feature are unchanged.

**Earlier: Chapters 1–4, 26 October 2026** (list serial 32). Chapter 4, *The blue door*, is part 1 after the unchanged Chapters 1–3 edition (`2026-10-26`, fingerprint `62c188259dee0508619428cee249b2c52fea54fcdabd6ad931eccce689ffbf8f`). Its immutable package is `the-undersong-part-2026-10-26.zip`, 26,808,132 bytes, SHA-256 `56b408526a384ce34435ca45a52a31f07020314fd7c5df436571fd11d5393f42`, on story release `undersong-2026-10-26-chapter-4` (not Latest). It holds this chapter's EPUB, 14 m 53 s of narration and 22 illustrations, each with its Tall. All assets were hash-checked, the EPUB compared with the manuscript, and the package read by the native Player reader. Recorded take lengths set the clock; sentence anchors are estimated where local word alignment was unavailable. The longest picture hold is 68.89 seconds. Private world sources and the Guide are absent from the part; the existing guide-alone pin remains. The Red Quiet stays featured.

**Earlier: the Chapter 1 preview, 25 October 2026** (list serial 27): `the-undersong-player-2026-10-25.zip`, 25,574,825 bytes, SHA-256 `3f321a7ab83aa4d4f40506ce25e69b55d07e7a2120f088ab8dc45f89c526b289`, on ArkeStudio release `undersong-2026-10-25-preview` (not Latest). One chapter, the rewritten *Neap*, narrated by the book's designed narrator (99 blocks read per paragraph, not yet grouped into beats), with 15 new pictures from the Studio's Illustrate in Wide and Tall, and the book text. No guide inside, so the guide alone below stays pinned. It was exported from a copy of the owner's live world with every other chapter retired through the Studio's authoring service; the live world keeps all 22. Its production picture is the 2:3 poster. The full book returns as the remaining chapters are rewritten. The 24 October editions below are still on their release, and a phone holding one is offered `Update`.

**Tall cover, list serial 25:** the story's 2:3 poster, made upright on the Studio's Bench with Codex Image from Maren Kest's, Bray Half-Hitch's, Perrin Tallow's and the Chorister's main photos: the four faces over the fogged harbour and its bell tower, *THE UNDERSONG* under *THE LEDGER OF NIGHTS* at the foot with the drowned god's face beneath (world artifact `a-bold-cinematic-streaming-series-key-art-poste-take-2.png` in the owner's world, saved as JPEG). It comes with the list, so the package is unchanged and its production picture stays the sea-wall cover below; a Player from before list pictures shows it from its next build.

**Pinned now: the 24 October 2026 cover edition** (list serial 14): `the-undersong-player-2026-10-24.zip`, 360,101,640 bytes, SHA-256 `a1e1e38e967d01490c7fe471d56cb65234c87ed6491ef2091a8ff75899742dcc`, on the same release. The editorial edition below with one change: *The Ledger of Nights* has its own picture, given as Publish's cover (`--cover`), where before the export used the key art. It was made with Codex Image from Maren Kest's and Perrin Tallow's portraits and the Bell House's view: Maren on the sea-wall steps with a lantern over the drowned god's sleeping face, rings of light rising towards the bells, Perrin at his lit window above. The narration, book, pictures and guide are byte for byte the editorial edition's (290.58 minutes, 23 chapters); it was exported from the same copy, `D:\ArkePlayerEditorialPublication-20261022\the-undersong`, with only the cover added. The app bundles the picture as `assets/worlds/undersong/ledger-of-nights.jpg`, the path the list already named, so a build without it keeps the old picture rather than missing one.

**Before it, the 22 October 2026 editorial edition** (list serial 5): `the-undersong-player-2026-10-22-3.zip`, 359,819,305 bytes, SHA-256 `b521f0c846c8f41d16fc1c1fb71cc5a8d8b333cbc6662c508f3968a6135815f3`, fingerprint `00a891bd6e611dbf5bc05777687ef59f1c8a1d6790b0b71217c0e12995629216`, on story release `undersong-2026-10-22-r1`. Schema 3: all 23 chapters, 4 h 50 m 34.84 s of narration, 243 pictures, the complete book and the public Guide. Chapters 1–5 contain the accepted prose revisions and 34 new narration passages; chapters 6–23 retain byte-identical audio. The native exporter omits illustration placements no longer current after revision; no new pictures were generated for this edition. The Guide is unchanged, so its existing guide-alone pin is retained.

Made with the Studio exporter at `d63bf5ca897709e0fac37bccd5522dc21e14a892`, from a copy of the release import with only the five approved chapter/audio records and verified new clips overlaid. The Player reader and installer verified all 296 assets; every EPUB chapter matches the manuscript, every audio duration matches its listening document, and the first five chapter exports decode fully. Full human listening qualification remains pending; no physical-device check is claimed. The video pilot is excluded. This Player edition supersedes the previous Player pin; the separate Studio sample archive and standalone EPUB/M4B downloads are unchanged.

The world's id moved from the hand-packed `undersong` to the Studio's `the-undersong` with this edition. The list's entry says `"replaces": ["undersong"]` (list serial 3), so a phone holding the 20 October package or the 21 October illustrated one is offered `Update`: the new world is installed and the old one removed, its places starting over. Every edition from here on is the Studio's export, under `the-undersong`.

**The first edition**, superseded: published on 20 October 2026 as `the-undersong-player-2026-10-20.zip`: 182,182,066 bytes, SHA-256 `46ff9dbaf5fed13ca3f5c795ad4aed0ba7165ee84cc3bcfec6730e9451504a8b`. It sits on ArkeStudio release `undersong-2026-10-19-r3`, beside the Studio's Sample world, and is pinned in the catalogue. Packed from these files on that release, unchanged:

| | File | What the Player reads |
|---|---|---|
| Book | `the-undersong-the-ledger-of-nights-2026-10-20.epub` | *The Ledger of Nights*, 16 chapters, a cover |
| Narration | `the-undersong-chapters-01-12-partial-2026-10-20.m4b` | 3 h 49 m, 12 chapter markers, from *Neap* to *Practical transport* |
| Key art and picture | the app's bundled `assets/worlds/undersong/` | the world's key art, the production's picture |

Neither file names an author, so none is shown.

**A new edition**, for example when chapters 13–16 are narrated:
1. Publish again from the Studio.
2. Pack with a new `edition` and a new file name.
3. Upload it beside the old one.
4. Pin it and ship a build.

Never replace the published ZIP: a build pinned to it would refuse the new bytes as `1 file does not match`.

Still owed:
- **SPEC-048** should define the package of a world, or adopt ADR 0005's.
- **An illustrated book.** The Studio's EPUB writer carries the cover and the text, not the chapter illustrations. Placing them inline is Studio work, and an amendment to SPEC-048 §2.11.
- **The pictures of the moment and Slow push.** These come from Studio 186's illustrated audiobook player, and an M4B carries only a cover, which the native player shows (P7d). They need the hosted Studio audiobook module (ADR 0001), after the MVP.
- **The video pilot.** It is unfinished and not in the package.

The spec it was packed from:

```json
{
  "id": "undersong",
  "edition": "2026-10-20",
  "name": "The Undersong",
  "logline": "A drowned god still sings beneath the harbour.",
  "keyArt": "files/key-art.jpg",
  "productions": [
    {
      "id": "ledger-of-nights",
      "title": "The Ledger of Nights",
      "picture": "files/ledger-of-nights.jpg",
      "book": "files/the-undersong-the-ledger-of-nights-2026-10-20.epub",
      "narration": "files/the-undersong-chapters-01-12-partial-2026-10-20.m4b"
    }
  ]
}
```

## Legend of Dumah

**Tall cover, list serial 24:** the story's 2:3 poster, made upright on the Studio's Bench with Codex Image from Pricilla's, Brackus's, Sora's and Lucien's main photos: the four faces over the domed City of Light, *PETER JOSIAH* at the top and *LEGEND OF DUMAH* over *WHISPERS FROM THE VOID* at the foot (world artifact `a-tall-2-3-portrait-key-art-poster-1024x1536-f-take-2.png`, saved as JPEG). It comes with the list, so the package is unchanged and its production picture stays the view of Zeel; a Player from before list pictures shows it from its next build.

**Pinned now: the 25 October 2026 edition** (list serial 26), the Studio's Export → Arke Player of a copy of the owner's world, without the book: `legend-of-dumah-player-2026-10-25.zip`, 184,588,133 bytes, SHA-256 `81c5f6b8c296753fe21f5c0c4cf93540496d1aac73b50793475dec4dd7a03613`, on ArkeStudio release `legend-of-dumah-2026-10-22-r1`. Schema 3, world id `legend-of-dumah`: the Prologue and Chapters 1 to 4 of *Whispers from the Void* narrated in one designed Gemini voice (1 h 44 m), the chapters' 110 pictures each with its Tall (P14, made from the picture by the Studio's Make tall, turn 235), the key art, and the guide. A Player without P14 refuses the package as made with a newer Player, since its listening reader takes an unknown key as newer (R-13), so a phone needs a P14 build to install this edition or update to it. The copy's `exports/` starts empty, so its first export took the edition `2026-10-23` already published; the copy was given the used names and exported again, since a published package is never replaced. Its guide alone, `legend-of-dumah-guide-2026-10-23-2.zip` (1,934,982 bytes, SHA-256 `99eb0e765e01eaf7421a0c690159480557c234c93cd47139ad901c2754315239`), is on the same release, and is the guide alone of the fourth 23 October edition: this edition's guide is the same but for its edition stamp, so the list keeps it. Its production is shown by its own picture, Chapter 1's opening view of Zeel, given as Publish's cover (`--cover`, ArkeStudio PR #2160): before it, the export always used the key art, and the world and its Listen showed the same picture. The earlier editions are still there (22 October, serial 6, without the places' pictures or Zeth's and Lucien's portraits; 23 October, serial 7; 23 October second, serial 8, Prologue and Chapter 1 without Talls; 23 October third, serial 9, to Chapter 2; 23 October fourth, serial 11, to Chapter 2 with the author's designs; 24 October, serial 18, to Chapter 3; 24 October second, serial 22, to Chapter 4 with 79 pictures), and a phone holding any of them is offered `Update`. This edition gives Chapters 3 and 4 more pictures, as the owner found them stale while the story moved on: Chapter 3 has 29 (was 15) and Chapter 4 has 37 (was 20), from a second Illustrate on each chapter with the rows that broke a long hold kept, so no picture now holds much past 85 seconds. Five of Chapter 3's pictures, made before pictures could stand at a sentence, were moved to the sentence they show. Chapter 4's underground pictures were made without Zeel's view as a reference, since it put the domed city under an open sky into the sewer, and six that showed it were made again. Chapter 3's bandage picture shows the wound, so Codex Image refused it; it and its Tall were made locally with Qwen Image 2.1, the Tall from the picture and Pricilla's and Brackus's portraits. Four pictures carry a `hold` 1 ms short of the next picture, a rounding of the export that every Player since schema 2 reads. The second 24 October edition added Chapter 4, *Echoes and Ash* (22 m, 20 pictures with their Talls, chosen by the Studio's Illustrate from the story and set at sentences, turn 237). The first 24 October edition added Chapter 3, *Nightfall Breach* (22 m, 15 pictures with their Talls), and every chapter's spoken heading now names its place once (ArkeStudio PR #2174): the fourth 23 October edition said "Chapter 4 · Chapter 3 — Nightfall Breach" and "Chapter 1 · Prologue — Whispers from the Void". The fourth 23 October edition carried the author's designs of 23 October: Lucien's portrait, made from his character sheet; the Moonstone Forge and the hidden escape route as places of their own, their views made from the author's boards; and Chapter 2's seven forge and tunnel pictures made again in them. The escape route's guide entry waits for Chapter 2 (`after`), since the chapter reveals it.

The guide shows six characters, three places, three factions and four lore entries. Each shows only an `In the story` section written for readers on the copy, and links that give nothing away. The world's own sheets and canon carry the whole book's secrets, so a later edition should be made the same way: from a copy whose reader text and links are checked against the chapters it narrates. Lucien's portrait keeps his face hidden, because Book One never describes him. The factions have no pictures yet.

## The Red Quiet

**Pinned now: the second 24 October 2026 cover edition** (list serial 20): `the-red-quiet-player-2026-10-24-2.zip`, 22,839,186 bytes, SHA-256 `1781cb578e2dd1755020840dd4b39dc11ca926e1436a372e8016218c490ae579`, on the same release. The edition below with Publish's cover replaced by the story's poster, the same upright picture as the list's Tall cover (serial 19): Ines Marr and the Mistress face to face under the red gas giant, the title at the top. The package carries no Tall cover, so its production picture is how the poster reaches an installed phone on `Update`, with no new build: a poster shows it whole, and a wide tile cuts it to the faces. Exported from the same copy with only the cover changed (`artifacts/the-red-quiet-cover-faceoff.jpg`, `--cover`), so Chapter 1 is still the narration below.

**Before it, the 24 October 2026 cover edition** (list serial 14): `the-red-quiet-player-2026-10-24.zip`, 22,805,992 bytes, SHA-256 `dfaa5ac88c00df738deee7557596fecf08ad6504713f5e8d231ed78f9836be91`, on the same release. The edition below with *The Red Quiet* given its own picture as Publish's cover: made with Codex Image from Ines Marr's and the Mistress's portraits and the key art, Ines walking the floodlit perimeter with her lamp while the Mistress rises out of the spires behind her. Exported from the same copy with only the cover added, so Chapter 1 is still the narration below (15 m 29 s); the rewritten Chapter 1 is read separately. The app bundles the picture as `assets/worlds/the-red-quiet/cover.jpg`; a build without that file shows no picture on the world's `Inside` row until it is updated.

**Before it, the 23 October 2026 edition** (list serial 10), the Studio's Export → Arke Player of a copy of the owner's world, with the book: `the-red-quiet-player-2026-10-23-2.zip`, 22,583,065 bytes, SHA-256 `c490b30cb868a6fd4cd085f26c74f76b52ef90e0607ca9ffc49fdcdb095e9753`, on ArkeStudio release `the-red-quiet-2026-10-23-r1`. Schema 3, world id `the-red-quiet`: all 17 chapters as the book, Chapter 1 (*Landfall*) narrated by Ines Marr's designed Gemini voice (15 m 29 s), its 9 pictures each with its Tall (P14), the key art, and the guide. Part Two is narrated by the Mistress's own voice (a chapter narrator, ArkeStudio PR #2168) once it is read. As with Legend of Dumah, a Player without P14 refuses the package, since it carries Talls. The copy's first export, `-2026-10-23`, was never published: it carried the old logline and no guide. Its guide alone, `the-red-quiet-guide-2026-10-23.zip` (1,131,799 bytes, SHA-256 `bba813092c1180e74c7cea42cb0c8fd1b98afe3b01790c536cfc732e9189fcc0`), is on the same release.

The guide shows all seven characters and both places. Each character's Appearance is public from the start, and each Essence waits for the chapter that tells it: Lark's after Chapter 12, Bode's after Chapter 6, Ines's, Venn's and Kit's after Chapter 15, and the Mistress's and the Young's after Chapter 16. The Mistress herself appears after Chapter 5, the Young after Chapter 4 and the Ossuary Ship after Chapter 9. No lore: the world's canon threads are open, not settled. The logline is new for this edition. The world's own logline still says the old one, and the copy was given the new one before export, so a later edition needs it changed in the world first.

## Embers of the Fallen

**Pinned now: the 24 October 2026 poster edition** (list serial 21): `embers-of-the-fallen-player-2026-10-24-3.zip`, 126,832,165 bytes, SHA-256 `6f9715e501fc2c88cc530bc7629e5e25b8b1ee3e62e195bfbad956c859625404`, on the same release. It is the edition below with Publish's cover replaced by the story's poster, which is also the list's Tall cover (`assets/worlds/embers-of-the-fallen/cover-tall.jpg`). The poster is a 2:3 streaming-style key art made with Codex Image from Jace Sinclair's, Reina Okafor's and Tala Winter's portraits: the three faces over a glacier chasm with golden machinery deep in it, and the title *EMBERS OF THE FALLEN* under *THRESHOLD · BOOK ONE*. The list's wide picture stays the cover below. It is exported from the same copy with only the cover changed (`exports/embers-cover-poster-20261024.png`, `--cover`). The read-along phrases now split at italic markers, so some phrase boundaries in Chapters 1 and 5 moved; the audio, chapters and pictures are unchanged. The release also holds `-2026-10-24-2.zip`, the same edition with the poster set on a blurred wide copy of itself. That one was never pinned.

**Before it, the 24 October 2026 cover edition** (list serial 14): `embers-of-the-fallen-player-2026-10-24.zip`, 126,827,906 bytes, SHA-256 `9e34eaf9ab65b4af5786fa63dd89f71465e8562346b55e32e1ea956205b849df`, on the same release. The edition below with *Threshold — Book One* given its own picture as Publish's cover: made with Codex Image from Jace Sinclair's and Reina Okafor's portraits and Chapter 1's opening picture, the two at the lip of the opening in the snow, a sunlit valley that cannot be there far below and ancient round doors in its walls. Exported from the same copy with only the cover added (113.88 minutes, Chapters 1–5). The app bundles the picture as `assets/worlds/embers-of-the-fallen/cover.jpg`; a build without that file shows no picture on the world's `Inside` row until it is updated.

**Before it, the fourth 23 October 2026 edition** (list serial 13), the Studio's Export → Arke Player of a copy of the owner's world, with the book: `embers-of-the-fallen-player-2026-10-23-4.zip`, 126,323,097 bytes, SHA-256 `466e33ca699ec47df2b56ae5f8d2f3f80609bf06056a39094d421bb85feb4087`, on ArkeStudio release `embers-of-the-fallen-2026-10-23-r1`. Schema 3, world id `embers-of-the-fallen`: all 19 chapters of *Threshold — Book One* as the book, Chapters 1–5 narrated in one ElevenLabs v4 voice (1 h 54 m), Chapter 1's 16 pictures each with its Tall (P14), Chapter 2's 12 pictures, the key art, and the guide. As with Legend of Dumah, a Player without P14 refuses the package, since it carries Talls. Chapter 1 is grouped by beats, as Chapters 2–5 already were.

The first published edition, `-2026-10-23-2` (serial 12), said several of Chapter 1's lines twice: a 101-character chapter note led every block as a v4 tag, and the reader repeated each block's first line. That chapter was read again without the note (the Studio no longer writes chapter notes), and its takes were measured, so its pictures and words follow the audio; the earlier edition's Chapter 1 timing was an estimate about two minutes long. A phone holding it is offered `Update`. Exports `-2026-10-23` (Chapters 2–5 only) and `-3` (unmeasured takes) were never published. Its guide alone, `embers-of-the-fallen-guide-2026-10-23-2.zip` (648,495 bytes, SHA-256 `9d99ecacc5350fadaab941f34992e77c3c9c385eb764b07d295cf450710c931a`), is on the same release.

The guide shows eight characters, no places and no lore. Jace's and Reina's Appearance and Essence are public from the start, as are Jono's and Tala's Appearance. Zeb's Appearance waits for *The Observation Post*, Mag's Essence for *What the Count Missed*, Mercer's Appearance and Relationships for *The Brood*, and Aurora appears after the Epilogue. The logline is new for this edition, written to the world's Echoes lore rather than the old dimensional-Tears premise; as with The Red Quiet, only the copy carries it, so a later edition needs it set in the world first.

## Na Love or Juju

**Pinned now: the third 24 October 2026 edition** (list serial 17): `na-love-or-juju-player-2026-10-24.zip`, 859,155,524 bytes, SHA-256 `83c120b93095ea0cb1a05e5c709af0d40d0a3b209eb65bcb80f472e69c9af7ff`, on ArkeStudio release `na-love-or-juju-2026-10-24-r3`, exported from the copy `C:\Users\mjosi\ArkePlayerExport-20261024d\na-love-or-juju`. It completes the second edition: every one of its 369 pictures has its Tall. Codex Image made all of them but four close portraits of Ife, which it refused; those four were made on the owner's machine by Qwen Image 2.1 through ComfyUI, from their Wide pictures with the Studio's own Tall brief. Its guide alone, `na-love-or-juju-guide-2026-10-24.zip` (3,755,683 bytes, SHA-256 `3c4e5df3a6389f66824ebdd4b56c59736242f6b13a0ecb3006fa8961bde6e1e8`), is on the same release, with the same content as the second edition's.

**Before it, the second 24 October 2026 edition** (list serial 16): `na-love-or-juju-player-2026-10-24.zip`, 807,915,482 bytes, SHA-256 `021e161add6e3d8073518863088b8f8cb9453cbe9b58e00d7d63c73882ff9677`, on ArkeStudio release `na-love-or-juju-2026-10-24-r2`. It has the same name as the first edition's file but sits on a release of its own, because a published package is never replaced; phones see `Update` by its fingerprint. It is exported from the copy `C:\Users\mjosi\ArkePlayerExport-20261024c\na-love-or-juju` (D: was full) and differs from the first edition in four ways:
- Chapter 1 has eight new pictures (SPEC-047 R-202, Studio turn 237), each starting on the sentence it shows. Its 23 pictures come one every 53 s, where they came every 89 s.
- 191 of the 370 pictures have their Tall: Chapters 2–5 and 7–11 whole, and Chapters 1, 6 and 12 in part. Codex Image refused three close portraits of Ife, which keep their wide picture. Chapters 13–26 follow in the next edition.
- The production has its own picture, given as Publish's cover (`--cover`). It is the book cover centred on a blurred copy of itself, so its title survives the 16:9 tiles. The app bundles it as `assets/worlds/na-love-or-juju/cover.jpg`.
- The guide has six teasers (SPEC-059 R-24), which makes it guide version 2: a Player from before PR #11 refuses the package and the guide alone. The teasers are three clips (Ade hears Ife before he sees her, her thumb in the car, the folded napkin), Ife, Ade and the picture under the caged bulb.

Its guide alone, `na-love-or-juju-guide-2026-10-24.zip` (3,755,683 bytes, SHA-256 `f5153d5b8998366c4bb1cce5e0698d6f0de7c7f9b1845e3baf4f50f492817856`), is on the same release.

**Before it, the 24 October 2026 edition** (list serial 15), the Studio's Export → Arke Player of a copy of the owner's world, with the book: `na-love-or-juju-player-2026-10-24.zip`, 767,521,724 bytes, SHA-256 `1e608147759cf0a947baf477111dbc0dd3f1d2407fdc9d7fcf2f8d232e404330`, on ArkeStudio release `na-love-or-juju-2026-10-24-r1`. Schema 3, world id `na-love-or-juju`: all 26 chapters of *Na love or Juju* as the book, every chapter narrated in the designed Gemini voice Nigerian Woman 2 (11 h 55 m), 361 pictures, Chapter 1's with their Talls (13 of 15: Codex Image's safety filter refused to recompose two close photorealistic portraits of Ife, which keep their wide picture), the key art and the guide. As with the other Tall editions, a Player without P14 refuses the package. Its guide alone, `na-love-or-juju-guide-2026-10-24.zip` (2,048,690 bytes, SHA-256 `c4fa8e6882dd8fd33ba43d9425d1c93d7bf22411bfb23590896901c0ef2eceb6`), is on the same release.

The guide shows fourteen characters and three places. Every character's Essence names what happens to them, so each waits for the last chapter, *Every Day*; each Appearance shows from the chapter that brings them in, and Ife's mother waits for *Ayoka*, which gives Ife's real name. The places show their Look and Atmosphere only. The canon's four open questions stay off. The copy, `D:\ArkePlayerExport-20261024\na-love-or-juju`, left out the world's `.cache` and Bench sessions, which the export does not read.

## Check immediately (P13)

In **Worlds**, press the round **Check for updates** control in the header. It fetches a fresh
catalogue even inside the 24-hour automatic interval, updates the visible list without a restart,
and leaves world downloads to the existing **Update** press. While checking, the control is
disabled and the current worlds remain visible. **Checked** confirms a successful catalogue
check; **Couldn’t check for updates** keeps the current list and permits an immediate retry.
