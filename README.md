<img src="assets/icon.svg" width="64" height="64" alt="">

# Library Cleaner Pro Max

An iPhone photo and video cleaner built on [Photo Cleanup](https://github.com/kankunnawat/photo-cleanup). The interface uses OLED black, Liquid Glass on iOS 26+ and translucent materials on iOS 18–25.

## First time in Xcode

1. Open Xcode 26 or newer once. Finish setup and install iOS platform support and an iPhone simulator runtime if prompted.
2. [Download this project](https://github.com/koptii/Library-Cleaner-Pro-Max/archive/refs/heads/main.zip), unzip it and double-click **LibraryCleaner.xcodeproj**. No Terminal or XcodeGen is needed for this version.
3. In the top toolbar select **LibraryCleaner** and an iPhone simulator. Press **⌘R**. Drag some test photos onto the simulator and allow full Photos access there.
4. For your own iPhone, sign in under **Xcode → Settings → Accounts**. Click the blue project icon, then **Targets → LibraryCleaner → Signing & Capabilities**. Keep automatic signing on and choose your team. If the identifier is unavailable, replace it with a unique one.
5. Connect your iPhone by cable, trust the Mac and enable **Settings → Privacy & Security → Developer Mode** on the phone if prompted. Select the phone in the Xcode toolbar and press **⌘R**.

The checked-in project and XcodeGen use the same bundle identifier. Keep it unchanged between installs to retain local decisions.

## Scan library

After setup, the app opens directly on the swipe timeline. Tap the top-left **•••** button to see library totals, cleanup tools and settings. Use Back to return to swiping.

Open **Scan library**, choose a mode and start a scan. No results are preselected. Tap a thumbnail for a larger preview. Select unwanted items, queue them, then review the pending bar on the home screen before applying changes.

- **Duplicates** compares SHA-256 digests of single-resource photos and videos with matching dimensions. Paired Live Photos and multi-resource edits are excluded. Identical file contents can have different album memberships, dates or captions.
- **Similar** compares adjacent photo thumbnails within five minutes of a group’s first shot using Apple Vision. It can miss matches and group distinct moments.
- **Old screenshots** offers a saved 30–365 day cutoff for manual review. Tap the storage summary below the cleanup modes for a dated history of completed deletions.
- **Low detail** flags low edge contrast. It cannot reliably distinguish blur from intentional softness.

Only undecided, unprotected items are scanned. The scanner requests local resources only. Previewing a result can still fetch media from iCloud. Stop takes effect after the current item. At least one available item must remain in each match group when queuing. Always review the final selection, especially after changing albums or using other cleanup modes.

The app requires **full Photos access** to check protections. Test with sample media on a simulator or spare device first.

## Other tools

- **Swipe review.** Open one continuous timeline, newest first. Swipe right to keep or left to queue a deletion. Filter by Photos or Videos, change the sort order, or shuffle. Tap Around this time or pinch a card closed to see nearby items within three days. Tap Select and drag across tiles to choose several.
- **Free up space.** Choose an age preset or Custom. Before and After exclude the selected day. Between includes both dates. Tap items to keep them, filter by media type or sort by size, then review your choices.
- **Large videos.** Lists your videos biggest first, so you can pick the ones to delete. You can sort them newest first instead.
- **Screenshots.** Every screenshot starts selected, so clearing them takes a few taps. Sort them biggest first to find the large ones. Tap Select, then drag across tiles to pick many; it works in Large videos too.
- **The Keep album.** Photos you keep go into a normal Photos album named Keep. It survives a reinstall, and you can edit it in Photos.
- **Albums and sharing.** Add the photo on screen to any album, or a new one, and share it through the iOS share sheet.
- **Protected albums.** Every album you made is protected by default. Switch one off in Settings to let its photos come up for deletion.

The app deletes nothing until you tap the delete button on the review screen.
To see a photo full screen, or play a video, before you decide, touch and hold it in a grid or tap the card in the swipe deck.
Pinch or double-tap a photo there to zoom in and check its detail.

## Privacy

The app has no network code, no analytics and no accounts.
Your photos leave the phone only when you tap Share.
If iCloud Photos keeps only a small copy of a photo on the phone, iOS may download the full version from your iCloud library when the app shows it, plays it or shares it.

## Before you delete anything

- **Back up first.** The app cannot see your backup, so make sure it is complete before you delete.
- **iOS confirms every delete.** Every delete goes through iOS, which asks you to confirm it.
- **Deleted items go to Recently Deleted.** They stay there for 30 days and still use space until you empty it (in Photos, under Utilities > Recently Deleted).
- **Some photos are never deleted.** Favorites, hidden photos, the Keep album and protected albums never come up for deletion.
- **Delete in batches.** Delete a few thousand items at a time at most. In Free up space, start with an older cutoff and move it forward in steps.
- **iCloud Photos deletes everywhere.** If iCloud Photos is on, a delete here also deletes the photo from iCloud and your other devices.

## Build an unsigned IPA

On a Mac with Xcode 26+ and XcodeGen, run `scripts/build-ipa.sh` from the repository root. The output is `build/LibraryCleaner-unsigned.ipa`. It must be signed for your device. For personal development, running from Xcode is simpler.

## Developer setup with XcodeGen and test targets

You need a Mac with Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) and a free Apple ID.

1. In Xcode, open Settings > Accounts and add your Apple ID.
   Select it, click Manage Certificates, and add an Apple Development certificate.
2. Copy the example settings file:

   ```sh
   cp Config/Local.xcconfig.example Config/Local.xcconfig
   ```

3. In `Config/Local.xcconfig`, set `DEVELOPMENT_TEAM` to your team ID and `BUNDLE_ID_PREFIX` to a prefix you own, for example `com.yourname`.
   Your team ID is the Organizational Unit of your Apple Development certificate in Keychain Access.
   The app's bundle ID becomes `<prefix>.LibraryCleanerProMax`.
   If someone else already uses that ID, the build fails with "bundle identifier not available"; pick another prefix.
4. Run `xcodegen generate && open LibraryCleaner.xcodeproj`. In Xcode choose the LibraryCleaner scheme, your team and connected phone, then press Run. Alternatively, use the commands below.

   Connect the iPhone and turn on Developer Mode (Settings > Privacy & Security > Developer Mode).
   Then build and install, using the iPhone name shown in Settings > General > About > Name:

   ```sh
   xcodegen generate
   xcodebuild build -project LibraryCleaner.xcodeproj -scheme LibraryCleaner -configuration Release \
     -destination 'platform=iOS,name=<iPhone name>' -derivedDataPath build/device \
     -allowProvisioningUpdates
   xcrun devicectl device install app --device '<iPhone name>' \
     build/device/Build/Products/Release-iphoneos/LibraryCleaner.app
   ```

5. The first time, open Settings > General > VPN & Device Management on the iPhone and trust your developer profile.

A free Apple ID profile expires after 7 days.
Build and install again when the app stops opening.
Installing over the old copy with the same `BUNDLE_ID_PREFIX` keeps its pending decisions, and the Keep album lives in Photos, so nothing is lost.

## Requirements

An iPhone with iOS 18 or later.

## Test

**Use a fresh simulator with generated media only.** UI tests reset app progress, modify albums and confirm a photo deletion.
Seed them first, then run the unit and UI tests:

```sh
xcodegen generate
scripts/seed-simulator.sh <simulator-udid>
xcodebuild test -project LibraryCleaner.xcodeproj -scheme LibraryCleaner \
  -destination 'platform=iOS Simulator,id=<simulator-udid>'
```

The seed script adds a small and a big photo to each of the last 12 months, and 72 photos on 15 June 2020, with 3 on each of the two days before.
A simulator seeded before the busy day existed needs only that day: `scripts/seed-simulator.sh <simulator-udid> 0`.

The seed script grants photo access to `com.koptii.LibraryCleanerProMax`, the default bundle ID.
If `Config/Local.xcconfig` sets another prefix, pass the same one to the script:

```sh
BUNDLE_ID_PREFIX=com.yourname scripts/seed-simulator.sh <simulator-udid>
```

The UI test accepts the photo access prompt if it appears.
`simctl privacy grant photos` writes an old-style grant that PhotoKit's read-write check does not accept on iOS 26.

The design notes are in `docs/specs/`, and the build plans are in `docs/plans/`.

## License

Copyright (C) 2026 kankunnawat

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
See the GNU General Public License for more details.

The full license text is in [LICENSE](LICENSE).
