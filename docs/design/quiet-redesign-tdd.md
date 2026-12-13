# Technical Design Document: Hecho "Quiet" redesign

| | |
|---|---|
| **Status** | Draft — ready for review |
| **Author** | Katherin Jimenez |
| **Last updated** | 2026-12-13 |
| **Target** | iOS 17+, SwiftUI, Xcode 16 |
| **Design reference** | [Hecho redesign: design directions](https://claude.ai/artifact/9ySL33neu3kQqEdtQ5rYkw), direction **D · Quiet** |
| **Related** | [README](../../README.md) · Milestones 1–2 merged in [katherinj/hecho#1](https://github.com/katherinj/hecho/pull/1) |

---

## 1. Summary

Hecho's current UI is a hand-made scrapbook: paper texture, tilted polaroids, washi tape, a handwritten
font and a terracotta palette. It has personality, but it competes with the user's own photos, is hard to
make accessible, has no dark mode, and every new screen needs custom decoration.

This document specifies **Quiet**, a photo-first, iOS-native visual system: white space, system typography,
one green accent, list rows and grouped cards, a simple check-mark celebration. It covers the design tokens,
the component library, every screen, accessibility, dark mode, the code architecture, the test strategy and a
phased migration that keeps the app shippable after every step.

**Scope in one line:** replace the presentation layer (`DesignSystem/`, `Components/`, `Views/`, the tab bar)
without touching models, repositories, services or view models.

## 2. Background

### 2.1 Current state

The app is ~7,300 lines of Swift across 63 files. Presentation is built on:

| Piece | Where | Usage today |
|---|---|---|
| Palette + semantic colours | `DesignSystem/Theme.swift` (`Theme.Palette`, `Theme.Colors`) | 48 raw-palette and 178 semantic references across 31 files |
| Paper background | `DesignSystem/PaperBackground.swift` (`paperBackground()`, `statusBarScrim()`, `heroNavigationBar`) | 14 / 3 / 3 call sites |
| Scrapbook decoration | `Components/Polaroid.swift` (`Polaroid`, `WashiTape`, `CompletedStamp`), `.tilt()` | 10 + 7 + 5 + 4 call sites |
| Type | `Font.display`, `.hJournal`, `.handwritten`, `.eyebrowStyle()` | 13 / 5 / 8 / 16 call sites |
| Cards and buttons | `scrapCard()`, `printShadow()`, `PillButtonStyle`, `.primary/.secondary/.card` | 16 / 6 / 13 / 23 call sites |
| Tab bar | `Navigation/ScrapbookTabBar.swift` (floating paper strip, 5 tabs) | 1 |

Models, repositories (`LocalStore`), services and `@Observable` view models are already independent of the
visual layer. That separation is what makes a contained redesign possible.

### 2.2 Problems

1. **Photos compete with decoration.** Tilted frames, tape and texture crop and frame user photos; the product's
   core content becomes smaller and busier.
2. **Accessibility gaps.** No Dynamic Type strategy (fixed `.system(size:)` in 6 files, a handwriting font that
   only partly scales), terracotta `#C98269` text on ivory is 2.8:1 (fails WCAG AA), decorative rotation hurts
   legibility.
3. **No dark mode.** Colours are hard-coded hex values; nothing reads `colorScheme`.
4. **Expensive to extend.** Every new screen in Milestones 3–6 (memories, discover, calendar) needs bespoke
   decoration and tuning.
5. **Rendering cost.** `PaperBackground` draws thousands of grain dots in a `Canvas` behind every screen.

## 3. Goals and non-goals

### 3.1 Goals

- **G1. Photo-first.** User media is the largest element on every content screen, edge to edge where it appears.
- **G2. Accessible by construction.** WCAG 2.2 AA contrast for all text, Dynamic Type from xSmall to AX5,
  full VoiceOver labelling, Reduce Motion, 44×44 pt touch targets. Verified by automated tests.
- **G3. Light and dark mode** from day one, driven by semantic tokens.
- **G4. One token source of truth.** No hex literals or raw font sizes outside `DesignSystem/`. Enforced by a test.
- **G5. Incremental migration.** The app builds, runs and passes tests after every PR.
- **G6. No behaviour regressions.** All 17 existing tests keep passing; flows in the README GIFs still work.

### 3.2 Non-goals

- New features. Milestones 3–6 (memories with media, Discover, calendar, AI) are out of scope; they will be
  built on Quiet afterwards.
- Changes to models, persistence, repositories, services or view-model logic. (One exception: `Category.tint`
  moves out of `Models/Enums.swift` into the design system, §5.1.)
- iPad- or Mac-specific layouts (Quiet must not break them; they get dedicated work later).
- Custom fonts. Quiet uses the system font (see §11).
- A user-selectable theme or legacy-theme toggle.

### 3.3 Success metrics

| Metric | Target |
|---|---|
| Text contrast pairs passing AA (4.5:1, large text 3:1) | 100%, in light and dark, enforced in CI |
| Screens passing `performAccessibilityAudit()` with no issues | 100% of tab roots and key flows |
| Screens readable at AX5 Dynamic Type without truncating primary content | 100% |
| Hex literals / `.system(size:)` outside `DesignSystem/` | 0 |
| Existing unit tests passing | 17/17 throughout |
| Cold launch to interactive Home (iPhone 16 Pro sim, Release) | No regression vs. today (removing `PaperBackground` should improve it) |

## 4. Design principles

1. **Content over chrome.** Photos and titles carry the emotion; the UI recedes.
2. **Native first.** Prefer system components and behaviours (navigation bars, lists, sheets, toggles,
   `DatePicker`, SF Symbols). Customise only where Hecho needs a signature.
3. **One accent, used sparingly.** Green marks progress, completion and the current selection — nothing else.
4. **Calm celebration.** Completing something gets one clear, joyful moment (check mark, haptic, short spring),
   not confetti.
5. **Semantic, not literal.** Views ask for `textSecondary`, never `#5D635E`.

## 5. Design tokens

Tokens live in code under the `DS` namespace (§7). Colours are defined in the asset catalog with Any/Dark
appearances so the system resolves them per trait.

### 5.1 Colour

| Token | Light | Dark | Use |
|---|---|---|---|
| `background` | `#FFFFFF` | `#0F1110` | Screen background |
| `backgroundGrouped` | `#F6F7F6` | `#181B19` | Grouped/inset screens (Settings, forms) |
| `surface` | `#FFFFFF` | `#1E2220` | Cards, sheets |
| `fillSubtle` | `#EEF2EE` | `#252A27` | Progress tracks, avatar placeholders, chips |
| `separator` | `#EEF0EE` | `#2A2F2C` | Hairlines, card borders |
| `textPrimary` | `#121412` | `#F2F4F2` | Titles, body |
| `textSecondary` | `#5D635E` | `#A9B0AA` | Metadata, captions |
| `textTertiary` | `#6B716C` | `#8E958F` | Inactive tab labels, placeholders |
| `accent` | `#3D7A56` | `#6FBF8E` | Progress, selection, completion badge, toggles |
| `accentText` | `#2F5E44` | `#8FD0A8` | Links and text-coloured actions |
| `onAccent` | `#FFFFFF` | `#0F1110` | Content on `accent` |
| `inverse` | `#121412` | `#F2F4F2` | Primary button fill |
| `onInverse` | `#FFFFFF` | `#121412` | Primary button label |
| `destructive` | `#B3261E` | `#F2B8B5` | Delete, errors |
| `scrim` | `#121412` @ 62% | `#000000` @ 62% | Text over photos |

Measured contrast (WCAG 2.x):

| Pair | Light | Dark |
|---|---|---|
| `textPrimary` on `background` | 18.5 | 17.1 |
| `textSecondary` on `background` | 6.2 | 8.6 |
| `textSecondary` on `backgroundGrouped` / `surface` | 5.7 | 7.3 |
| `textTertiary` on `background` | 5.0 | 6.2 |
| `accentText` on `background` | 7.5 | 10.6 |
| `onAccent` on `accent` | 5.1 | 8.6 |
| `onInverse` on `inverse` | 18.5 | 16.7 |
| `destructive` on `background` | 6.5 | 11.1 |
| White on `scrim` over a white photo (worst case) | 5.1 | — |

All pairs pass AA for normal text. These ratios are asserted by a unit test (§9.2) so a palette tweak can't
silently regress them.

**Retired:** ivory, cream, terracotta, dusty rose, kraft, mustard, dusty blue, `tape`, `paperWhite`.
Category colours move to `DS.Color.Category` (§5.6). Today they live on the model (`Category.tint` in
`Models/Enums.swift`); moving them into the design system also removes the model's only SwiftUI colour
dependency.

### 5.2 Typography

System font (SF Pro), always through text styles so Dynamic Type works. Heavier weights and slight negative
tracking on large titles give Quiet its voice.

| Token | Text style | Weight | Tracking | Use |
|---|---|---|---|---|
| `largeTitle` | `.largeTitle` (34) | heavy | −0.8 | Screen greeting ("Hi, Maya") |
| `title` | `.title` (28) | heavy | −0.6 | Completion headline, profile name |
| `title2` | `.title2` (22) | bold | −0.4 | Stat values ("7 of 21 done") |
| `headline` | `.title3` (20) | bold | −0.2 | Section headers |
| `rowTitle` | `.body` (17) | semibold | 0 | List rows, card titles |
| `body` | `.body` (17) | regular | 0 | Paragraphs, journal text |
| `callout` | `.callout` (16) | regular | 0 | Form values |
| `subheadline` | `.subheadline` (15) | regular | 0 | Supporting text |
| `footnote` | `.footnote` (13) | regular / semibold | 0 | Metadata, field labels |
| `caption` | `.caption2` (11) | semibold | 0 | Tab labels, badges |

Rules: no `.system(size:)` outside `DesignSystem/`; numbers that animate or align use `.monospacedDigit()`;
journal text keeps a serif option via `DS.Font.journal` (`.body`, `design: .serif`) — the only serif left,
to preserve the "diary" feel of memories.

**Retired:** `display`, `hTitle*`, `eyebrow`/`eyebrowStyle`, `handwritten` (Bradley Hand).

### 5.3 Spacing and layout

4-pt grid. Screen inset 20 pt (matches today's `Theme.Spacing.screen`).

| Token | pt | | Token | pt |
|---|---|---|---|---|
| `xxs` | 4 | | `lg` | 24 |
| `xs` | 8 | | `xl` | 32 |
| `sm` | 12 | | `xxl` | 48 |
| `md` | 16 | | `screenInset` | 20 |

Vertical rhythm on scrolling screens: 24 pt between sections, 12 pt between a section header and its content.

### 5.4 Shape

| Token | Radius | Use |
|---|---|---|
| `radius.sm` | 12 | Thumbnails (56 pt), small fills |
| `radius.md` | 16 | Cards, inputs, primary buttons |
| `radius.lg` | 20 | Hero media cards |
| `radius.full` | capsule | Pills, avatar, close buttons |

All corners `.continuous`.

### 5.5 Elevation

Quiet is flat. Separation comes from `separator` hairlines and `backgroundGrouped`, not shadows. One exception:
floating controls over photos (close button, tab bar background) use `.ultraThinMaterial` or `surface` @ 96%.

**Retired:** `scrapCard` shadow, `printShadow`.

### 5.6 Imagery

- User photos fill their container with `.scaledToFill()` and clip to the token radius. Never rotated or framed.
- **Fallback artwork:** experiences without photos keep `ArtworkView`'s generated landscape (sun + hills), but
  re-tinted to a muted per-category palette (`DS.Color.Category.travel`, …) at lower saturation, and without the
  category SF Symbol overlay. Existing `StoredImage` loading/caching is unchanged.
- Text over photos always sits on `scrim`, bottom-anchored.

### 5.7 Motion and haptics

| Token | Value | Use |
|---|---|---|
| `motion.standard` | `.snappy(duration: 0.3)` | Selection, toggles, list changes |
| `motion.emphasized` | `.spring(response: 0.45, dampingFraction: 0.7)` | Completion badge pop |
| `haptic.success` | `.sensoryFeedback(.success)` | Experience completed |
| `haptic.selection` | `.sensoryFeedback(.selection)` | Tab change, segmented choice |

With **Reduce Motion** on, emphasized springs become a 0.2 s ease-out opacity change; no scale or offset.

## 6. Components

### 6.1 Migration map

| Today | Quiet | Notes |
|---|---|---|
| `paperBackground()` | `.background(DS.Color.background)` (via `dsScreen()` modifier) | Removes `PaperBackground` `Canvas` |
| `statusBarScrim()`, `heroNavigationBar` | System navigation bar with `.toolbarBackground(.automatic)` | Hero screens use `HeroHeader` (below) |
| `Polaroid`, `MemoryPolaroid` | `MediaTile` | Square/4:3 photo, rounded, optional caption below |
| `WashiTape`, `.tilt()` | — | Deleted |
| `CompletedStamp` | `CompletionBadge` | Green circle + check mark |
| `StitchedProgressBar` | `ProgressBar` | 6 pt capsule, `fillSubtle` track, `accent` fill |
| `ProgressRing` | `ProgressRing` (restyled) | 8 pt stroke, round cap |
| `ExperiencePostcard` | `HeroCard` | Full-width photo, scrim, title + date |
| `ListCard` | `ListRow` (lists tab) / `HeroCard` (featured) | |
| `ActivityRow`, experience rows | `ListRow` | 56 pt thumbnail, title, metadata, trailing accessory |
| `SectionHeader` + `eyebrowStyle` | `SectionHeader` (restyled) | `headline` title + optional trailing link; no eyebrow |
| `CategoryChip`, `TagLabel`, `PillButtonStyle` | `Chip` (`.filter`, `.tag`) | |
| `.primary` / `.secondary` / `.card` styles | `DSButtonStyle(.primary / .secondary / .tertiary)`, `.pressable` | |
| `ScrapbookTabBar` | `QuietTabBar` | See §6.3 |
| `EmptyStateView`, `ErrorStateView`, `LoadingPlaceholder` | Same APIs, restyled | Placeholder uses `.redacted(reason: .placeholder)` |
| `AvatarView`, `AvatarStack` | Same APIs, restyled | `fillSubtle` initials background |

### 6.2 Component specifications

Each component lives in `Hecho/DesignSystem/Components/`, takes plain values (no view models), and ships with
`#Preview`s for light, dark and AX3 Dynamic Type.

```swift
/// Photo-first card for a featured item (Home "Up next", Discover hero).
struct HeroCard: View {
    let title: String
    let subtitle: String?          // e.g. "Sun, Dec 14 · in 11 days"
    let media: MediaSource         // photo URL or generated artwork
    var height: CGFloat = 230      // scales with Dynamic Type via @ScaledMetric
}

/// Standard row: thumbnail, title, metadata, trailing accessory.
struct ListRow<Trailing: View>: View {
    let title: String
    let subtitle: String?
    let media: MediaSource?
    @ViewBuilder var trailing: () -> Trailing   // completion toggle, chevron, avatars
}

/// Square or 4:3 photo tile used in grids and the memory page.
struct MediaTile: View {
    let media: MediaSource
    var aspect: Aspect = .square
    var caption: String? = nil
}

/// The completion mark. Replaces the rubber stamp.
struct CompletionBadge: View {
    var size: Size = .regular      // .small (24, rows), .regular (32), .hero (72, completion screen)
    var animated: Bool = false     // pops in with motion.emphasized; respects Reduce Motion
}

struct ProgressBar: View { let value: Double }                    // 0...1, accessibilityValue "33 percent"
struct ProgressRing: View { let value: Double; var size: CGFloat = 72 }

enum ChipStyle { case filter(isSelected: Bool), tag }
struct Chip: View { let title: String; var systemImage: String? = nil; let style: ChipStyle }

struct DSButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, tertiary, destructive }
    let kind: Kind
    var fullWidth = true
}
```

**Interaction rules**

- Rows and cards that navigate are a `Button`/`NavigationLink` with `.buttonStyle(.pressable)` (0.98 scale,
  `motion.standard`), never `onTapGesture`.
- The completion toggle in `ListRow` is its own `Button` with a 44×44 hit area, separate from row navigation,
  labelled "Mark as done" / "Mark as not done".
- Primary buttons: 54 pt min height, `inverse` fill, `radius.md`. Disabled = 35% opacity plus
  `.disabled(true)` (never colour alone).

### 6.3 Navigation and tab bar

**Decision:** a custom `QuietTabBar` with four destinations and a centre **Add** action, matching the reference:
Home · Lists · **(+)** · Discover · Map. Profile moves to the avatar button on Home's top trailing corner, and
to Settings.

- Built as a plain `HStack` of `Button`s over `surface` @ 96% with a top hairline; 49 pt bar + safe area.
- Selected tab: `accent` symbol (`.fill` variant) and semibold label; others `textTertiary`.
- Centre button: 52×40 `inverse` rounded rectangle; presents the existing `SheetRoute.quickAdd`.
- Accessibility: container has `.accessibilityElement(children: .contain)` and the "Tab bar" label; each item
  has `.isButton` and `.isSelected` traits; the add button is labelled "Add an experience".
- `AppTab` loses `.profile`; `Router` keeps `Route.profile(UUID)` and pushes it from the avatar.

Alternative considered: native `TabView` (free accessibility, iPad sidebar adaptation) — rejected for now because
it can't host a centre action without hacks, and Add is Hecho's most important action. Revisit if iPad becomes
a target (§12).

## 7. Architecture

### 7.1 Module layout

```
Hecho/DesignSystem/
  DS.swift                 // namespace: DS.Color, DS.Font, DS.Space, DS.Radius, DS.Motion
  Tokens/
    ColorTokens.swift      // Color(asset:) accessors + DS.Color.Category
    TypeTokens.swift       // Font tokens via text styles
    LayoutTokens.swift     // spacing, radius, @ScaledMetric helpers
    MotionTokens.swift     // animations, reduce-motion helpers
  Modifiers/
    ScreenModifiers.swift  // dsScreen(), dsGroupedScreen()
    Pressable.swift
  Components/              // HeroCard, ListRow, MediaTile, CompletionBadge, ProgressBar, ProgressRing,
                           // Chip, SectionHeader, DSButtonStyle, QuietTabBar, Avatar, StateViews
Hecho/Resources/Assets.xcassets/
  Colors/                  // new folder: one colorset per token, Any + Dark appearances
```

The existing `Theme` enum stays during migration as a **compatibility shim**: its semantic members are
re-pointed to `DS` values in Phase 1 (e.g. `Theme.Colors.ink = DS.Color.textPrimary`), so untouched screens
immediately pick up the new palette. It is deleted in Phase 5.

### 7.2 Token API

```swift
enum DS {
    enum Color {
        static let background    = SwiftUI.Color("background", bundle: .main)
        static let textPrimary   = SwiftUI.Color("textPrimary", bundle: .main)
        // …one per row of §5.1
    }
    enum Font {
        static let largeTitle = SwiftUI.Font.largeTitle.weight(.heavy)
        static let rowTitle   = SwiftUI.Font.body.weight(.semibold)
        static let journal    = SwiftUI.Font.system(.body, design: .serif)
        // …one per row of §5.2
    }
    enum Space { static let xxs: CGFloat = 4, xs: CGFloat = 8 /* … */ }
}
```

Tracking from §5.2 is applied by a `dsText(_:)` modifier (`.font(token.font).tracking(token.tracking)`), since
tracking isn't part of `Font`.

### 7.3 Constraints carried over

- Views stay MVVM: components take values; screens own `@Observable` view models; no view model changes.
- `.task(id: env.changes.version)` reload pattern is untouched.
- Folder-synchronized groups mean new files compile without `project.pbxproj` edits.
- No new runtime dependencies. One test-only dependency is proposed (§9.3).

## 8. Screen specifications

All screens: `background` fill, 20 pt insets, 24 pt between sections, content bottom-padded to clear the tab bar.

| Screen | Layout | Key changes |
|---|---|---|
| **Home** | `largeTitle` greeting + avatar (44 pt) → progress (72 pt ring, "7 of 21 done", "6 this year") → **Up next** `HeroCard` (230 pt) with "Calendar" link → **Recent memories** `ListRow`s (max 3) → **Your lists** horizontal `MediaTile`s | No polaroid collage, no FAB (Add lives in the tab bar) |
| **Lists** | Large title "Lists", search field, filter `Chip`s, `ListRow` per list (thumbnail, title, "2 of 5 done", `ProgressBar`, avatar stack for shared lists) | Replaces tall `ListCard`s; 3× more lists per screen |
| **List detail** | `HeroHeader` (photo, 240 pt, scrim title) → metadata row (category, visibility, members) → `ProgressBar` + "2 of 6 done" → **To do** / **Done** sections of `ListRow`s with completion toggles | Collapsing nav bar via system `.toolbarBackground(.automatic)`; drop custom `ScrollThresholdReader` |
| **Experience detail** | `HeroHeader` → title, location, target date → description → participants → primary "Mark as done" / "Add a memory" | |
| **Hecho! (completion)** | Sheet. 286 pt photo/artwork header with close button → overlapping 72 pt `CompletionBadge` (pops in, success haptic) → "Done. Nice one, {name}." + "{title} · 8 of 21" → grouped rows: Date (`DatePicker`), Place, Pin on my map (`Toggle` + privacy footnote), Who was there, Visible to → optional note → **Save as a memory** (primary) / **Skip for now** (tertiary) | Same `CompleteExperienceViewModel`; only the view changes |
| **Memory detail** | Full-width `MediaTile` carousel → title, date, place → journal (`DS.Font.journal`) → reactions, comments as `ListRow`s | |
| **Discover** | Search, filter `Chip`s, featured `HeroCard`, ideas as `ListRow`s with a trailing "Save" button | Sample profiles keep the "Sample" badge |
| **Map** | Full-bleed `Map`, `.ultraThinMaterial` filter bar; annotations are 36 pt photo circles with a white ring | |
| **Profile** | Avatar (88 pt), name, handle, bio → stats row (Followers, Following, Done, Places) → segmented Memories / Lists / Map → grid of `MediaTile`s | Badges move to a "Badges" row that pushes a detail screen |
| **Onboarding** | One idea per page: large title, short body, single primary button, page dots | Remove polaroid collage art; use one generated artwork per page |
| **Settings / editors** | `Form` with `.scrollContentBackground(.hidden)` on `backgroundGrouped` | Mostly free from system styling |

**Empty, loading and error states** exist for every list-shaped screen, using `EmptyStateView` (SF Symbol,
`headline`, `subheadline`, one action), `.redacted(reason: .placeholder)` skeletons and `ErrorStateView` with retry.

## 9. Testing strategy

Quiet is verified at four levels. All run in CI on the iPhone 16 Pro simulator; snapshot tests also run in
dark mode and at AX3 Dynamic Type.

### 9.1 Existing tests

The 17 Swift Testing tests (`RepositoryTests`, `CompletionTests`) cover view-model and repository behaviour and
must pass unchanged at every phase. They are the guard that the redesign changed presentation only.

### 9.2 Design-token unit tests (Swift Testing)

`HechoTests/DesignSystem/TokenTests.swift`:

- **Contrast:** resolves every pair in §5.1 for `.light` and `.dark` trait collections
  (`UIColor(named:).resolvedColor(with:)`), computes the WCAG ratio, and fails below 4.5:1 (3:1 for the
  non-text `accent` pairs).
- **Completeness:** every `DS.Color` token has a colorset with both appearances.
- **No literals:** scans `Hecho/**/*.swift` outside `DesignSystem/` and fails on `Color(hex:`, `Color(red:`,
  `.system(size:` and `.custom(` (G4).

### 9.3 Snapshot tests

Add [`swift-snapshot-testing`](https://github.com/pointfreeco/swift-snapshot-testing) to the **test target
only**. This is the project's first package dependency; it is pinned to an exact version.

- **Components:** each component × {light, dark} × {default, AX3}.
- **Screens:** each tab root and the completion sheet, rendered with `AppEnvironment.preview()` sample data.
- Reference images live in `HechoTests/__Snapshots__/` and are reviewed in PRs like code. Recording runs only
  when `SNAPSHOT_RECORD=1` is set, so CI never writes references.

### 9.4 UI and accessibility tests (XCTest UI)

New `HechoUITests` target:

- **Flows:** onboarding → Home; create list → add experience → complete → memory page; mark as not done.
  These mirror the README GIFs.
- **Audits:** `XCUIApplication().performAccessibilityAudit()` (iOS 17+) on every tab root and the completion
  sheet, for contrast, hit regions, missing labels, clipped text and Dynamic Type.
- Launch arguments seed sample data and fix the date, so runs are deterministic.

### 9.5 Manual QA checklist (per phase)

VoiceOver pass over changed screens · Dynamic Type at AX5 · dark mode · Reduce Motion · Increase Contrast ·
iPhone SE (3rd gen) and iPhone 16 Pro Max sizes · landscape doesn't break.

## 10. Rollout plan

The app has no released users, so no runtime feature flag is needed; safety comes from small PRs that each leave
`main` green. Each phase is one PR from a `redesign/*` branch.

| Phase | Scope | Exit criteria | Estimate |
|---|---|---|---|
| **0. Foundations** | `DS` tokens, colour assets, `TokenTests`, snapshot dependency, UI test target skeleton | Token tests green; no visual change yet | 1–2 days |
| **1. Re-skin via shim** | Point `Theme` semantics at `DS`; replace `paperBackground()` with `dsScreen()`; delete `PaperBackground` grain | Whole app in Quiet colours, light + dark; 17/17 tests | 1 day |
| **2. Components** | Build §6 components with previews and snapshots; `QuietTabBar` + `AppTab` change | Component snapshots approved | 3–4 days |
| **3. Core screens** | Home, Lists, List detail, Experience detail, Hecho! sheet | Flows + audits pass on these screens | 4–5 days |
| **4. Remaining screens** | Memory detail, Discover, Map, Profile, Onboarding, Settings, editors | All screens audited; AX5 manual pass | 3–4 days |
| **5. Cleanup** | Delete `Theme` shim, `Polaroid`, `WashiTape`, `CompletedStamp`, `StitchedProgressBar`, `ScrapbookTabBar`, Bradley Hand usage; update README GIFs | "No literals" test green; zero references to retired APIs | 1 day |

Total ≈ 13–17 working days. Phases 3 and 4 can be split per screen if PRs grow past ~600 lines.

**Sequencing with product milestones:** do the redesign **before Milestone 3**, so memory creation, Discover and
the calendar are built on Quiet components instead of being migrated later.

## 11. Alternatives considered

| Option | Why not |
|---|---|
| **A · Field Notes** (refined current look) | Lowest risk, but keeps serif/terracotta identity that competes with photos and still needs custom decoration per screen. |
| **B · Collage** (maximal scrapbook) | Most expressive, but busiest for daily use, hardest to make accessible, most custom drawing. |
| **C · Passport** (stamps and boarding passes) | Strong metaphor, but travel-centric; non-travel goals stretch it. The stamp idea may return as a badge style. |
| **Custom font (Plus Jakarta Sans, as in the mock)** | Adds bundling, licensing notices and custom Dynamic Type scaling for a small visual gain. System font matches "native first". |
| **Native `TabView`** | See §6.3: no centre Add action. |
| **Runtime theme flag (old/new side by side)** | Doubles UI code paths for an unreleased app. Small PRs on `main` give the same safety. |

## 12. Risks and mitigations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Quiet feels generic; Hecho loses its personality | Medium | Medium | Keep three signatures: the completion moment, the serif journal text, the generated category artwork. Revisit after usability feedback. |
| Snapshot tests flaky across Xcode/simulator versions | Medium | Low | Pin simulator and OS in CI; small perceptual tolerance; record only locally. |
| First third-party dependency | Low | Low | Test target only; exact version pin; easy to remove. |
| Custom tab bar misses system behaviours (e.g. scroll-to-top on re-tap, iPad sidebar) | Medium | Low | Implement re-tap → pop to root/scroll to top; track iPad as a follow-up. |
| Large-text layouts break horizontal stats/rows | Medium | Medium | `ViewThatFits` / `AnyLayout` to stack vertically at accessibility sizes; AX5 snapshots. |
| Scope creep into features | Medium | Medium | Non-goals in §3.2; view models untouched; review checklist item. |

## 13. Open questions

1. Should Profile stay reachable as a tab (5 tabs + Add would be 6 items) or is the Home avatar enough?
   *Proposal:* avatar + Settings, measured in usability testing.
2. Is green the right accent long-term, or should the accent be per-list (user-chosen) with green as default?
3. Do we keep the handwritten "— Maya" signature on journal entries in any form?
4. iPad: adopt `NavigationSplitView` with a sidebar in a follow-up, or keep the phone layout scaled?

## 14. Appendix

### 14.1 Files expected to change

- **New:** `DesignSystem/DS.swift`, `DesignSystem/Tokens/*`, `DesignSystem/Modifiers/*`,
  `DesignSystem/Components/*`, colour assets, `HechoTests/DesignSystem/*`, `HechoUITests/*`.
- **Modified:** every file in `Views/`, `Navigation/MainTabView.swift`, `Navigation/Router.swift` (`AppTab`),
  `Components/ArtworkView.swift` (palette), `Components/StoredImage.swift` (corner/fill handling),
  `Models/Enums.swift` (`Category.tint` removed), `Resources/Assets.xcassets` (colour sets), README.
- **Deleted (Phase 5):** `DesignSystem/PaperBackground.swift`, `DesignSystem/CardModifiers.swift`,
  `Components/Polaroid.swift`, `Navigation/ScrapbookTabBar.swift`, old `Theme` shim, `Progress.swift`'s
  `StitchedProgressBar`.
- **Untouched:** `Models/` (except `Category.tint`), `Services/`, `ViewModels/`, `App/AppEnvironment.swift`,
  `Resources/SampleData.swift`.

### 14.2 Definition of done (per screen)

- [ ] Uses only `DS` tokens and Quiet components
- [ ] Light, dark, AX3 snapshots recorded and reviewed
- [ ] `performAccessibilityAudit()` passes
- [ ] VoiceOver reads every control with a meaningful label and state
- [ ] Empty, loading and error states designed and reachable in previews
- [ ] No behaviour change: existing tests and UI flow tests green
