# CustomKoCharms

Adds 30 color charms to [Bookshelf](https://github.com/AndyHazz/bookshelf.koplugin) in KOReader. [Avatar](previews/avatar.png) · [Villains](previews/villains.png) · [Legends](previews/legends.png)

## Update from 1.1.2 or 1.1.3

Open **Tools → More tools → CustomKoCharms → Check for updates**, confirm **Install** and restart KOReader. No helper file is needed for either version.

Villains and Legends have 20 new illustrations. Avatar is unchanged from 1.1.3. On the first restart the plugin compares the previous stock file hashes and refreshes matching images. A personal edit at a stock filename takes priority. Your imported collections and enabled selections stay in place. The preview sheets above show approximate scale against reference books. Narrow shelf gaps can produce smaller figures.

## Recover “Secure update unavailable” on KOReader 2026.07.1

Versions 1.1.0 and 1.1.1 require a hostname helper absent from the KindleHF build. They stop before reaching GitHub. A one-time file transfer restores the in-app updater.

1. Save [2-customkocharms-112.lua](https://github.com/Tintprxy/CustomKoCharms/releases/download/v1.1.2/2-customkocharms-112.lua) to **koreader/patches/**. Keep the exact filename. Enable KOReader user patches.
2. Restart KOReader and choose **Tools → More tools → CustomKoCharms → Check for updates**.
3. Confirm **Install**, then restart. Verify **1.1.4** in the menu. You can remove the helper now. It is inactive on the patched version.

The helper runs the corrected updater in memory. It keeps HTTPS chain and hostname checks, SHA-256 validation, automatic backup and rollback. You do not need to reinstall the plugin or replace any artwork. [Release checksums](https://github.com/Tintprxy/CustomKoCharms/releases/download/v1.1.2/SHA256SUMS) cover both files.

If another error appears, record the full message. Look for `[CustomKoCharms update]` in `koreader/crash.log` on Kindle. Enable KOReader verbose logging for progress messages. Check the Kindle clock and Wi-Fi for certificate errors. A missing CA bundle requires restoring KOReader’s original **data/ca-bundle.crt** from the matching official package.

## First installation

1. Exit KOReader. Extract [CustomKoCharms.zip](https://github.com/Tintprxy/CustomKoCharms/releases/latest/download/CustomKoCharms.zip) into **koreader/plugins/**.
2. Restart KOReader. All three collections are on. Open **Tools → More tools → CustomKoCharms** for versions, selections and updates.

Requires enabled Bookshelf 6.0.2 or 7.0.2–7.0.x. The plugin checks its version and rendering methods automatically. It uses existing spine ornament slots. If none appear, check Bookshelf's spine view, nonzero ornament frequency and at least one enabled native ornament. Other layouts and books stay unchanged.

**Coming from 1.0.0?** That version has no updater. Back up the old plugin folder before extracting over it once. Restore any locally edited stock PNGs from your copy. Future in-app updates preserve them automatically.

## Update and undo

Choose **Check for updates** even if the renderer is inactive. GitHub releases are public. No token is needed. If an older version asks for a token, cancel and check GitHub availability.

Confirm **Install** and restart when prompted. The updater verifies the release checksum, stages the ZIP and retains your collections, including edited images. KOReader stores your preferences separately. **Roll back** restores the previous plugin and its original stock artwork while keeping your edits and imports. Restart again after restoring.

If a folder swap fails the installer tries to restore the backup immediately. For recovery after power loss, exit KOReader, move the damaged folder off the Kindle and rename the newest complete `customkocharms.koplugin.backup-<number>` in plugins to `customkocharms.koplugin`. Ignore .stage folders. Older backups may be moved to your computer to free space. To uninstall, exit and remove only the plugin folder after saving any personal art.

## Personalize

Tap a collection to toggle it or individual files. Hold a filename to preview. Add transparent PNGs or simple SVGs in `customkocharms.koplugin/collections/my-set/` and reopen the menu. Names like fox--01.png and fox--02.png share one character. Native ornament gestures still target the original piece.

[Technical notes, testing and credits](https://github.com/Tintprxy/CustomKoCharms/blob/main/DEVELOPMENT.md) · [AGPL v3](LICENSE) covers software only. Artwork is adapted from supplied references. Third-party characters belong to their rights holders.
