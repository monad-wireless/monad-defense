# Changelog

One entry per build. The heading is `<MARKETING_VERSION> (<CURRENT_PROJECT_VERSION>)`, the pair
App Store Connect and TestFlight show. Both live in `MonadDefense.xcodeproj/project.pbxproj`, at two
sites each (Debug and Release).

The build number says which code and which content a device runs. The iPhone, the iPad and the Mac
sync their progress, so two devices that show the same number must run the same app.

To cut a build:

1. Raise `CURRENT_PROJECT_VERSION` by one at both sites, once per batch of changes, before the first
   change to `MonadDefense/`, `Configuration/` or the project. A change to `docs/`, `design/`,
   `app-store/` or this file alone needs no new number. Never reuse a number: App Store Connect burns
   a number even when it rejects the upload.
2. Change `MARKETING_VERSION` only for a new version.
3. Add the entry below.
4. Upload as the README's Distribution section says, with **Manage Version and Build Number** off.
   With it on, Xcode uploads the next free App Store Connect number and the app no longer shows the
   number this file records (the monad-app records drifted this way until 2026-11-23).

## 1.0 (3), 2026-12-01

The first build for TestFlight.

- Mac: the app runs in the App Sandbox, with outgoing connections and user-chosen files only
  (`com.apple.security.app-sandbox`, `network.client`, `files.user-selected.read-write`). App Store
  Connect requires the sandbox for a Mac build. The first sandboxed launch on the author's Mac read
  build 2's Keychain token and sync cursor, and its sync request returned 200.
- The build declares `ITSAppUsesNonExemptEncryption = NO` (HTTPS only), so an upload asks no
  export-compliance question.
- Today on iPhone: the four counts beside the two rings no longer wrap one letter per line. They go
  under the rings when the row does not fit (`ViewThatFits`). iPad and Mac keep one row.
- DEBUG only: `-DemoSnapshot <png>` draws the Mac window at 1440 x 900 points into a PNG and quits,
  for Mac screenshots without Screen Recording (`app-store/capture_mac.sh`).
- Repo: `app-store/` (store texts, screenshots, header image and the scripts that make them),
  `PRIVACY.md`, this file, a rewritten README.

## 1.0 (2), 2026-11-30 (`770c16d`)

Installed on the author's Mac.

- Rebuilt around the thesis as submitted: tabs Today, Course, Decks, Progress, Tools. The old
  Defense tab is gone. Curate and the Library moved behind Tools.
- Course: 9 modules, 128 steps (`ThesisGuide.json`), with figure walks, formula builds, activity
  diagrams (`FlowFigureView`) and quizzes. New thesis figures in `Resources/Guide/`, the earlier
  ones removed.
- Decks: the thesis decks and the committee questions replace the earlier decks (`DeckBank.json`).
- Links to the thesis reader: "In the thesis" on a step opens the reader at the step's LaTeX label
  (`Models/ThesisLinks.swift`). Universal links from `desk.monad.dubec.dev/guide/<label>` open the
  step (`RootView.onOpenURL`, entitlement `applinks:desk.monad.dubec.dev`).

## 1.0 (1), 2026-08-26 to 2026-11-01

Reconstructed from the commit log on 2026-12-01: every commit in this range kept build 1, so devices
that ran any of them all show 1 and cannot be told apart.

- 2026-08-26 (`e930bfa`, `cfe83ed`): first version. Flash, multiple-choice and formula cards in one
  FSRS queue, figures (plot, diagram, image, table, sequence, code), the card graph, the LaTeX
  typesetter, the Curate pass.
- 2026-08-31 (`fadacf5`): deck content (OFDM).
- 2026-09-04 (`4c79bf0`): swipe stacks for curation and the dwell texts (IP-151). The deprecated
  thesis deck deleted.
- 2026-10-02 (`9ce952f`): the thesis guide with its widgets (Thesis tab).
- 2026-10-13 to 2026-10-15 (`fe18d01` to `9c34dcc`): Desk banks for claim review (IP-171), the
  Desk API connection and the Library (IP-172).
- 2026-10-17 to 2026-10-18 (`213fb8d`, `b9f3a6b`, `6efd8e2`): a guide content update, Mac Catalyst, sync between devices through the
  Desk API, the Keychain entitlement for the Desk token on a Mac.
- 2026-11-01 (`4effff6`): Desk cards for claim chains.
