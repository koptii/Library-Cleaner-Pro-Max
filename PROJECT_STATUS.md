# Library Cleaner Pro Max

## Baseline audit · 15 December 2026

Before edits, all tracked files matched GitHub main at cf2c059f142941e69112bea70f6438ededed970d. This download has no Git history. Comparison used a separate checkout. The GPL license and upstream attribution remain intact.

## Build and configuration

- Open LibraryCleaner.xcodeproj and choose LibraryCleaner. The iPhone app targets iOS 18+, uses Swift 6 and retains the original bundle ID. The Swift module remains PhotoCleanup for the tests.
- Restored both test targets and a shared scheme from project.yml with XcodeGen 2.49.1. Updated CI, packaging, seed script and setup instructions to use the same project and identifier. Keep signing overrides in ignored Config/Local.xcconfig.
- Simulator app and test builds passed. Xcode reports a recommended settings advisory and skips App Intents metadata because there are no intents.
- UI tests skip physical devices. Use a disposable simulator with synthetic photos only. The suite resets progress, edits albums and confirms a deletion.
- Fixed the duplicate keepGreen accessor in XcodeGen. Built and launched on iPhone 17 Pro with iOS 27.3. Verified that Swipe review opens Timeline directly across month boundaries. All 102 tests in the selected unit run passed. The earlier full run was interrupted to install the timeline change. The updated UI suite remains unverified. Testing paused for hands-on use. Only Library Cleaner Samples should remain running.

## Architecture and feature inventory

- After onboarding and library loading, the app opens directly on the swipe timeline. The top-left ellipsis opens library tools. Returning restores the existing swipe session. App and test targets build. The new launch flow has not been run on the simulator during hands-on use.

- Free up space now supports custom Before, After and Between dates. Before and After exclude the selected day. Between includes both days. Added boundary tests and built the app and tests without interrupting hands-on simulator use. The new tests have not run yet.

SwiftUI screens share an observable AppModel and Router. Domain types compute snapshots, filters, decisions and apply plans. PhotoKitLibrary handles Photos access. JSON stores hold pending decisions, size cache and cleanup history. The tests use fake libraries for isolated checks.

- Swipe review opens a continuous newest-first timeline. The month picker has been removed. Filters and sorting live in the timeline. Undo, nearby grid, zoom, bulk selection, older media, screenshots, large videos, albums, sharing, library totals, history and review before applying are implemented. Favorites and protected albums are rechecked during apply.
- Scanner uses local resources for SHA-256, Vision for consecutive shots within five minutes, thumbnail edge contrast for low detail and dates for old screenshots. Cloud-only originals can be skipped. Preview may request iCloud data.
- Black backgrounds and iOS 26 glass with material fallback are present. No external analysis service or tracking dependency identified.

## Next milestones

1. Strengthen deletion safety. Group selection leaves one copy at queue time, but Apply lacks group context after other modes change decisions. Verify permission changes, cancellation, interruptions and cloud-only assets on a dedicated test library.
2. Add incremental scan caching and faster cancellation during large reads. Measure responsiveness with 50,000+ items. Current size caching does not cache scan results.
3. Add best-shot suggestions, stronger blur assessment and a detailed storage breakdown. Keep swipe review continuous across years.
4. Add optional photo and video compression to new copies. Preserve originals. Validate export quality, metadata and free-space failures.
5. Test on iOS 18 and physical hardware with a test library, including haptics, sharing and signing. Keep personal photos out of automated testing.
