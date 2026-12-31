# CustomKoCharms

Adds 30 color charms to [Bookshelf](https://github.com/AndyHazz/bookshelf.koplugin) in KOReader. [Avatar](previews/avatar.png) · [Villains](previews/villains.png) · [Legends](previews/legends.png)

## Install

1. Exit KOReader. Extract [CustomKoCharms.zip](https://github.com/Tintprxy/CustomKoCharms/releases/latest/download/CustomKoCharms.zip) into **koreader/plugins/**.
2. Restart KOReader. All three collections are on. Open **Tools → More tools → CustomKoCharms** for versions, selections and updates.

Requires enabled Bookshelf 7.0.2–7.0.x. The plugin checks its version and rendering methods automatically. It uses existing spine ornament slots. If none appear, check Bookshelf's spine view, nonzero ornament frequency and at least one enabled native ornament. Other layouts and books stay unchanged.

**Coming from 1.0.0?** That version has no updater. Back up the old plugin folder before extracting over it once. Restore any locally edited stock PNGs from your copy. Future in-app updates preserve them automatically.

## Update and undo

Choose **Check for updates**. This private repository requires a [fine-grained GitHub token](https://github.com/settings/personal-access-tokens/new) with read-only Contents access to Tintprxy/CustomKoCharms. Enter it only in the masked prompt. The plugin keeps it in memory until KOReader exits. No account or network is needed for normal use.

Confirm **Install** and restart when prompted. The updater verifies the release checksum, stages the ZIP and retains your collections, including edited images. KOReader stores your preferences separately. **Roll back** restores the previous plugin while keeping the current art. Restart again after restoring.

If a folder swap fails the installer tries to restore the backup immediately. For recovery after power loss, exit KOReader, move the damaged folder off the Kindle and rename the newest complete `customkocharms.koplugin.backup-<number>` in plugins to `customkocharms.koplugin`. Ignore .stage folders. Older backups may be moved to your computer to free space. To uninstall, exit and remove only the plugin folder after saving any personal art.

## Personalize

Tap a collection to toggle it or individual files. Hold a filename to preview. Add transparent PNGs or simple SVGs in `customkocharms.koplugin/collections/my-set/` and reopen the menu. Names like fox--01.png and fox--02.png share one character. Native ornament gestures still target the original piece.

[Technical notes, testing and credits](https://github.com/Tintprxy/CustomKoCharms/blob/main/DEVELOPMENT.md) · [AGPL v3](LICENSE) covers software only. Artwork is adapted from supplied references. Third-party characters belong to their rights holders.
