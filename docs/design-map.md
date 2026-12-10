# Design map

Every frame of the Arke Player design master (`design/Arke Player.dc.html`), the route that shows it, and the file that will draw it. A screen is built when its frames match at the sizes drawn: 390 × 844 for a phone, 844 × 390 turned, 984 × 1092 for a Fold7 open.

## The MVP (built)

| Frame | Screen | Route | File |
|---|---|---|---|
| P8a | First open, before sign-in: gone, Home opens at once (P25) | | |
| P8b, P8d | Home: nothing added; Continue and Added | `/` | `features/home/presentation/home_screen.dart` |
| P8c, P8e | Library, files only (two columns on a Fold) | `/library` | `features/library/presentation/library_screen.dart`, `item_menu.dart` |
| P7a | Adding files | (the picker, then a sheet) | `features/add_file/presentation/add_flow.dart`, `application/file_importer.dart` |
| P6a | Downloads, files only | `/downloads` | `features/downloads/presentation/downloads_screen.dart` |
| P8f | You, before sign-in | `/you` | `features/settings/presentation/you_screen.dart` |
| P7d, P5a–P5c | Audio player, chapters, speed and sleep | `/open/:itemId` | `features/players/presentation/audio_player_screen.dart` |
| P1 rule 8 | The dock | (over the tabs) | `features/players/presentation/dock.dart` |
| P5e | The reader (EPUB) | `/open/:itemId` | `features/players/presentation/reader_screen.dart` |
| P7c | The page viewer (PDF) | `/open/:itemId` | `features/players/presentation/pdf_screen.dart` |
| P3a, P3b, P3e | The film player | `/open/:itemId` | `features/players/presentation/film_screen.dart` |

## After the MVP (designed, not built)

| Frame | Screen | Route | File |
|---|---|---|---|
| P1a | First open, with Sign in | `/welcome` | `features/onboarding/` |
| P1b | Home with shares and worlds | `/` | `features/home/` |
| P1c | Library with worlds | `/library` | `features/library/` |
| P1d | A world, with the dock | `/library/world/:worldId` | `features/world/presentation/world_screen.dart` |
| P1e | A production: audiobook and book | `/library/world/:w/production/:p` | `features/production/presentation/production_screen.dart` |
| P1f | A production: micro drama | `/library/world/:w/production/:p` | `features/production/presentation/production_screen.dart` |
| P2a, P2b | A share link; waiting for the browser | `/share/:token` | `features/sharing/presentation/share_link_screen.dart` |
| P2c | Add | `/add` | `features/add_file/presentation/add_screen.dart` |
| P2d | Checking a package | `/add` | `features/add_file/presentation/add_screen.dart` |
| P2e | A package, ready | `/add` | `features/add_file/presentation/add_screen.dart` |
| P2f | A package, refused | `/add` | `features/add_file/presentation/add_screen.dart` |
| P2g | A share that ended | `/library` | `features/library/presentation/library_screen.dart` |
| P3a, P3b | A film, upright and turned | `/play/:productionId` | `features/players/` (hosted module) |
| P3c, P3d | A micro drama; episodes | `/play/:productionId` | `features/players/` (native feed) |
| P3e | Captions | `/play/:productionId` | `features/players/` |
| P4a–P4c | Interactive: choice, route, ending — built as P18 draws them, natively (below) | `/story/:worldId/:productionId` | `features/stories/` |
| P4d, P4e | Visual novel: a line, the log — built as P18 draws them, natively, and playing itself as P19 draws it (below); P4d's tap to move on is replaced | `/story/:worldId/:productionId` | `features/stories/` |
| P5a–P5c | Audiobook, chapters, speed and sleep | `/open/:itemId` (chapter presses carry `?at=`) | `features/players/` (native audio; ADR 0004) |
| P5d | Audio drama with its transcript | `/play/:productionId` | `features/players/` (native) |
| P5e | A book | `/open/:fileId` or `/play/:productionId` | `features/players/` (native reader) |
| P6a | Downloads | `/downloads` | `features/downloads/presentation/downloads_screen.dart` |
| P6b | You | `/you` | `features/settings/presentation/you_screen.dart` |
| P6c | Adult content | `/library/world/:worldId` | `features/world/` with `features/settings/` |
| P6d | Offline | `/` | `features/home/presentation/home_screen.dart` |
| P6e | Home on a Fold | `/` | `app/shell/adaptive_shell.dart` and Home |
| P6f | An audiobook on a Fold | `/play/:productionId` | `features/players/` |
| P7a | Adding files | `/add` | `features/add_file/presentation/add_screen.dart` |
| P7b | Library · Added, with files | `/library` | `features/library/presentation/library_screen.dart` |
| P7c | A PDF | `/open/:fileId` | `features/players/` (native page viewer) |
| P7d | An audiobook file | `/open/:fileId` | `features/players/` (hosted audiobook module) |

## Worlds to install (P9, built)

P9 joined the MVP on 20 October 2026. The world package is [ADR 0005](decisions/0005-world-packages.md); the install, check and catalogue are `packages/arke_world`. Library and Downloads show installed worlds (P9 rule 6, P6a).

| Frame | Screen | Route | File |
|---|---|---|---|
| P9a | First open, with Install a world | `/welcome` | `features/onboarding/presentation/first_open_screen.dart` |
| P9b | Available — replaced by the Worlds tab (P11a), now Discover (P15a) | `/discover` | `features/worlds/presentation/discover_screen.dart` |
| P9c–P9f, P9h | A world before, while and after it installs; refused; on a Fold | `/world/:worldId`, `/worlds/world/:worldId`, `/library/world/:worldId` | `features/worlds/presentation/world_screen.dart`, `world_widgets.dart`; `features/worlds/application/worlds.dart` |
| P1e (for P9) | A production of an installed world: Play or Continue, Read, Chapters | `…/world/:worldId/:productionId` | `features/worlds/presentation/production_screen.dart` |
| P9g | Home, ending with Worlds and Available | `/` | `features/home/presentation/home_screen.dart` |

## Worlds to explore (P11, built)

SPEC-059 R-17 – R-23, ArkePlayer #2. The guide is a world package's guide document (schema 3), read
by `arke_world`'s `guide.dart`; a guide alone is fetched against the catalogue's pin and kept under
`guides/` (`WorldInstaller.fetchGuide`, `LibraryStore.addGuide`). What a reader has reached is
`arke_world`'s `reach.dart`; what they revealed is kept in `library.json` with their places.

| Frame | Screen | Route | File |
|---|---|---|---|
| P11a | Worlds: In Library, then Available — now Discover (P15a) | `/discover` | `features/worlds/presentation/discover_screen.dart` |
| P11b, P11c, P11i | A world's page, before and after install, then its guide; the head once scrolled; on a Fold | `…/world/:worldId` | `features/worlds/presentation/world_screen.dart`, `guide_widgets.dart` (`GuideSections`); `features/worlds/application/guides.dart` |
| P11d, P11e, P11g | A character, a place, a lore entry | `…/world/:worldId/_guide/:entryId` | `features/worlds/presentation/guide_screens.dart` |
| P11f | Lore, by kind | `…/world/:worldId/_guide` | `features/worlds/presentation/guide_screens.dart` (`LoreScreen`) |
| P11h | Reveal, asked once | (a sheet over the page) | `features/worlds/presentation/guide_widgets.dart` (`askReveal`) |

## A world's newer edition (P12, built)

SPEC-058 R-30 – R-36, ArkePlayer #3. Arke's list is the shipped one or the one fetched from
`arkeWorldsList` (`HostedCatalogue`, at most once a day), whichever has the higher serial
(`newestCatalogue`); an installed world whose fingerprint is not its entry's has an update
(`hasUpdate`, `worldUpdateProvider`). `WorldInstaller.update` downloads and checks as an install,
then replaces as P10, after the world stops playing.

| Frame | Screen | Route | File |
|---|---|---|---|
| P12a | `Update` on the installed world's card, in Discover and Library | `/discover`, `/library` | `features/worlds/presentation/discover_screen.dart`, `features/library/presentation/library_screen.dart` |
| P12b, P12c, P12d, P12f | The world's page: Update, New edition and Space; updating in place; updated; refused | `…/world/:worldId` | `features/worlds/presentation/world_screen.dart`; `features/worlds/application/worlds.dart` (`InstallController`) |
| P12e | Downloads: `Updating · n%` under Worlds | `/downloads` | `features/downloads/presentation/downloads_screen.dart` |

## Check for updates now (P13)

The owner requested manual checks on 22 October 2026. The existing Worlds header gains its
shared round press; automatic checks remain daily. `CatalogueCheckController` waits for any
startup check, forces a fresh hosted-catalogue fetch, then invalidates the shared catalogue.
Failure keeps the list visible and permits an immediate retry. No world downloads automatically.

| Frame | Screen | Route | File |
|---|---|---|---|
| P13a–P13f | Manual check: idle, checking, checked and failed; phone, tablet and desktop — in Discover's head since P15 | `/discover` | `features/worlds/presentation/discover_screen.dart`, `features/worlds/application/worlds.dart`; `arke_world` `hosted.dart` |

## A picture made for the screen (P14, built)

Approved on 23 October 2026 with Studio 235 (SPEC-058 R-37 – R-40, ArkePlayer #8). A listening picture
may name `tall`, the same moment at 9:16. A phone in portrait shows it over the whole screen, cover
fit about the focus, on P14's foot scrim. Everything else shows the Wide picture as P5a and P6f do.

| Frame | Screen | Route | File |
|---|---|---|---|
| P14a, P14b | Audiobook on a phone, a Tall picture, Text off and on | `/open/:itemId` | `features/players/presentation/audio_player_screen.dart`, `picture_of_the_moment.dart`; `features/players/application/listening_plan.dart`; `arke_world` `listening.dart` |

## Discover, a world's kinds, and chapters released over time (P15, built)

Approved on 24 October 2026 with Studio 236 (SPEC-058 R-43 – R-56, SPEC-059 R-24 – R-34). Worlds
became Discover beside Library; a world comes as its edition and a part per release, each pinned in
Arke's list (`CataloguePart`, `CatalogueEdition.parts`) and installed as one (`WorldInstaller.install`
with parts, `installPart`, `LibraryWorld.parts`); a narration plays its edition's chapters then each
part's (`installedListening`, `loadListeningPlan`). A part arrives when the app opens or comes back
(`PartsController`, Wi-Fi only from You), and with a world's Notify on, a daily background check
(`dailyCheckDispatcher`, workmanager) fetches it ahead into `parts-inbox/` and tells of it
(`Notices`, flutter_local_notifications); the app adds it on its next check. Every row was one 16:9
tile, 240 on a phone and 300 on a Fold, until P16 gave rows their own sizes (below).
`test/shoot_discover_test.dart` renders the frames with `SHOOT=1`.

| Frame | Screen | Route | File |
|---|---|---|---|
| P15a, P15b, P15l | Discover: New chapters, Stories, Teasers, Worlds under the chips; on a Fold | `/discover` | `features/worlds/presentation/discover_screen.dart`; `features/worlds/application/discover.dart` |
| P15c, P15d | A world's page by kind, each head counted, one tile | `…/world/:worldId` | `features/worlds/presentation/world_screen.dart` (`_Groups`), `guide_widgets.dart` |
| P15e, P15f | A production released a chapter at a time: schedule, New, each part chapter's day, the next date dashed | `…/world/:worldId/:productionId` | `features/worlds/presentation/production_screen.dart` |
| P15g | Home: Continue with New, the installed worlds' New chapters, Discover | `/` | `features/home/presentation/home_screen.dart` |
| P15h | Library: Worlds with New or Update, then Added, under Discover's chips | `/library` | `features/library/presentation/library_screen.dart` |
| P15i | A new chapter, on the lock screen | (a notification) | `features/parts/application/notices.dart` |
| P15j | Notify, per world, in its ⋯ | (a sheet over the page) | `features/worlds/presentation/world_widgets.dart` (`showWorldMenu`, `setNotify`) |
| P15k | Downloads: a chapter arriving or waiting under Worlds | `/downloads` | `features/downloads/presentation/downloads_screen.dart`; `features/parts/application/parts.dart` |
| (P15 rule 4) | A picture or clip teaser, full screen; a clip with sound | (over the tabs) | `features/worlds/presentation/discover_screen.dart` (`TeaserScreen`) |

## Rows of different sizes and the pill (P16, built)

Approved on 24 October 2026 with calls 14 – 16 (SPEC-058 rev 9). Each row is one size and one shape
and the page mixes rows (`RowSizes`, `rowTileWidth`): the feature, posters, wide tiles, small
posters and a world's band. A poster shows a production's Tall cover, the list's `tall`, bundled
with the app; without one, its Wide whole over its blur (`WholeOverBlur`). The list names the
feature and the band (`Catalogue.feature`, `Catalogue.band`, `listPicksProvider`); without them
`discoverFeature` and `discoverBand` choose. The tabs are a pill floating over the page on a phone
and a Fold, the rail gone; a page gets its room as bottom padding (`footRoom`), the dock floats above
it, and sheets rise on the root navigator so the pill never covers them. `test/shoot_p16_test.dart`
renders the frames with `SHOOT=1`.

| Frame | Screen | Route | File |
|---|---|---|---|
| P16a – P16c, P16f, P16g | Discover: the feature, New chapters wide, Stories as posters, Teasers as small posters, a world's band, Worlds; on a Fold the feature wide | `/discover` | `features/worlds/presentation/discover_screen.dart`, `row_widgets.dart` (`FeatureCard`, `PosterTile`, `WorldBand`, `BandPress`); `features/worlds/application/discover.dart` |
| P16d, P16e | A world's page: Listen and Read as posters, Watch and Play wide, Characters as small upright posters, Places wide | `…/world/:worldId` | `features/worlds/presentation/world_screen.dart` (`_Groups`), `guide_widgets.dart` (`GuideSections`) |
| P16h – P16j | The tabs as a pill; the dock floating above it; on a Fold in the rail's place | (every tab) | `app/shell/adaptive_shell.dart` (`TabPill`), `features/players/presentation/dock.dart` |

## Music (P17, built)

Approved on 24 October 2026 with calls 17 – 20 (SPEC-058 rev 11, R-72 – R-78; SPEC-059 R-37,
R-38). A world's music is a production published alone beside its edition: installed with the
world, arriving later with the parts check (`addMissingParts`), and its `Update` pressed by hand
(`productionUpdateProvider`, `productionInstallProvider`). It has its own group, `TakenAs.music`,
after Listen and never a chip, in square tiles (`SquareTile`, `RowSizes.square`). An album plays in
the audio engine as one queue on one clock (`AudioEngine.openMusic`, `MusicAlbum`), keeping no
place; no library item stands for it, so it never joins Continue. `test/shoot_p17_test.dart`
renders the frames with `SHOOT=1`.

| Frame | Screen | Route | File |
|---|---|---|---|
| P17a | A world's page: `Listen · Music · Watch · Play · Read`, Music as squares | `…/world/:worldId` | `features/worlds/presentation/world_screen.dart` (`_Groups`), `row_widgets.dart` (`SquareTile`) |
| P17b | Discover: a Music row after Stories; a song as a teaser | `/discover` | `features/worlds/presentation/discover_screen.dart` (`TeaserScreen` plays a song's excerpt) |
| P17c, P17h | An album's page; on a Fold the cover beside the title, two columns, More from | `…/world/:worldId/:productionId` | `features/worlds/presentation/album_screen.dart`; `features/players/presentation/music_widgets.dart` (`TrackRow`) |
| P17c | The dock: the track over its album, Next in place of back 15 | (every tab) | `features/players/presentation/dock.dart` |
| P17d, P17e | A song playing: shuffle, previous, next, repeat, Lyrics, Tracks, the Heard in chapter | `/music/:worldId/:productionId` | `features/players/presentation/music_player_screen.dart`; `features/players/application/audio_engine.dart`, `music.dart` |
| P17f | A character's or place's Theme under its Voice | `…/world/:worldId/_guide/:entryId` | `features/worlds/presentation/guide_screens.dart` (`SongRow`) |
| P17g | A story's Music; a chapter holding a song carries a note | `…/world/:worldId/:productionId` | `features/worlds/presentation/production_screen.dart` |
| (R-72) | Downloads: a production package arriving or waiting | `/downloads` | `features/parts/application/parts.dart` (`PartArrival.production`) |

## Interactive stories (P18, built)

Approved on 28 October 2026 with calls 21 – 24 (SPEC-058 rev 12, R-79 – R-88; SPEC-063 R-11 – R-14,
R-26). A story is a production package installed beside its world as music is (`CatalogueProduction.alone`,
`LibraryProduction.story`); one listed in a document version this Player does not read shows `Update app`
and is never fetched. It plays natively (call 22): `arke_world`'s evaluator gives each step, the player
draws it. Where you are is a save in the library's index (`LibraryStore.keepStory`), read and replayed by
`arke_world`'s `StorySave` and `resumeStory`. A clip plays through `StoryReel` (the platform's video player)
and a novel's voice through `StoryVoice` (just_audio); a movie scene's still is its first frame, taken
once by the platform's decoder. A story document carries no captions, so the drawn captions press is
absent. `test/shoot_p18_test.dart` renders the frames with `SHOOT=1`.

| Frame | Screen | Route | File |
|---|---|---|---|
| P18a | A story's page: Continue (Play, Start again), its size and ⋯ with Start over, Your route with Choose again | `…/world/:worldId/:productionId` | `features/stories/presentation/story_production_screen.dart`, `story_widgets.dart` (`RouteRows`) |
| P18b – P18d, P18h | A movie at its shape: 16:9 upright whole at 300, turned filling the height, 9:16 filling the phone, on a Fold the width; the choices, a closed one dashed with its reason; Replay scene | `/story/:worldId/:productionId` | `features/stories/presentation/story_player_screen.dart`, `story_widgets.dart` (`StoryChoices`, `ChoiceCard`); `features/stories/application/stories.dart` |
| P18e | The route sheet: stills at the story's shape, more than five scenes folded, Choose again, Start over | (a sheet over the player) | `features/stories/presentation/story_widgets.dart` (`showRouteSheet`, `RouteRows`) |
| P18f, P18g; P4d, P4e | A visual novel: a beat's Tall picture filling the phone, else its picture whole at the top and the box under it; Log, ⋯; at a choice the last line stays. Its tap for the next, `Auto` and the › in the box are replaced by P19 (below) | `/story/:worldId/:productionId` | `features/stories/presentation/story_player_screen.dart` |
| P4c | An ending: its title and text, the route's stills, Start again, Back to last choice | `/story/:worldId/:productionId` | `features/stories/presentation/story_widgets.dart` (`StoryEndingCard`) |
| P18 rule 7 | `Update app` on a story's tile; a story's tile under Play | `…/world/:worldId` | `features/worlds/presentation/world_screen.dart`, `world_widgets.dart` (`ProductionTile.tag`) |

## A story plays itself (P19, built)

Approved on 28 October 2026 ("Approve all") with calls 25 – 27, beside Studio turn 246, which states
the same first five rules. It replaces P4d's and P18f's tap to move on, P18's `Auto` and the › in the
box. A story opens playing: a visual novel's voiced beat moves on 0.6 s after its voice ends, any other
beat after 1.5 s and 45 ms a character, and a movie plays its clips. A tap shows or hides the controls
and never moves on; they rest after 2.5 s while it plays, and the box never moves as they come and go.
Only a choice of two or more stops it, a closed choice shown with its reason counting as one. A lone
way on — exactly one open option and no closed option shown with a reason, the Studio's definition too
(`StoryStep.loneWay`) — is taken straight through (`takeLoneWays`), with its effects, so the route
replays; the route sheet, an ending's choices and a production's `Your route` show only the choices made
(`storyChoicesMade`), with no `Choose again` for it. Narration is on wherever a story has voices; turned
off, it stays off for that story, kept in its save (`StorySave.narration`, written only when off), and
each beat holds for its reading time. A movie's controls are a film's: they rest in every layout, with
back 10 and forward 10. A sheet over a novel holds it, and the box and the controls under the sheet go.
`test/shoot_p19_test.dart` renders the frames with `SHOOT=1`, and a choice on a Tall picture and turned,
which P19 does not draw: the choices take the transport's place above the box there.

Not as drawn: P19f's captions press is absent, as in P18, since a story document carries no captions;
the top stays under P19h's route sheet, as P4e and P18e draw it under theirs; and P19h's fold keeps the
third last scene in view only because the last choice was made there (P18e's fold keeps the last two).

| Frame | Screen | Route | File |
|---|---|---|---|
| P19a | A visual novel playing, its controls resting: the picture and the box only | `/story/:worldId/:productionId` | `features/stories/presentation/story_player_screen.dart` |
| P19b, P19c, P19g | The controls after a tap: ⌄, the story, ⋯; Narration where it has voices; Back, Play/Pause, Log under the scene's beats; paused; turned | `/story/:worldId/:productionId` | `features/stories/presentation/story_player_screen.dart` (`_Transport`), `story_widgets.dart` (`NarrationSwitch`) |
| P19d | A story without voices: no Narration, every beat read | `/story/:worldId/:productionId` | `features/stories/presentation/story_player_screen.dart` |
| P19e | It stops for a choice of two or more: the last line, the choices, Replay scene and Log | `/story/:worldId/:productionId` | `features/stories/presentation/story_player_screen.dart`, `story_widgets.dart` (`StoryChoices`, `ReplayScene`) |
| P19f | An interactive movie playing: the scene's scrubber, back 10, Play/Pause, forward 10 | `/story/:worldId/:productionId` | `features/stories/presentation/story_player_screen.dart` |
| P19h | The route: a lone way leaves no row and no Choose again; the fold keeps the last choice made in view | (a sheet over the player) | `features/stories/presentation/story_widgets.dart` (`showRouteSheet`, `RouteRows`) |
| P19 rules 3, 4 | A lone way on is taken without stopping; a closed choice with its reason counts toward two | — | `arke_world` `story.dart` (`loneWay`, `takeLoneWays`), `story_save.dart` (`storyChoicesMade`) |

## Graphic novels (P20, built)

SPEC-064 R-50, R-51 and SPEC-058's schema 7. Calls 28 – 31: a `comic` pin of its own; no guided view;
the page kept as a story's place is.

| Frame | Screen | Route | File |
|---|---|---|---|
| P20a | A graphic novel's page: Read or Continue · Page N, its size, Update; Chapters as 2:3 first pages | `…/world/:worldId/:productionId` | `features/comics/presentation/comic_production_screen.dart` |
| P20b – P20g | The reader: a page whole on black; a tap shows ⌄, the book and chapter, Chapters, and `3 of 24` with its progress; right to left; a webtoon's column; zoom; the Chapters sheet | `/comic/:worldId/:productionId` | `features/comics/presentation/comic_reader_screen.dart`; `features/comics/application/comics.dart` |
| P20h | `Update app` on a graphic novel in a version this Player does not read; its tile under Read | `…/world/:worldId` | `features/worlds/presentation/world_screen.dart`; `arke_world` `catalogue.dart` (`alone`, `needsNewerApp`) |

## Worlds first, a world's rewards, episodes (P22 – P24, built)

Calls 37 – 50. Delivery stays as it was: a world is downloaded whole before it plays. Notes: "Worlds first,
a world's rewards, episodes".

| Frame | Screen | File |
|---|---|---|
| P22a – P22c, P22n | Home: a cover whole, Start, Continue first; on a Fold | `features/home/presentation/home_screen.dart`, `features/worlds/presentation/world_shelf.dart` |
| P22d | Worlds, by genre | `features/worlds/presentation/worlds_screen.dart` |
| P22e | An 18+ world in plain view; every way into a title asks once | `features/worlds/presentation/adult_gate.dart` (the routes), `world_shelf.dart` (`mayOpen`), `features/settings/presentation/adult_ask.dart` |
| P22f, P22g | Search over the list and the guides | `features/worlds/presentation/search_screen.dart`, `application/search.dart` |
| P22h – P22k, P22o | A world's page and its tabs, `Story · People · Places · Lore` | `features/worlds/presentation/world_screen.dart`, `guide_widgets.dart` |
| P22l, P22m | Library: `Worlds · Files · Downloads`; Add a file | `features/library/`, `features/downloads/` |
| P23a – P23d | A teaser, full screen, swiped | `features/worlds/presentation/teaser_screen.dart`, `application/teaser_feed.dart` |
| P23e | Someone new | `features/worlds/presentation/someone_new.dart` |
| P23f – P23h | The count, New, New in your worlds | `features/worlds/application/found.dart`, `guide_widgets.dart`, `features/home/` |
| P24a, P24b | A world in episodes | `features/worlds/presentation/production_screen.dart`, `features/players/presentation/episode_rows.dart` |
| P24c – P24j | The upright player, Here, Episodes, Caught up, turned, on a Fold | `features/players/presentation/episode_player.dart` |

Not built, because what it needs does not exist yet:

- **Episodes are chapters** until the Studio's cut turn exists (P24 rule 1), so nothing here groups episodes by chapter.
- **Here shows who the chapter has reached** until the listening document carries the Studio's scene cast (P24 rule 7).
- **A micro drama in the upright frame** (P3c, P3d): `PlayerKind.microDrama` is a stub, and no package format or published title has one.

## A brand-new install and a tablet (P25 – P27, built)

Calls 51 – 53. Sideways is `WindowBands.wide`, 1100; upright is `WindowBands.fold`, as a Fold's layouts. A
tablet held upright takes the Tall picture (call 53), and a Fold open, nearly square, keeps the Wide.

| Frame | Screen | File |
|---|---|---|
| P25a – P25e, P25h | First open: the wordmark, Home at once, people arriving, the first Start, no connection | `features/home/`, `features/worlds/`; `app/app.dart` opens on Home, and `features/onboarding/` is gone |
| P25f | Library, brand new | `features/library/` |
| P25g | You: Theme, dark by default | `features/settings/`, `app/app.dart` (`themeMode`) |
| P26a – P26c, P26s | Home on a tablet | `features/home/` |
| P26d, P26e, P26t | Worlds on a tablet; a sheet at 560 | `features/worlds/`, `app/widgets/shelf.dart`, `features/players/presentation/chrome.dart` |
| P26f, P26g | Search in columns | `features/worlds/presentation/search_screen.dart` |
| P26h – P26n, P26u, P26v | A world in two panes, and its tabs; a character | `features/worlds/presentation/world_screen.dart`, `world_shelf.dart` (`WorldPane`), `guide_screens.dart`, `guide_widgets.dart` |
| P26o – P26r, P26w, P26x | Library and You | `features/library/`, `features/downloads/`, `features/settings/` |
| P27a, P27b, P27q | A teaser's shapes | `features/worlds/presentation/teaser_screen.dart` |
| P27c – P27i, P27o, P27p | An episode, Here and Episodes beside it, Caught up | `features/players/presentation/episode_player.dart` |
| P27j – P27n, P27r | A visual novel, a graphic novel, a book, an album, a song | `features/stories/`, `features/comics/`, `features/players/presentation/reader_screen.dart`, `music_player_screen.dart`, `features/worlds/presentation/album_screen.dart` |

## A title's kind at its corner (P28, built)

Call 54. The owner asked for it and approved it on 8 November 2026. `KindMark` takes a title's
`ProductionKind`; Home's Stories, New chapters and band, and a world's Story tab, pass it. Library holds
worlds and files, not titles, so it has nothing to mark yet. The round takes the tags' tint without the
drawn glass blur: a backdrop blur per poster would read the screen back a score of times a frame.

| Frame | Screen | File |
|---|---|---|
| P28a – P28e | A mark on every title's poster and wide tile, on a phone and a tablet | `features/worlds/presentation/row_widgets.dart` (`KindMark`, `PosterTile`), `world_widgets.dart` (`ProductionTile`), `world_screen.dart`, `features/home/presentation/home_screen.dart` |

## A character, for readers (P29, built)

Call 55. The owner asked for it and approved it on 8 November 2026. arke_world reads guide version 4
(SPEC-059 R-44): a character's and place's `description` and the guide's `story`, the story's end
every public section waits for. The description is first under the hero; the theme, the sections and
With keep their order under it. Waiting sections are one row per chapter they wait for, with their
count, and the story's end reads `After the story`. That gate opens when the story is finished, not
when its last chapter begins (`GuideReach.showsSection`). An older guide, with no story, reads as it did.
Search finds a character or place by its description.

| Frame | Screen | File |
|---|---|---|
| P29a – P29e | A character and a place with a description and one row for the rest; Reveal; finished; a tablet | `features/worlds/presentation/guide_screens.dart` (`GuideEntryScreen`), `guide_widgets.dart` (`GuideDescription`, `GuideProse`, `GateRow`, `askReveal`), `features/worlds/application/search.dart`; `packages/arke_world/lib/src/guide.dart`, `reach.dart` |

## A film, and a series (P30, built)

A film or a series from a world is one title with a page of its own, and the film player knows its
chapters, its titles and what comes after it (P30 rules 1 – 18, SPEC-058 R-104 – R-108). A film is fetched
only by Get, and alone (call 60); watched to its end, it counts as reading its book that far (call 62).

| Frame | Screen | File |
| --- | --- | --- |
| P30a | A series beside the book on its world's page | `features/worlds/presentation/world_screen.dart` (`_StoryHere`, `_StoryListed`) |
| P30b – P30d, P30k | Its page: the cover, the press, episodes, people; a tablet | `features/films/presentation/film_title_screen.dart`, `film_widgets.dart` |
| P30e – P30h | The player: chapters in the bar, Skip titles, the chapters listed | `features/players/presentation/film_screen.dart`, `features/films/presentation/chapter_strip.dart` |
| P30i, P30j | The end: the next episode, or Caught up | `features/films/presentation/film_end.dart` |

What a film is and where it stands is `features/films/application/films.dart`; its document is
`arke_world` `film.dart`, held to the Studio's by the fixtures in `packages/arke_world/test/fixtures/film`.
The trailer plays in the film player, not as a teaser's page: it is a film's own, with nothing to swipe to.

## A world already in Library (P10, approved, not built)

SPEC-058 R-21, with adding a world package from a file (ArkePlayer #1). Not built.

| Frame | Screen | Route | File |
|---|---|---|---|
| P10a, P10b | Another edition: Replace; the same edition: Already in Library | `/add` | `features/add_file/presentation/` |

## Rules already in code

| Rule | Where | Test |
|---|---|---|
| P16 rule 9, call 16: the tabs a pill, 358 × 64 on a phone and 520 on a Fold, in place of P1 rule 3's bar and P6 rule 5's rail | `app/shell/adaptive_shell.dart` | `test/shell_test.dart` |
| P11 rule 1, P15 rule 1: five tabs, Discover second | `app/shell/adaptive_shell.dart` | `test/guide_test.dart` |
| P11 rule 7, SPEC-059 R-20: a chapter is reached once its start is passed, heard or read; Reveal shows a production up to that chapter | `arke_world` `reach.dart`, `arke_library` `store.dart` | `guide_test.dart`, `store_test.dart`, `test/guide_test.dart` |
| P1 rule 6, P15 rule 3, P17 rule 2: Listen · Music · Watch · Play · Read, empty groups absent; Music under the Listen chip | `features/production/domain/production_kind.dart` | `test/domain_test.dart`, `test/music_test.dart` |
| P17 calls 19 and 20: lyrics as written, by stanza, without structure tags; a song keeps no place | `features/players/application/music.dart` (`lyricStanzas`, `MusicAlbum.asItem`) | `test/music_test.dart` |
| SPEC-058 R-72: production packages installed beside the edition, arriving later, updated when pressed, carried to a new edition | `arke_world` `install.dart`, `catalogue.dart`; `arke_library` `store.dart` (`addProduction`) | `production_install_test.dart`, `test/music_test.dart` |
| SPEC-058 R-82, R-83: a story installed as a production package only in a version this Player plays; `Update app` otherwise | `arke_world` `catalogue.dart` (`alone`, `needsNewerApp`), `install.dart` | `story_install_test.dart`, `story_test.dart`, `test/story_test.dart` |
| SPEC-058 R-85, R-86, R-88: closed choices, Choose again, where you are replayed, Start again on a broken route | `arke_world` `story.dart`, `story_save.dart`; `arke_library` `store.dart` (`keepStory`) | `story_save_test.dart`, `store_test.dart`, `test/story_test.dart` |
| P19 rules 1 – 5, calls 25 – 27: a story plays itself; a tap never moves on; a lone way taken and left out of the route; Narration off kept for the story; a movie's back and forward 10 | `arke_world` `story.dart` (`loneWay`, `takeLoneWays`), `story_save.dart` (`storyChoicesMade`, `StorySave.narration`); `features/stories/presentation/story_player_screen.dart` | `story_test.dart`, `story_save_test.dart`, `test/story_test.dart` |
| P20 rules 3 – 8: a page never cropped; a tap never turns; a swipe turns the way the book reads; a webtoon scrolls; the page kept | `arke_world` `comic.dart`; `features/comics/` | `comic_test.dart`, `test/comic_reader_test.dart` |
| P16 rule 1 (replacing P15 rule 10): each row one size — the feature 358 × 476, posters 172, wide 240, small posters 112; on a Fold 424 high, 260, 300, 160 | `features/worlds/presentation/row_widgets.dart` (`RowSizes`), `world_widgets.dart` (`rowTileWidth`) | `test/discover_test.dart` |
| P16 calls 14 and 15: a production's Tall cover; the list's feature and band | `arke_world` `catalogue.dart`; `features/worlds/application/discover.dart` | `catalogue_test.dart`, `test/catalogue_test.dart`, `test/discover_test.dart` |
| SPEC-058 R-52: a chapter a part brought after install is New until it plays | `arke_library` `shelves.dart` (`newChapters`, `placeIsNew`, `worldHasNew`) | `part_install_test.dart`, `test/discover_test.dart` |
| P2 rule 6: every asset checked before play | `arke_publication` `verify.dart` | `verify_test.dart` |
| P2 rule 8: unknown profiles refused | `arke_publication` `manifest.dart` | `manifest_test.dart` |
| P6 rule 3: device settings and their defaults | `features/settings/domain/device_settings.dart` | `test/domain_test.dart` |
| P7 rules 1–3: formats, their players, DRM refused, `Add N` | `arke_publication` `probe.dart`, `features/players/domain/player_kind.dart`, `features/add_file/domain/added_file.dart` | `probe_test.dart`, `test/domain_test.dart` |
