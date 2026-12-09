# Arke Player · design master notes

Drawn and approved by the owner on 20 October 2026 (P1–P6, then P7 on request). Asked: a new mobile application,
Arke Player, where people play productions from worlds shared in Arke and upload packaged Arke
worlds to play, reusing the player designs already in the Studio master, drawn as a new file in
the design-system folder.

`Arke Player.dc.html` is that file. It was drawn in ArkeStudio's `design-system/` beside
`Arke Studio.dc.html` and moved here, to `ArkePlayer/design/`, on 20 October 2026. It keeps the Studio
master's document chrome (frozen in `dv-chrome.css`) and has its own turns. Turns are
P1, P2… and frames P1a… so an issue or commit citing one never collides with a Studio turn number.

## The shape, in one paragraph

The Player plays **publications** — frozen editions with their own manifest (SPEC-048) — and never
a world's source. Things arrive two ways: a **share** through an Arke account, which streams until
downloaded, or a **file** added from the phone — an Arke package, checked file by file against
its manifest before it plays, or a standard file (EPUB, PDF, CBZ, M4B, M4A, MP3, MP4, MOV),
opened and read before it is added (P7). Four
tabs: Home (Continue, New, Worlds), Library (every world, Shared and Added), Downloads, You. A
world's page groups its productions by what a person does — Watch, Play, Listen, Read. A
production's page is Studio 199's show page on a phone. The players are the Studio's own modules
(156 interactive, 174 visual novel, 186/211/212 audiobook), so a package plays the same in a
browser and in the Player; the Player adds its close and the phone's media session around them.

## What is drawn

| Frame | Screen |
|---|---|
| P1a | First open: the wordmark over a world's picture, Sign in with Arke ↗, Add a file |
| P1b | Home: Continue, New, Worlds |
| P1c | Library: All · Shared · Added, a card per world, + |
| P1d | A world: the hero, its logline, Watch and Play; the dock playing an audiobook |
| P1e | A production: an audiobook with its book — Continue, Read, the download, Chapters |
| P1f | A production: a micro drama — Continue · Episode 13, Episodes as 9:16 thumbnails |
| P2a | A share link opened while signed out |
| P2b | Waiting for the browser |
| P2c | Add: Choose files, Paste a link, and the formats it takes as one data line |
| P2d | Checking a package: 212 of 418 files |
| P2e | A package, ready: what is inside, the space, Add to library |
| P2f | A package, refused: 3 files do not match |
| P2g | A share that ended: No longer shared, Remove |
| P3a | A film held upright |
| P3b | A film turned (844 × 390) |
| P3c | A micro drama as a feed |
| P3d | Episodes: numbered tiles, 1–20 · 21–40 |
| P3e | Captions: the publication's text tracks, Size |
| P4a | An interactive movie: the choice (156i in the Player) |
| P4b | The route |
| P4c | An ending |
| P4d | A visual novel: a line (174g in the Player) |
| P4e | The log |
| P5a | An audiobook: picture, Slow push, two-line Text, the transport |
| P5b | Chapters |
| P5c | Speed and sleep |
| P5d | An audio drama with its transcript |
| P5e | A book, with Listen |
| P6a | Downloads |
| P6b | You |
| P6c | Adult content, off |
| P6d | Offline |
| P6e | Home on a Fold7 (984 × 1092), the tabs as a rail |
| P6f | An audiobook on a Fold7 |
| P7a | Adding files: three read, one refused as Protected file, Add 3 |
| P7b | Library · Added: an added world, then Files |
| P7c | A PDF in the page viewer |
| P7d | An audiobook file (M4B): its cover, its chapter markers |
| P8a | First open, before sign-in: Add a file only |
| P8b | Home, nothing added |
| P8c | Library, files only: kind chips, rows |
| P8d | Home with files: Continue, Added |
| P8e | Library on a Fold, files only, two columns |
| P8f | You, before sign-in |
| P9a | First open, with Install a world |
| P9b | Available: a world card with its count and size |
| P9c | A world before it is installed: Install · 386 MB, Inside, Space |
| P9d | Installing: Downloading · 162 MB of 386 MB, Cancel |
| P9e | Not installed: No connection |
| P9f | The Undersong installed: one production at the full width |
| P9g | Home, ending with Available |
| P9h | A world to install, on a Fold |
| P10a | A package of a world already in Library, another edition: In Library, Space, Replace |
| P10b | The same edition: Already in Library, Open |

## Added after the first review (P7)

The owner, on seeing P1–P6: support uploading the formats the industry already uses, such as PDF
and EPUB. P7 draws it. Standard files are not worlds: they sit under Library's Added as Files,
open straight into the players already drawn (EPUB in P5e's reader, audio in the audiobook
player, video in the film player) and a new page viewer for PDF and CBZ. DRM-protected files are
refused by name (`Protected file`); MOBI/AZW, DOCX and plain text are not opened. P1a and P2c
were relabelled in place — `Add a package` became `Add a file`, and the sheet takes several files
and lists the formats as one data line — since nothing was merged yet.

## Worlds to install (P9)

The owner, on 20 October 2026: let the Player show worlds that can be installed; one demo world
exists. Approved as drawn the same day. P9 draws it with no account, beside P8's states: a second press on first open
(`Install a world`), an `Available` page and a section at the end of Home, a world's page with
`Install` and what is inside, the download and check in place of the press, refusals in one
clause, and the installed world, whose one production is shown at the full width.

The demo is The Undersong: The Ledger of Nights, 16 chapters with narration for 12 (3 h 49 m),
from the Studio's own EPUB and M4B, packed as `the-undersong-player-2026-10-20.zip` (182 MB) and
published on ArkeStudio release `undersong-2026-10-19-r3` beside the Studio's Sample world. That
1.6 GB download is the editable world, a world's source, and the Player never opens one. The
frames' size (386 MB) and file count are samples.

## A world's newer edition (P12)

The owner, on 22 October 2026: if an audiobook is updated in the Studio, does the Player see it and
offer the download? Only from a file (P10). A world installed from Arke's list never shows a newer
edition: the list ships with the app, names no edition, and leaves Available once a world is
installed. P12 draws the answer, approved as drawn the same day with calls 8 and 9: Arke's list fetched as well as shipped, each entry
naming its edition; `Update` on the world's card and page; the download and check in place of the
press, the installed edition playing until the new one is checked; and P10's Replace underneath,
places kept by chapter. Updates are pressed, never automatic.

## A picture made for the screen (P14)

The owner, on 23 October 2026: on a phone the listen screen letterboxes a wide picture into the top
62% (P5a), and the picture should fill the screen. The owner chose pictures made in more than one
shape over cropping one: the Studio makes a moment's picture Wide (16:9) and Tall (9:16), the Tall
from the Wide (Studio 235), and the package carries both. P14 draws the phone in portrait with a
Tall picture over the whole screen, Text off and on; everything else shows the Wide picture as
before, and a package without Tall pictures plays as today. The Tall sample in the frames is
real: The Undersong's p004, Maren at the ledger, made at 9:16 with its 16:9 picture as the
reference (`assets/maren-ledger-tall.jpg`). Approved as drawn by the owner on 23 October 2026, with
Studio 235; SPEC-058 is amended for the package next.

## Discover and chapters released over time (P15)

The owner, on 24 October 2026: should Worlds become Discover, showing worlds, their productions and
other things made for them; and a world may release its story a chapter at a time to bring its
audience back, so how is that shown? Also asked: a world's page with several kinds of production, a
micro drama among them. The owner approved five recommendations the same day, and P15 draws them:

- Discover is what you can get, and Library is what you have.
- Discover leads with productions and new chapters.
- Teasers are the author's choice.
- A new chapter comes on its own over Wi-Fi.
- Notifications are the phone's own, per world.

The real cost of a serial was delivery: a 20 MB chapter meant re-downloading a 360 MB package. So a
world becomes a base plus one part per release, each pinned as a package is. The author's half is
Studio 236: releasing a chapter as a part, and choosing teasers.

On first review the owner found the rows unkempt: each section had its own tile width, a character
teaser was a portrait card, and the micro drama was an upright tile beside the film. So every row
now takes one tile (rule 10), 16:9 and 240 wide on a phone, 300 on a Fold, which is the width of a
world's card in a row. A micro drama's upright episodes stay on its own page.
Approved by the owner on 24 October 2026, with the one tile and calls 11–13. Built the same day in ArkePlayer PR #11 (Studio half: ArkeStudio PR #2173); not built: a clip's moving loop in Discover's row, and the daily background check on iOS.

Legend of Dumah, The Red Quiet and Embers of the Fallen are Arke's worlds on Available, their
pictures recompressed from the app's own list (`apps/arke_player/assets/worlds`). The Undersong's
six productions are P1's sample. Chapter dates, schedules and episode counts are samples.

## Rows of different sizes (P16)

The owner, on 24 October 2026, with screenshots of Netflix's Home on a phone and a tablet: the
boxes of different sizes are great, with emphasis on some titles. That reads against P15's one
tile, but Netflix never mixes sizes inside a row. It changes the size from one row to the next,
and P15's first draw had mixed them inside a row. So P16 keeps each row to one size and one shape
and lets the page mix rows: a feature, posters, wide tiles, small posters and a world's band.

Netflix's posters are upright, and Arke's covers are all wide today. A poster therefore needs a
production's Tall cover, made in the Studio as a moment's Tall picture is (call 14). Until a
production has one, its poster shows the Wide cover whole over its own blur, because the owner
chose making shapes over cropping in P14. Characters gain the most: a portrait stays upright
instead of being cut to 16:9.

Na Love or Juju is Arke's world as published (list serial 16). Its poster is the book cover that
sits in the middle of its published wide cover, cut out at 480 × 720, and its characters are the
Studio's `nloj-*` portraits. The Ledger of Nights' Tall is P14's `maren-ledger-tall.jpg`. The Bell
Watch and The Red Quiet use pictures that are already upright. Every other poster shows the fallback.

Approved by the owner on 24 October 2026, with calls 14 and 15: "We need to support upright. It
seems to be an industry norm. But we can always mix and match." In the same message they asked to
see the pill, so P16h – P16j draw it. On a phone, the page runs under the pill to the foot. A
playing chapter's dock floats above the pill. On a Fold, the pill takes the rail's place, which
gives the page the full width. Seeing it, the owner chose the pill: "Pill is a better design."
Built the same day in ArkePlayer PR #14. Not built: a Tall cover in the package — the list's,
bundled with the app, is the one there is until the Studio's Publish makes one.

## Music (P17)

The owner, on 24 October 2026, asked how music would be shown within a world if it were
supported as a production, or just an artifact. They said "Yes" to the recommendations, and P17
draws them:

- Music is a production: Album, Single or Soundtrack. A song is never a loose take, because only a
  production has a cover, a size and a place in Arke's list.
- It has its own group after Listen, and a Discover row, under the `Listen` chip.
- Its tiles are square, as album art is everywhere, so its rows keep P16's one shape per row.
- It plays in the audio player, with the cover in place of the moment's picture.
- A track says where it is heard and whose theme it is, and a song can be a teaser.

Studio 238 draws the author's half.

The samples are The Undersong's: Songs of the Drowned Quarter (an album of 9 tracks), Saltmouth Bells
(a single), and The Bell Watch — Soundtrack. Their covers are nearly square pictures already in this
master. The track names, lengths and lyrics are samples, written for this turn.

The owner then asked whether a music production should have a Bench of its own and an editor of
its own. Studio 238 gained three frames: a track's composer and takes, a light track editor whose
sections can later time the Player's lyrics, and the album's sequence. The owner approved P17 and
Studio 238 as drawn on 24 October 2026 ("Approved."), with calls 17–20.

Built on 25 October 2026 in ArkePlayer PR #19 (SPEC-058 R-72 – R-78, slice 13). Not built: the ⋯
that P17c and P17d draw at the top of the album and the player, for which no rule names a use, and
a soundtrack's production on Discover before it is installed, because Arke's list does not say
what a soundtrack is for (`Soundtrack · The Undersong` until then).

## Interactive stories (P18)

The owner, on 28 October 2026, asked whether the interface for interactive stories had been
designed. P4 had, on 20 October, but it was never built. It predates the pill, the rows, the picture
shapes and the Studio's remembered choices (SPEC-063, Studio 240). It also cropped a 16:9
interactive movie to fill an upright phone, where P3a letterboxes a film. The owner said "Draw it",
and P18 brings P4 up to date:

- A story plays at the shape it was made in. Upright, a 16:9 movie sits whole with its choices
  under it; turned or on a Fold, two choices sit side by side; a 9:16 movie fills the phone.
- Choices are full width where the thumb is. Three or more are always one list, as in the Studio's
  player.
- A choice an earlier choice closed shows only when the author wrote a reason for it, dimmed and
  with a dash for its number. The facts a story remembers are never shown.
- `Choose again` takes back everything after that choice, what the story remembers included.
- A visual novel's beat uses its Tall picture upright when it has one, as an audiobook's moments do.

It also proposes how a story reaches a phone (calls 21 – 24): as its own production package with
one story document compiled from the Studio's routing, played natively with its rules held to the
Studio's by shared fixtures. The Studio exports stories only as a web folder today, and SPEC-063
leaves an Arke Player format out of scope.

The production P18 is for is The Red Quiet: First Contact (202 scene variants, 201 choices, five
families of ending). The samples stay The Undersong's: Low Water and The Lantern Road from P4, and
Ring Once, a 9:16 movie drawn on Odile's picture. Its scene names, choice labels and the reason are
samples, written for this turn.

The owner approved P18 as drawn on 28 October 2026 ("Approve"), with calls 21–24.

## A story plays itself (P19)

The owner, on 28 October 2026, after playing First Contact: "Whenever an option is provided to the
user it must be at least two as a minimum", and "The interactive story should play like a video,
going through the video with optional narration and only pausing when an option is displayed. There
should not be a need to tap to move forward." The design said the opposite, and the build followed
it: P4d's tap moved on, P18's `Auto` was a toggle off by default, and nothing kept a lone option off
the screen, so First Contact showed `1 Several weeks later` as its only button.

The owner approved P19 as drawn on 28 October 2026 ("Approve all"), with calls 25–27 and Studio turn 246. Its first five rules are shared with a Studio turn drawn the same day, so the
author's preview and the Player agree:

1. **A story plays itself.** A visual novel moves from beat to beat on its own: a voiced beat when
   its voice ends, an unvoiced beat after 1.5 s + 45 ms per character (the timing P18 shipped with
   `Auto`). An interactive movie already plays its clips. A story opens playing.
2. **No tap moves on.** A tap shows or hides the controls, as a film's do: Play/Pause, Back (the
   previous beat), Log, and Narration where the story has voices. `Auto` is gone.
3. **It stops only for a choice of two or more.** A closed choice shown with its reason counts as
   one of the two.
4. **A lone option is never shown.** When only one way on is open, the story plays straight through,
   with no pause and no label.
5. **Narration is optional.** On where a story carries voices; off, or without voices, each beat
   holds for its reading time. The control shows only when the story has voices.

The Player's own rules place the controls (P19b, P19c, P19g), keep the box still when they come and
go, give an interactive movie a film's transport (P19f), and leave a lone way out of the route
(P19h): it is still taken, with what it sets, so a route replays, but it has no row and no
`Choose again`.

The samples are P18's. The Lantern Road is voiced; The Red Quiet's First Contact is not (its package
holds 64 pictures and no audio), so it draws the story without Narration (P19d), its choice of two
(P19e, scene 5) and its route (P19h). Its lines, scene names and choice labels are the author's own.
In First Contact, scene 3's first line already reads "Several weeks later.", so playing through the
lone way loses nothing there. The shipped player waits 0.6 s after a voice ends before the next beat;
P19 keeps that as part of "when its voice ends".

## A graphic novel, read with its own controls (P21)

The owner, on 30 October 2026, reading the published Ledger of Nights, drawn on a Fold7: "Graphic
novel UI is broken. We need to revisit the UX thoroughly", then "We need a designed cover for this
story. Also the player only shows the top half with no way to control the navigation of the story."

What was wrong, against P20 as built:

- The book opened blank: the Player's installer dropped the production's `comic`, so the page had a
  title and nothing to open. A fault, mended in ArkePlayer PR 39, not a design question.
- No cover. Discover's poster showed the world's key art; the book's page used P20a's wide hero,
  which cut page 1 to a band through the middle panels.
- Before it was on the phone, pressing the book did nothing, and Discover opened its world.
- The reader opened on a page with nothing on it, a tap waited ~300 ms for a possible double-tap,
  only a swipe turned, and the controls had no back or next.
- A Fold open showed one 2:3 page with black either side.
- Chapters were 110-wide page tiles whose lettering could not be read.

P21 answers each (rules 1 – 9) and asks calls 32 – 36. Its pages are the published package's own,
scaled to 512 × 768 (`ledger-drawn-p0001.jpg` …). The cover, `ledger-drawn-cover.jpg`, is a
stand-in, page 8's harbour with the title set over it, for the one to be made in the Studio.

## Worlds first, a world's rewards, episodes (P22 – P24)

Approved by the owner with P25 – P27 on 7 November 2026: "All approved. Lets go ahead with the build."

The owner, on 7 November 2026, of "pocket saga with an emphasis on worlds", then: "Lets leave delivery
and work on the design turns". Pocket Saga is Pocket FM's short-drama app, seen only through its store
listing and screenshots: a picture and one press, a side rail on an upright player, episode lists with
Resume, daily drops, coins and wait timers. These turns take the pace and leave the look, the coins and
the counts. Arke's pictures on a black ground already do more than a brand colour would.

The review that led here is one sentence: Arke Player has far deeper worlds and is far slower to get
into. It opened on a choice between a file and an install, a world's page was a shelf of formats with
the world at its foot, browsing was by format, and nothing played before a whole world was on the phone.

**What is real.** Everything in these frames is Arke's list as published, serial 49, read by HTTP range
from the public packages, not installed: covers, names, sizes, and each guide's people and counts. The
words on Juju's pictures are its chapter 1, and who waits for which chapter is its guide. **What is a
sample:** genres, and every age but Juju's `18+`, which is the owner's (the list has neither), episode cuts and titles, Maren's voice line, the
Ledger's next date, and the chapters marked New.

**What the guides showed.** The Undersong has 15 characters, 12 places and 10 lore; Legend of Dumah 6, 8
and 4; The Red Quiet 7 and 2; Embers of the Fallen 8 and nothing else; Na Love or Juju 14 and 3. So an
empty tab must be absent. Only Juju has teasers, six, so a feed of teasers alone would be nearly empty,
and P23 fills it with each world's open people and places (call 46).

**Delivery is left as it is**, at the owner's word. `Start` downloads the whole world, so it keeps its
size on the press. A published package does answer range requests (Juju's 1,145 stored entries indexed in
1.2 s and 1.9 MB, chapter 1 is 31.5 MB of 1,107 MB), so starting without the whole is possible on
today's host; AONIK's public asset route turns ranges off, and AONIK Spec 100 leaves them for later.
When that is decided, `Start` loses its size and nothing else here changes.

**Owed, none of it drawn here:**

- A Studio turn for cutting a chapter into episodes (call 48), which the listening document must carry.
- The listening document carrying the Studio's scene cast (SPEC-044), for Here to be exact (P24 rule 7).
- Arke's list carrying `genres`, `age` and a title to start from (calls 39, 41, 42). AONIK and the Studio
  already collect `audience` and `ageRating` at submission; neither reaches the list or the Player.
- A Tall cover for First Contact, the one published title without one (call 38).
- How Arke earns (call 50).
- The app's own store rating, which has to allow for 18+ covers in plain view (call 42). Not checked.

## A brand-new install (P25)

The owner, on 7 November 2026: "Keep both themes but leave dark as default", and "show a brand new install
state". Home is whole on the first frame because the list, its covers and its key art ship with the app; a
world's guide arrives after, and what has not landed is simply absent. A dark default needs a way out, so
Theme comes to You, Dark and Light only. Following the phone was today's behaviour and could be a third
choice; it is left out as the simpler start. In the app this is a stored setting read by `themeMode` in
`app/app.dart`, which today is unset and follows the phone.

## A tablet (P26, P27)

The owner, the same day: "show me the designs for the tablet view for all the pages". A tablet has only had
the Fold's layout, because `RowSizes` and every screen ask one question, width at least 600. `WindowBands.wide`,
1100, is defined and unused. So upright a tablet is the Fold's band, and sideways is the new work: a world's
page in two panes, Search in columns, what was a sheet beside the picture. Frames are 1280 × 800, a common
Android tablet; an iPad's 1180 × 820 is the same band. Upright, every page is drawn but the players' sheets,
which follow P27p. The older players (P19, P21, P5, P17) are drawn sideways once each, on their existing rules.
Not drawn: an 8-inch tablet, a keyboard, picture in picture, an interactive movie's choice (P18h's holds).

Arke Studio's Bench was offered for new pictures; none was needed. Every picture is published art.

## A title's kind at its corner (P28)

The owner, 8 November 2026, asked for a corner badge on the story pictures to say their kind. Drawn for
approval and approved the same day.

- **The mark:** an icon in a round of glass at a title's top right, 26 across (22 on a small poster), in
  the overlay's ink in either theme. The word stays in the line under every title, so the icon is
  learned from it.
- **The set:** Audiobook headphones, Book an open book, Graphic novel panels, Interactive movie a forking
  arrow, Visual novel a speech bubble, Micro drama an upright screen, Film a clapperboard, Audio drama a
  microphone. A title of two kinds takes the one it plays as.
- **Where:** every title's poster and wide tile. Never world covers or cards, characters, places,
  teasers, Continue, Search's rows, or music's squares.
- **Built:** `KindMark` (`row_widgets.dart`) takes the `ProductionKind`, and `PosterTile` and
  `ProductionTile` draw it; a `SquareTile` never does. The app's round is the tags' tint, without the
  backdrop blur the frames draw, so a row of posters does not read the screen back once each.

## A character, for readers (P29)

The owner, 8 November 2026: the character page shows what the author used to make the story, not what a
reader wants. Na Love or Juju's guide opens each character's Appearance from the start, a brief written
for the picture model, and holds their Essence until the last chapter because it gives the ending away.
Approved by the owner the same day, with calls 55–58; the Studio's half is Studio turn 274.

- **A description:** the author's words for a reader meeting them, up to 400 characters, first under the
  hero with no heading, shown to everyone the moment the character is. It is written in the Guide for
  this page and never comes from a sheet.
- **After the story:** every public section waits for the end of one title the author names, all at
  once, in one row with Reveal. No section waits for a chapter of its own any more; an entry still does.
- **Places** follow characters. Lore is unchanged.
- **Building it:** the guide document gains a description per character and place and the story's last
  chapter, so it is a new guide version. `GuideEntryScreen` (`features/worlds/presentation/guide_screens.dart`)
  draws the description and one gate in place of `GuideProse`'s per-section gates.

## A film, and a series (P30)

The owner, 9 December 2026: "Yes, design it", after Episode 1 of Na Love or Juju was published as an
interactive movie of one scene, the only way the Player had to carry a film. Approved by the owner the same day, with calls 59–62.

| Frame | What it shows |
| --- | --- |
| P30a | Its world: the series beside the book |
| P30b | Its page: the cover, and one press |
| P30c | On the phone, further down |
| P30d | Later on: watched, in hand, new, and still to come |
| P30e | Playing, held upright: its chapters in the bar |
| P30f | Turned: the titles, and a way past them |
| P30g | Turned: a tap |
| P30h | Chapters, over the film |
| P30i | The end: the next one plays |
| P30j | The end, with none to come yet |
| P30k | A tablet: the cover at the left |

- **What is real:** Episode 1's cover (without its "Episode One"), stills, chapter times and 577 MB. Episodes 2
  to 4 and the date are samples, on the book's own pictures. The caption is a line of Episode 1's, but the
  episode carries no captions yet.
- **Today:** a title's package is fetched with its world and the film ends on the story player's End card.
- **Building it:** schema 8, one film document to a package, beside schemas 6 and 7; the list gains a title's
  episodes. `film_screen.dart` plays only added files and wants chapters, the titles' span and an end. Turned, it
  spreads the upright row across the foot, and P3b's row is what was approved. It stands on the overlay's
  near-black, which shows a letterboxed film's own bars as a box, so it wants black.

## Calls for the owner

1. **When a share ends, its downloads go too.** Drawn so (P2g). The alternative — keeping
   downloaded copies — contradicts the owner having stopped sharing; a package added from a file
   is the person's and is never removed.
2. **The Player runs the Studio's web player modules inside a native shell.** Drawn so (P3). It
   keeps 156's one-player rule — what is previewed is what is played — at the price of a web view
   inside the app; the shell supplies the lock screen, background audio, picture in picture and
   casting.
3. **A world package is the file people add**: a ZIP of a world's name, logline and key art and
   its publications, each with its own `publication.json`. Its extension (the frames say
   `.arke`) and schema are owed to SPEC-048 before it is built.
4. **The Studio's Share sheet** — who a world is shared with, and which productions — is a turn of
   its own in the Studio master.
5. **The worlds to install ship with the app.** Drawn so (P9), approved with it. Each is pinned by its package's
   address and SHA-256, as the Studio pins its Sample world, so the list shows offline and needs
   no Arke cloud; a catalogue served by the cloud can replace it.
6. **The Undersong is published as a world package** (182 MB, ADR 0005). Its format is owed to
   SPEC-048.
7. **Whether P9 joins the MVP.** The MVP left world import out; P9 needs no account.
8. **Arke's list of worlds is fetched as well as shipped** (P12, approved): from one Arke
   address over HTTPS, at most once a day, the list in the app as the floor, so a newer edition
   shows without an app update. Each entry stays pinned by length and SHA-256.
9. **An update downloads only when pressed** (P12, approved). A world is the person's, and a
   new edition can change what they are partway through; `Wi-Fi only` applies to it.
10. **A moment's picture comes Wide and Tall** (P14, approved). The Tall is made in the Studio
   from the Wide; a phone in portrait shows it over the whole screen, a tablet, a Fold and a phone
   turned show the Wide. No setting in the Player: the shape follows the screen.
11. **Worlds becomes Discover** (P15, asked and approved 24 October 2026). Discover is what Arke offers, and
   Library is what is on the phone. Discover leads with productions and new chapters, and its
   teasers are the author's choice.
12. **A world comes as a base and a part per release** (P15, approved). A new part comes on its own over
   Wi-Fi, because a part only adds. A new edition still waits for Update (call 9 holds for
   editions).
13. **A new chapter is notified by the phone itself** (P15, approved). Notifications are per world, off
   until turned on, and come from the daily check of Arke's list, so they need no account and no
   server.
14. **A production's cover comes Wide and Tall** (P16, approved). The Tall is made in the Studio
   from the Wide, as a moment's is (Studio 235). Posters and a phone's feature show the Tall, and a
   production without one shows the Wide whole over its blur. The Studio half needs a turn of its own.
15. **Discover's feature and band are named in Arke's list** (P16, approved), one line each. With
   neither named, the feature is the newest release and the band the newest world.
16. **The tabs as a pill** (P16h – P16j, chosen by the owner). Netflix floats its tabs as a pill
   over the page on both a phone and a tablet. The pill replaces P1's bar and P6e's rail.
17. **Music is a production** (P17, asked and approved 24 October 2026): Album, Single or
   Soundtrack, with its own group in a world, never a loose take.
18. **A music cover is square** (P17, approved), 1:1 at 1024 × 1024, the fourth picture shape.
19. **Lyrics are shown as written** (P17e, approved). They are not timed to the song; timing waits
   for the sections a track keeps in the Studio (238 call 8).
20. **A song keeps no place** (P17, approved). It starts from its beginning and never joins
   Continue, because a song is heard again rather than finished.
21. **A story is a production package** (P18, approved). An interactive movie or visual novel comes
   as its own package, holding one story document compiled from the Studio's routing with its clips
   or pictures. The Player says which versions of that document it reads, and Arke's list offers a
   story only to a Player that can read it.
22. **Stories play natively** (P18, approved), their rules written again in Dart and held to the
   Studio's by shared fixtures: every route of First Contact replays through both and must reach
   the same scenes and facts. This revises call 2 for stories. Hosting the Studio's web player is
   the alternative, with one engine but a web page's controls, offline files and lock screen.
23. **A closed choice shows only with the author's reason** (P18d, approved), and a listener is
   never shown the facts.
24. **Export → Arke Player for stories is a Studio turn** (approved), drawn next.
25. **A story plays itself** (P19, approved at the owner's direction, 28 October 2026). It stops only
   for a choice of two or more, a closed choice shown with its reason counting as one. A tap shows
   its controls and never moves on. A lone way on plays straight through, with no pause, no label and
   no row in the route. This withdraws P4d's tap and P18's `Auto`.
26. **Narration stays off for that story** (P19b, approved). It is on wherever a story has voices;
   turned off, it stays off for that story on this device, kept with where you are. The alternative
   is one setting for every story, in You beside Captions; then a story with voices could open
   silent, against rule 5.
27. **An interactive movie's controls are a film's** (P19f, approved), P3a's back 10 and forward 10
   included. Rule 2's list is the visual novel's: a movie has no beats, Log or Narration.
32. **A graphic novel's cover is its Tall cover** (P21a, approved 30 October 2026): 2:3, made in the
   Studio with its title lettered, pinned with the list. Until it has one, its first page whole.
33. **A tap at an edge turns** (P21f, approved). The outer 30 % each side turns, the middle shows the controls,
   and double-tap zoom goes so a tap answers at once; pinch zooms. This revises P20 rule 4.
34. **A Fold open shows two facing pages** (P21h, approved), 1 and 2 first. The alternative is page 1 alone,
   as a printed book's first right-hand page.
35. **Discover opens the book's own page** (P21b, approved), with Get, before it is on the phone.
36. **The reader opens with its controls showing** (P21e, approved), rather than a one-time hint.
37. **The app opens on Home** (P22a, approved), with no first-open screen, and Add a file moves to
   Library. This reverses P8a and P9a, which ranked a file above a world.
38. **Every Tall cover is lettered with its name** (P22a, approved), extending call 32. A cover is
   shown whole with nothing set over it, and the name is not set again. Every published Tall cover
   already is.
39. **Start replaces Install** (P22, approved). It opens the first title in the list, or the one the
   list names, and keeps the size on the press until delivery changes.
40. **Four tabs: Home, Worlds, Library, You** (P22, approved). Worlds takes Discover's place, revising
   call 11, and Downloads becomes a chip in Library. Discover's rows move to Home.
41. **A world's genres are in Arke's list** (P22d, approved), and Worlds' chips are genres in place of
   formats.
42. **A world's age is in Arke's list, and an 18+ world stays in plain view** (P22e, approved). The
   owner, 7 November 2026: "Juju is 18 and stays. Its only when a user wants to experience the production
   we remove it." So nothing is blurred or hidden, and only `Start`, `Play` or `Read` asks, once, before
   anything downloads. This revises P6's rule, whose blur goes. An 18+ world's teasers show without asking,
   so its author chooses ones that suit anyone.
43. **Search runs on the phone** (P22g, approved), over the list and each world's guide, and never
   finds a waiting entry.
44. **A world of one title has one page** (P22i, approved): its page and its title's are the same.
45. **A page's colour is its own picture's blur** (P22h, approved), computed and stored nowhere, as the
   band and an album's page are. The alternative is a colour for each world, chosen in the Studio.
46. **The feed holds chosen teasers, then open characters and places** (P23a, approved), because only
   one published world has teasers.
47. **What you find is counted and never scored** (P23f, approved): `10 of 17 found`, with no streak,
   badge, level or coin.
48. **An episode is a cut of a chapter's take** (P24a, approved), made in the Studio on a turn in the
   story, with no new audio or picture. Real video is the alternative, and this player plays it too.
49. **The rail is Here, Episodes and Notify** (P24c, approved), with no likes, comments or counts,
   which need a server.
50. **No coins, wait timers, ads or locks in these turns** (P24, approved). How Arke earns is a turn of
   its own. Pay per episode is the heart of Pocket Saga's business, so this is a judgement, not a saving.
51. **Both themes stay, and a new install is dark** (P25g, the owner's word, 7 November 2026), whatever the
   phone's setting. Theme in You changes it. This revises P1 rule 9.
52. **A tablet sideways gets a layout of its own** (P26h, approved), from 1100: a world at the left, its
   tabs at the right. Upright it takes the Fold's.
53. **A tablet held upright shows the Tall picture** (P27o, approved), revising call 10 for it. A Fold
   open, nearly square, keeps the Wide.

54. **A title's kind is an icon at its corner, never a word** (P28, approved): a word would cover a
   112-wide poster, and the line under every title already says it.

55. **A description for everyone, the rest after the story** (P29, the owner's word, approved): a
   character's description is written for readers and shows whatever they have read; every section
   made public waits for the end of the story, all at once, never section by section.
56. **The story is one title of the world**, named in the Studio's Guide (P29, approved). Each
   character's own last title is the alternative.
57. **Reveal stays** (P29b, approved), so a reader can open the rest early. Without it, only the end
   opens it.
58. **A place follows a character** (P29d, approved): a description, then its sections after the story.

59. **A series is one title, its episodes inside it** (P30a, approved). The alternative is a poster for
   each episode, which buries the book.
60. **A film is fetched only when asked, and alone** (P30b, approved). Today it comes with its world, so
   Start on Na Love or Juju is 1.7 GB.
61. **The next episode plays by itself after ten seconds** (P30i, approved), as the owner said of stories
   on 28 October. The alternative waits for a press.
62. **Watching counts as reading** (P30j, approved): an episode watched finds its people and places, and
   hands you to the book where it stops. Without it, the film and the book know nothing of each other.

## What this rests on

- Publications, `publication.json` and the verify-before-play rule: `packages/contracts/src/publication.ts`,
  `packages/coordinator/src/publications/`.
- The account and its browser handoff: Studio turn 151 and `AccountService` (`NoArkeCloud` today:
  `Arke cloud is not available yet`). Shares and streaming need the Arke cloud, which does not
  exist yet; the first build can ship packages, the players and downloads.
- The players: Studio 156 (interactive), 174 (visual novel), 186 (audiobook), 211 (Slow push),
  212 (two-line Text), 199 (show page), 224 (story editions), 230 (audio drama transcripts),
  154 (adult content), 149 (row grammar), 137 (no captions under controls).

## The pictures

Every picture is already in `design-system/assets`; nothing was generated. The sample is The
Undersong (shared by Helen Marsh, 151's sample identity, with Jonah Pike), Copper Saints (shared by
Ama Mensah) and Meridian Dust (added from a file).

## To regenerate

    node design/build.mjs          # writes Arke Player.dc.html and review.html
    node design/check.mjs          # the gate CI runs; --record after adding a turn, --render to prove Geist

`build.mjs` checks every frame before writing: balanced `<div>` and `<span>`, type through the tokens
only, every picture present, unique ids, every anchor resolving. `check.mjs` checks the written master,
with `turns.json` as its ledger so no turn or rule can drop out unnoticed. Studio turns are linked into a
sibling ArkeStudio checkout (`../../ArkeStudio/design-system/Arke Studio.dc.html#tNNN`).
