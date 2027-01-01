<div align="center">

<img src="MonadDefense/Assets.xcassets/AppIcon.appiconset/icon-light.png" width="120" alt="Defense app icon">

# Defense

**A study app for one doctoral thesis defense, on iPhone, iPad and Mac.**

A course that reads the thesis figure by figure and equation by equation, review
cards on a spaced-repetition schedule, and the committee's questions. Content is
compiled from a research vault and bundled in the app.

<sub>iOS 26 · Mac Catalyst (macOS 26) · Swift 6 · SwiftUI + SwiftData + Swift Charts · zero dependencies · MIT · [Changelog](CHANGELOG.md)</sub>

</div>

---

| A figure, read panel by panel | An equation, built in stages | A widget to drag |
|---|---|---|
| ![Fig. 6.3 with its reading guide](app-store/screenshots/iphone/03-figure-walk.png) | ![Eq. 5.2 built stage by stage](app-store/screenshots/iphone/04-formula-build.png) | ![The phasor widget](app-store/screenshots/iphone/05-widget.png) |

| Today | A committee card | Dark |
|---|---|---|
| ![Today](app-store/screenshots/iphone/01-today.png) | ![A card with its answer open](app-store/screenshots/iphone/06-card.png) | ![Fig. 6.1 in dark mode](app-store/screenshots/iphone/09-dark.png) |

![The Mac window on the course](app-store/screenshots/mac/03-figure-walk.png)

---

## What it is

A personal, single-user app. It holds one thesis: its mathematics, its figures,
its four hypotheses with their tests and verdicts, and the questions a committee
is likely to ask. It teaches them in a course and drills them on a
spaced-repetition schedule until they are available under pressure.

- **No analytics, no account, no third party.** Content ships in the app bundle.
  Progress lives on the device in SwiftData. The only network is your own Desk
  server, when you set one up: Desk banks, the Library, and sync between your
  devices. See [PRIVACY.md](PRIVACY.md).
- **No third-party dependencies.** The maths typesetter, the figure renderers,
  the widgets and the FSRS scheduler are all in this repo (about 14,500 lines of
  Swift).
- **Content is compiled, not written here.** The course and the cards come from
  Obsidian notes in the parent research repo, through explicit commands.

It is published because the app and the pipeline behind it are worth reading,
not because it is a product. See [Scope](#scope).

## The tabs

| Tab | What it does |
|---|---|
| **Today** | Continue reading on a wide screen or start a short session on a phone. Rehearse one committee question or a full set. |
| **Course** | Browse the thesis, practise Foundations or return to saved steps. |
| **Decks** | Search and preview 79 scheduled cards across five thesis decks and the committee questions. |
| **Progress** | Reading progress, six weeks of reviews, estimated recall by deck and recent sessions. |
| **Tools** | Curate (Desk banks, swipe stacks, the Desk server) and the Library (papers and claims from the Desk server). |

## The course

The 106 thesis steps cover the figures, tables, numbered equations, models
and hypothesis tests. **Continue** resumes the next unread thesis step.
Use the bookmark button to keep a step under **Course → Saved**. Bookmarks
and reading progress stay on this device.

Open **Course → Foundations** for seven optional lessons. Start with one
Wi-Fi frame, follow the channel through an evacuation and work through the
maths behind the tests. The last lesson compares ten papers with the library
study. Use the list button to jump to a particular paper or example.

**Practise foundations** offers a lesson or a mixed round with one question
from each lesson. Say the answer aloud, reveal the sample answer and flag
anything to retry before leaving. **Review this step** opens the explanation
without losing your place. You can also start practice inside a lesson.

| Interaction | What the reader does |
|---|---|
| figure walk | goes through a thesis figure panel by panel; a frame marks what to look at |
| formula build | builds an equation stage by stage, with a symbol table |
| flow | walks an activity diagram of a test or a model, node by node |
| quiz | answers, then reads why |
| widget | drags the parameters of a foundation idea (arrows that add, multipath, the receiver's distortions, a normal law) |

Every step names its place in the thesis (chapter, section, figure, equation).
**In the thesis** opens that place in the online thesis reader. Steps never
touch the FSRS queue. See [docs/CONTENT.md](docs/CONTENT.md#the-course-course-tab).

## Cards

Three kinds share one FSRS queue. Short sessions take up to five due cards,
oldest first. A full review takes all due cards. When nothing is due, Today
offers new cards in batches of up to five or ten. Closing early counts only
the cards you answered.

Open a deck to preview answers or search its cards. **Study** starts a
graded session with the displayed set. When an answer cites a figure, table
or equation in the course, open its explanation directly from the card. The
session summary lets you revisit misses without grading them a second time.

| kind | what it asks |
|---|---|
| `flash` | front → back, graded Again / Hard / Good / Easy |
| `mcq` | one right answer; distractors are **intentionally false near-miss claims**, several encoding documented mis-citation traps |
| `formula` | state the law; reveal shows it typeset, a symbol table, and a plot of what it *does* |

Every card can carry figures (`plot`, `diagram`, `image`, `table`, `sequence`,
`code`) and can link to other cards. A card declares `see_also:` and the
compiler makes every link symmetric. Following a link opens a read-only reader
that does **not** grade the card: curiosity must not corrupt the schedule.

Nothing but `image` is a raster, so every figure scales with the reader's type
size and is correct in dark mode by construction. A `plot` is sampled at
compile time, so the app needs no expression evaluator. An unknown figure kind
renders as a placeholder rather than failing to decode.

Full field-by-field reference: [docs/DECK-BANK.md](docs/DECK-BANK.md).

### Maths

`Views/MathTypeset.swift` parses a restricted LaTeX subset (greek, `\frac`,
`\sqrt`, sub- and superscripts, `\sum` with limits, accents, `\mathrm`,
`\mathbf`, the usual relations) into a node tree laid out with SwiftUI.
Fractions and big operators sit on the maths axis, not the text baseline. A long
formula shrinks to fit before it becomes a horizontal scroller. Anything it
cannot parse falls back to the raw source in monospace.

## Links to and from the thesis

The thesis reader (`https://monad.dubec.dev/thesis/`) and the app point at the
same places by the thesis's own LaTeX `\label` names.

| Direction | Link | Code |
|---|---|---|
| app → reader | `https://monad.dubec.dev/thesis/#fig:beh:alarm`, opened in the default browser (it holds the reader's login) | `Models/ThesisLinks.swift`, "In the thesis" in `StepView` |
| reader → app | `https://desk.monad.dubec.dev/guide/fig:beh:alarm`, a universal link; without the app it redirects to the reader | `RootView.onOpenURL`, entitlement `applinks:desk.monad.dubec.dev` |

A label that no step explains opens the reader instead, so a link never ends on
nothing. Guide steps carry their labels in `refs` (`ThesisGuide.json`).

## Content

Content is compiled in the parent repo, never by a build phase:

```bash
uv run monad-knowledge edu deck validate    # anchors and figures must resolve
uv run monad-knowledge edu deck compile     # → Resources/DeckBank.json + Figures/
uv run monad-knowledge edu guide validate
uv run monad-knowledge edu guide compile    # → Resources/ThesisGuide.json + Guide/*.png
```

Then raise the build number ([CHANGELOG.md](CHANGELOG.md)) and rebuild.

Review progress is keyed by **stable card ids** and survives a content update.
A card whose id disappears is pruned at next launch. The app states its
content's age on Today once it passes a threshold.

**Curate** (in Tools) closes the loop the other way. Every pass is a **swipe
stack** (`Views/Triage/TriageDeckView`), one gesture grammar for every use:
right = yes, left = no, up = rework with a note, hold = the rare fourth verb,
tap = flip. The Desk banks (claim review for the research vault) use the same
stack. Both loops: [docs/CONTENT.md](docs/CONTENT.md).

Cards carry two provenance fields. `anchors` are validated knowledge-base ids
(argument-chain links `<chapter>.<slug>` and hypothesis slugs). `sources` are
free-form and never validated.

## Sync between devices

Every device with a Desk server set up shares its history through that server
(`/api/sync`): Desk sessions and decisions, study reviews and finished sessions,
and swipes. It runs on launch, on return to the app, every five minutes in
front, after a sitting closes, and from **Sync now** in Curate.

The server stores each device's batches as sent and merges nothing. Every
device unions what it reads by record identity, so a pass can repeat or break
off without harm (`Models/SyncModels.swift` holds the merge rules):

- **Reviews, not schedules.** FSRS progress never travels. A card's schedule is
  replayed from its merged review log, so reviews done offline on two devices
  both count, in time order.
- **A Desk session belongs to the device that opened it.** Elsewhere it shows
  read-only, with an "on iPhone" badge. Its decisions still count.
- **Swipes: the newest wins.** Clearing a swipe is a dated tombstone, so an
  older swipe that arrives late cannot bring it back.

## On a Mac

One target runs on iPhone, iPad and Mac (Catalyst with the Mac idiom). The iPad
comes with the Mac: Catalyst requires the iPad device family. On a wide window
the tabs become a sidebar and the Library becomes a split view. The Mac build
runs in the **App Sandbox** (outgoing connections and user-chosen files only).

| Where | Keys |
|---|---|
| Every swipe stack | → right · ← left · ↑ up · ↓ fourth verb · space expand · N note · ⌘Z undo · esc close |
| Note sheet | ⌘↩ commits the note |
| Study session | space reveal · 1–4 Again / Hard / Good / Easy · 1–n MCQ option · ↩ next · esc close |
| Curate, Library | ⌘R refresh · ⌘F search (Library) · ⌘S save a locked session's file |
| Course | ← → previous and next step · ⌘D bookmark · 1–5 quiz option · space show the answer · ⌘+ ⌘- zoom a figure |
| Decks | ⌘F search cards on Mac |
| Today | ⌘L continue the course · ⇧⌘R review |
| Anywhere | ⌘1 Today · ⌘2 Course · ⌘3 Decks · ⌘4 Progress · ⌘5 Tools · ⌘, Desk server |

Keys go dead while a sheet is open. Bare-letter and arrow keys are Mac-only: on
a phone, a paired keyboard nobody expects to be live must not decide a card.

## Build

```bash
xcodebuild -project MonadDefense.xcodeproj -scheme MonadDefense \
  -destination 'generic/platform=iOS Simulator' build
xcodebuild -project MonadDefense.xcodeproj -scheme MonadDefense \
  -destination 'platform=macOS,variant=Mac Catalyst,arch=arm64' build
```

Or open `MonadDefense.xcodeproj` in Xcode 26+ and pick "My Mac (Mac Catalyst)"
or a simulator. A simulator build needs no configuration. A device or Mac build
needs a signing team: copy `Configuration/Local.xcconfig.example` to
`Configuration/Local.xcconfig` (gitignored) and put your team id in it. The
entitlements (`Configuration/MonadDefense.entitlements`) say why each one is
there.

The project is a hand-authored `project.pbxproj` with a synchronized root
group, so a new file under `MonadDefense/` needs no project edit. More:
[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).

## Distribution

Builds go to **TestFlight, internal testing only**. Internal builds need no beta
review, update themselves through the TestFlight app on every device, and expire
90 days after upload.

1. Raise the build number and add an entry to [CHANGELOG.md](CHANGELOG.md).
2. In Xcode, archive for "Any iOS Device" and upload with Distribute App ›
   TestFlight Internal Only. Turn **Manage Version and Build Number** off.
3. Archive and upload again for "My Mac (Mac Catalyst)".

The App Store Connect record (texts, screenshots, header, privacy answers) is
kept in [`app-store/`](app-store/):

| File | What |
|---|---|
| `product-page-fields.md` | every field and where its value comes from |
| `description.md`, `promotional-text.md`, `keywords.md` | the product page |
| `review-notes.md`, `beta-app-description.md`, `what-to-test.md` | App Review and TestFlight |
| `capture_screenshots.sh`, `capture_mac.sh` | screenshots from launch arguments (DEBUG only) |
| `build_asset_library.py` | JPEGs at App Store sizes in `asset-library/en-US/` |
| `creative/header.html` | the header and search-results image |

## Documentation

| | |
|---|---|
| [CHANGELOG.md](CHANGELOG.md) | one entry per build |
| [PRIVACY.md](PRIVACY.md) | what leaves the device, and where it goes |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | the layers, the stores, FSRS, figures, the graph |
| [docs/DECK-BANK.md](docs/DECK-BANK.md) | `DeckBank.json` field by field: the contract with the compiler |
| [docs/CONTENT.md](docs/CONTENT.md) | the authoring loop, the course and the curation loop |
| [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) | build, signing, layout, conventions, screenshots |

## Design

The mark is a sibling of the `monad-app` icon: the same M in ink navy
(`#0F142F`), the same three arcs in periwinkle (`#5B6ECC`). monad-app's arcs
radiate outward: a measurement leaving. These are mirrored to open toward the
M, and the accent roles are swapped, so the two read as a family while staying
distinguishable at dock size. Sources are in `design/` as hand-authored SVG.
`Views/Theme.swift` carries the same palette.

## Scope

This is one researcher's instrument, published for reading rather than for use.

- **Single user by construction.** Sync joins one person's devices through one
  Desk server and one token. There are no profiles and no accounts.
- **No tests.** A stated gap: `FSRS` and the `MathTypeset` parser are the two
  pieces that would repay a test target, and neither is covered.
- **The compilers live elsewhere.** This repo cannot regenerate its own content.
  It renders a bank and a guide that the parent repo compiled.

## Support

There is no issue triage. Questions about the app or its privacy go to
Jakub Dubec, FIIT STU, jakub.dubec@stuba.sk. Fork the app if it is useful.

## Licence

The **software** is MIT. See [LICENSE](LICENSE).

The **study content** is not. `MonadDefense/Resources/`, and the screenshots
that show the course or card faces, are the text and the measured results of a
doctoral thesis. They ship here so the app is legible and reproducible, and all
rights to them are reserved.

Reuse the app. Recompile it against your own bank.
