# Hecho — collect moments, not things

A native iOS (SwiftUI, iOS 17+) social bucket list and memory scrapbook.
*Hecho* is Spanish for "done".

## Running

Open `Hecho.xcodeproj` in Xcode 16+ and run the **Hecho** scheme on an iPhone simulator.
No dependencies, keys or servers are needed: everything runs on-device with sample data.

```bash
xcodebuild -project Hecho.xcodeproj -scheme Hecho -destination 'platform=iOS Simulator,name=iPhone 16 Pro' test
```

The project uses Xcode 16 *folder-synchronized groups*: any file added under `Hecho/` or
`HechoTests/` is compiled automatically. No `project.pbxproj` edits are needed.

## Architecture (MVVM + repositories)

```
Hecho/
  App/            HechoApp (entry), AppEnvironment (composition root / DI)
  DesignSystem/   Theme tokens (colour, type, spacing, motion), paper background, button styles
  Components/     Reusable views: Polaroid, WashiTape, ArtworkView, StoredImage, Avatar, cards, chips, states
  Navigation/     Router (tab + per-tab paths + sheets), custom tab bar, MainTabView
  Models/         Plain value types (User, BucketList, ListMember, Experience, Memory, Media, Comment, Reaction, ScheduledEvent…)
  ViewModels/     @Observable view models, one per screen, plus shared read queries
  Views/          Screens, grouped by feature
  Services/
    Database/     Repository protocols, SwiftData entities, LocalStore implementation
    Storage/      MediaStorageService (local file store) + image cache
    AI/           AIService protocol, MockAIService, BackendAIService (no client-side secrets)
    Authentication/ AuthService + SessionStore
    Notifications/  Local reminders (UserNotifications)
    Location/       MapKit place search
    Subscriptions/  EntitlementService (StoreKit 2 seam)
  Resources/      Assets, SampleData
```

**Data flow.** Views → view models → *repository protocols* → `LocalStore` (SwiftData).
Views and view models only ever see domain value types and protocols, so a `RemoteStore`
(Spring Boot REST + PostgreSQL) can replace `LocalStore` in `AppEnvironment` without UI changes.
Every write bumps `DataChangeTracker.version`; screens reload with `.task(id: changes.version)`.

**Persistence.** SwiftData entities are flat (foreign keys as UUIDs) to mirror the planned
relational schema. Ownership and cascade rules live in `LocalStore`:
- List → members, experiences → (memories → media, comments, reactions), events, comments, reactions.
- Every list has exactly one `.owner` member; the owner can't be removed.
- Roles: **owner** (everything), **editor** (add/edit/complete experiences), **viewer** (read, comment, react). See `ListPermissions`.

**Privacy.** Memory visibility (only me / friends / everyone) is enforced when reading other people's
memories. Others' memory locations only appear on maps if they opt in (`shareMemoryLocations`).

## What's real vs. simulated

| Area | Status |
|---|---|
| Lists, experiences, memories, photos, comments, reactions, follows, blocks, reports | Real, persisted on-device |
| Other people | **Sample profiles** (labelled "Sample"). Nothing is sent to anyone. |
| Collaboration across devices | Needs the backend (below) |
| AI (journal drafts, recommendations, recaps, search) | `MockAIService`, offline templates |
| Premium | Developer toggle in Settings; StoreKit not wired |

## Activating external services

**Backend (collaboration, discovery, sync).**
1. Implement the REST API (Spring Boot + PostgreSQL + object storage for media).
2. Write `RemoteStore` conforming to `UserRepository`, `BucketListRepository`, `ExperienceRepository`,
   `MemoryRepository`, `SocialRepository`, `EventRepository` (all methods are already `async throws`).
3. Replace `LocalMediaStore` with an uploader that uses signed upload URLs from the API.
4. Replace `LocalAuthService` with Sign in with Apple → backend session token (stored in the Keychain).
5. Swap the implementations in `AppEnvironment.init`.

**AI.** Never ship a model-provider key in the app. Deploy the endpoints listed in
`Services/AI/BackendAIService.swift`. The server holds the provider key, authenticates the
user's session token and checks Premium. Then construct `BackendAIService(baseURL:sessionToken:)` in
`AppEnvironment.live()`. AI output is always a draft that the user must approve.

**Subscriptions.** Add a StoreKit 2 configuration and products, then implement a
`StoreKitEntitlementService` that observes `Transaction.currentEntitlements` / `Transaction.updates`
and drives `tier`. Feature gates already call `isUnlocked(_:)`.

## Milestone status

- **Milestone 1** (done): project, design system, navigation, onboarding, Home, Profile (with edit and Settings).
- **Milestone 2** (done): list create/edit/delete/duplicate/reorder/search/filter; list detail (list/grid,
  progress, collaborators, comment counts); experience create/edit with MapKit place search; and the
  **"Hecho!" completion flow** (`CompleteExperienceView`): checking an experience off opens a sheet with a
  stamp animation, completion date, place (with an opt-in map pin), who was there, a short note and memory
  visibility, then either saves a memory or just checks it off. Un-checking asks first and keeps memories.
- Already functional ahead of schedule: memory scrapbook page with reactions and comments, Discover
  (search, filters, follow, save ideas), Map with filters.
- Next: multi-photo/video memories with captions and "Help me tell this story" (M3), collaborator
  invite and role management UI (M4), calendar and reminders UI (M5).
