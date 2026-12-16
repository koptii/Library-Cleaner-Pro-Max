<img src="assets/library-cleaner-glass.png" width="64" height="64" alt="Library Cleaner Pro Max app icon">

# Library Cleaner Pro Max

Find duplicate photos, sort through screenshots and see which videos take up the most space on your iPhone. You choose what to keep and review every deletion.

**[Download the latest IPA](https://github.com/koptii/Library-Cleaner-Pro-Max/releases/latest/download/LibraryCleaner-unsigned.ipa)** · [Release notes](https://github.com/koptii/Library-Cleaner-Pro-Max/releases/latest) · [Installation guide](#installation)

Requires an **iPhone running iOS 18 or later**. The download is unsigned. You’ll need to sign the IPA before installing it.

## What should I try first?

| What you want to do | Where to start |
| --- | --- |
| Sort through recent photos one by one | Swipe right to keep or left to mark for deletion. |
| Find repeated shots | Tap **••• → Scan library → Duplicates** for identical files or **Similar** for photos taken close together. |
| Make room quickly | Open **••• → Large videos** to see the biggest files first. |
| Review old screenshots | Choose **Scan library → Old screenshots** and pick an age limit. |
| Review a date range | Open **Free up space** and choose **Custom**. |

## Before you delete anything

**Back up your photos first.** If you use iCloud Photos, deleting a photo here also removes it from iCloud and your other synced devices.

- Swiping left puts an item in a queue. You can change your mind before you confirm.
- The app protects Favorites, hidden photos, the **Keep** album and protected albums. Albums you create are protected by default. Check **Settings** before switching protection off.
- **Scan library** starts with nothing selected. The separate **Screenshots** tool starts with **every eligible screenshot selected**. Check the selection carefully.
- Deleted items normally stay in **Photos → Utilities → Recently Deleted** for 30 days. You can recover them there before they’re permanently removed.

## How do I review a batch?

1. Start with a few photos. Tap the photo on the main screen or press and hold a thumbnail to see it full size. Pinch to zoom.
2. Select the items you want to remove. When reviewing a group of similar photos, leave at least one copy. Check details like captions, dates and albums before choosing.
3. Tap the pending bar on the home screen. Review the list, tap the delete button and confirm in iOS only when you’re sure.

## Installation

1. [Download LibraryCleaner-unsigned.ipa](https://github.com/koptii/Library-Cleaner-Pro-Max/releases/latest/download/LibraryCleaner-unsigned.ipa).
2. **[Sign online with Sign Pro Max Web](https://koptii-pro-max-apps.silveryrobin32.chatgpt.site/sign.html)** and choose the downloaded IPA.
3. Select your .p12 certificate and a .mobileprovision profile for your device. Enter the certificate password.
4. Tap **Sign IPA**, save the signed copy and install it with a compatible installer such as Apple Configurator on a Mac.

Need signing files? See [Certificate Providers](https://koptii-pro-max-apps.silveryrobin32.chatgpt.site/#certificates) for Apple’s official option and clearly labeled unofficial services. Certificates can expire or be revoked. You may need to sign the app again.

**Developer Mode missing?** Install the development-signed app first. Follow the [first-time setup guide](https://koptii-pro-max-apps.silveryrobin32.chatgpt.site/#developer-mode) to find the switch, restart and confirm.

The app needs full Photos access to check which items are protected. Back up your library first. If you use iCloud Photos, deletions sync across your devices.

Prefer an app? [Sign Pro Max](https://github.com/koptii/Sign-Pro-Max#install-sign-pro-max) also runs on Mac, iPhone and iPad. You can also build from source with Xcode on a Mac.

<details>
<summary>Build from source or try sample photos in the iPhone simulator</summary>

1. Open Xcode 26 or newer once. Finish setup and install iOS platform support and an iPhone simulator runtime if prompted.
2. [Download this project](https://github.com/koptii/Library-Cleaner-Pro-Max/archive/refs/heads/main.zip), unzip it and double-click **LibraryCleaner.xcodeproj**. No Terminal or XcodeGen is needed for this version.
3. In the top toolbar select **LibraryCleaner** and an iPhone simulator. Press **⌘R**. Drag some test photos onto the simulator and allow full Photos access there.
4. For your own iPhone, sign in under **Xcode → Settings → Accounts**. Click the blue project icon, then **Targets → LibraryCleaner → Signing & Capabilities**. Keep automatic signing on and choose your team. If the identifier is unavailable, replace it with a unique one.
5. Connect your iPhone by cable, trust the Mac and enable **Settings → Privacy & Security → Developer Mode** on the phone if prompted. Select the phone in the Xcode toolbar and press **⌘R**.

The checked-in project and XcodeGen use the same bundle identifier. Keep it unchanged between installs to retain local decisions.

With a free Apple Account, you’ll need to reinstall from Xcode every seven days. The **Keep** album lives in Photos and survives a reinstall.

</details>

## Common questions

### Why did a scan miss some photos?

Scans skip protected items, items you’ve already reviewed and originals available only in iCloud. **Duplicates** compares file contents and skips paired Live Photos and some edited files. **Similar** looks for nearby shots taken within five minutes. **Low detail** can flag intentionally soft photos, so check the preview.

### Where do my photos go?

The app analyzes photos on your phone. It has no account system or analytics. When you preview, play or share an item, iOS may download the original from iCloud. You can share an item yourself using the iPhone share menu.

<details>
<summary>More ways to sort and review photos</summary>

Filter the timeline by photos or videos, change the order or shuffle. Tap **Around this time** or pinch a card closed to see nearby items within three days. Tap **Select** and drag across thumbnails to choose several.

In **Free up space**, **Before** and **After** exclude the selected day. **Between** includes both dates. In **Scan library**, tap the storage summary to see past cleanups.

</details>

<details>
<summary>Developer guide, unsigned IPA builds and tests</summary>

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

</details>

## Credits and license

Library Cleaner Pro Max is based on [Photo Cleanup by kankunnawat](https://github.com/kankunnawat/photo-cleanup).

Copyright (C) 2026 kankunnawat

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
See the GNU General Public License for more details.

The full license text is in [LICENSE](LICENSE).
