# App Store Connect fields (MonadDefense, version 1.0, English (U.S.))

Written 2026-12-01 for internal TestFlight use with a complete record. The same texts go on the
iOS App and the macOS App version pages. Long fields are their own files, pasted as plain text.

## App Information (General)

| Field | Value | Source |
|---|---|---|
| Name | `MonadDefense` | existing record; keep it |
| Subtitle (30) | `Study your thesis for defense` | 29 characters |
| Bundle ID | `Sibyx.monad-knowledge` | Configuration/Base.xcconfig; must not change |
| Primary category | Education | `LSApplicationCategoryType = public.app-category.education` |
| Secondary category | Reference | optional |
| Content rights | **decision**: the Library shows passages of published papers served by the author's server | — |
| Age rating | answer every question "None" / "No" -> 4+ | no web view, no user content, no purchases |

## Version page

| Field | Value |
|---|---|
| Promotional Text (170) | paste `promotional-text.md` (124) |
| Description (4000) | paste `description.md` (1700) |
| Keywords (100) | paste `keywords.md` (91) |
| Support URL | `https://github.com/monad-wireless/monad-defense#support` (README section with the contact address; the repo has no issue triage) |
| Marketing URL | `https://github.com/monad-wireless/monad-defense` |
| Version | `1.0` (`MARKETING_VERSION`) |
| Copyright | **decision**: `2026 Jakub Dubec`, or FIIT STU |
| Routing App Coverage File | none |
| Build | 1.0 (3) after upload |

## Privacy (App Privacy page)

| Field | Value |
|---|---|
| Privacy Policy URL | `https://github.com/monad-wireless/monad-defense/blob/master/PRIVACY.md` (live after the push) |
| Data collection | Yes |
| Identifiers > Device ID | App Functionality, not linked to identity, no tracking (random id made by the app) |
| User Content > Other User Content | App Functionality, not linked to identity, no tracking (reviews, study sessions, swipes, Desk decisions) |
| Tracking | No |

## App Review Information

| Field | Value |
|---|---|
| Sign-in required | No (untick) |
| Contact | Jakub Dubec, `jakub.dubec@stuba.sk`, phone **open** |
| Notes | paste `review-notes.md` |

## TestFlight

| Field | Value |
|---|---|
| Beta App Description | paste `beta-app-description.md` |
| Feedback Email | `jakub.dubec@stuba.sk` |
| What to Test | paste `what-to-test.md` |
| Internal group | one group, the researcher only, automatic distribution on |

## Media

| Slot | Files |
|---|---|
| iPhone with Dynamic Island (medium display) | `asset-library/en-US/iPhone63_*.jpg`, 9 files, 1206 x 2622 |
| iPad 13" display | `asset-library/en-US/iPad13_*.jpg`, 9 files, 2064 x 2752 |
| Mac (macOS App page) | `asset-library/en-US/Mac_*.jpg`, 9 files, 2880 x 1800 |
| Header and Search Results | `asset-library/creative/header-universal-5244x2950.png` |

Rebuild: `app-store/capture_screenshots.sh <sim> <out> <app>` per simulator,
`app-store/capture_mac.sh <out> <derived-data>`, then `python3 app-store/build_asset_library.py`.
The header: `creative/header.html`, two commands in its first comment.
