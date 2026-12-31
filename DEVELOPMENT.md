# Development

Use Python 3.12 on Linux with libarchive.so.13 and libcrypto.so.3 installed.

```sh
python -m pip install -r requirements.txt
python scripts/import_spritesheet.py my-sheet.png my-set --columns 5 --rows 2
python scripts/package.py
KOREADER=/path/to/koreader BOOKSHELF6=/path/to/bookshelf6 BOOKSHELF=/path/to/bookshelf.koplugin KOREADER_BASE=/path/to/koreader-base python tests/test_all.py -v
```

Inspect previews before packaging. Red cells indicate boundaries requiring review. Correct the source or use --accept-edges after review. Existing output names are overwritten. The three supplied collections are AI adaptations of the inline reference sheets.

The migration tests read v1.1.0 and v1.1.1 from Git commits e30998f and af797d2. Use a full checkout. See the workflow for pinned dependencies.

## Integration

[Bookshelf 6.0.2](https://github.com/AndyHazz/bookshelf.koplugin/tree/5f726c253c5cb4d5a2a2137af52731562e1cb9b7) and 7.0.2 both scan loose files and one level of packs in settings/bookshelf/ornaments and the legacy icons/bookshelf.ornaments directory. Both use parseHeader for SVG, parsePngHeader for PNG, sizeFor and place for geometry, and Ornament:paintTo with render(entry, width, height, inverting, mirror). Both use an 80% default standing height. Custom images fit within those native slots. Version 6 has no page snapshot, speculative page or keyboard ring methods. Only the 7.x adapter wraps _pagePxCapture and _pageAheadSafe and draws paintKeyRing. The plugin delegates image caching and 7.x contrast to the upstream renderer.


- [KOReader PluginLoader](https://github.com/koreader/koreader/blob/9192014d8bd82a91dc1012473be0f238dedfdb54/frontend/pluginloader.lua) supplies the active path and enabled plugin metadata. Only folders ending in .koplugin are loaded.
- [Bookshelf 7.0.2](https://github.com/AndyHazz/bookshelf.koplugin/tree/37a57d36053df4714790267d4b641f9a3b0c4195) supplies ornament slots, metrics and cached renders. The plugin wraps methods in memory. On 7.x it suppresses page snapshots and speculative builds while active to avoid stale selections. Page turns may be slower. Other 7.0.x patches from 7.0.2 onward require matching methods. Future minor versions require review.
- [KOReader frontend](https://github.com/koreader/koreader/tree/9192014d8bd82a91dc1012473be0f238dedfdb54/frontend/ui) provides NetworkMgr:runWhenConnected, Trapper:wrap, dismissableRunInSubprocess, confirm, InputDialog and InfoMessage.
- [KOReader base](https://github.com/koreader/koreader-base/tree/6e4bc81af4e04f78d81677a323a780a71b29702a) provides LuaSec 1.3.2, the CA bundle, LibreSSL and ffi/archiver. The updater requires those features. It fetches GitHub's latest stable release only, checks the Bookshelf family marker and SHA-256 from GitHub, and accepts only plugin Lua, listed documentation and collection PNGs. The checksum detects corruption. Trust rests on GitHub HTTPS and repository access controls.
- Device tests pending for menu placement, Colorsoft color and alpha, Wi-Fi, TLS, token entry, confirmation, free space, folder swaps, reboot persistence, rollback and other installed mods. Automated tests use simulated UI, filesystem bindings and HTTP, real LuaJIT, KOReader's archive reader, host libarchive and OpenSSL.

## Credits

AndyHazz and contributors maintain Bookshelf separately under AGPL v3. KOReader is a separate AGPL project. Retain license and copyright notices, document changes, and provide corresponding source when distributing covered software. See LICENSE including section 13 for network use. No rights to artwork or underlying characters are granted. Dragon Ball, Naruto and Sonic characters and marks belong to their respective rights holders. No affiliation or ownership is claimed.


## KindleHF 2026.07.1

The installed 1.1.1 code asserted ssl.checkhostname at ckc_updates.lua line 27. The protected task caught that assertion at lines 99–101, masking the cause. No DNS lookup, HTTPS request or checksum operation had occurred. The release build contains data/ca-bundle.crt and libcrypto.so.57. Use LuaSec’s peer verification and SNI, then X509_check_host with partial wildcards disabled on the connected socket’s leaf certificate. LuaSocket can only send after both succeed. Automatic redirects are disabled. A single GitHub asset redirect is allowed and independently verified.

Run tests/kindle.py against the extracted official KindleHF build as in CI. The loopback fixture uses a temporary test certificate, checks that untrusted chains and incorrect names receive zero HTTP requests, and exercises a full-sized download with mocked UI. The live test uses the official bundle unchanged. Installation and rollback use separate disposable directories in the update suite. Emulation cannot verify physical Wi-Fi prompts, touchscreen interaction, subprocess behavior or Kindle storage under power loss.

## Artwork and positioning in 1.1.3

The 1.1.2 source sheets at commit 5e9c827 include portraits with no lower body (particularly Legends) and abrupt edges on shoes, seating and torsos. Their transparent export margins could not restore those details. The new reference-guided drawings use row-specific transparent gutters, 256 px RGBA canvases and a common exclusive bottom bound of 254. The previews show a 160 px slot with a 200 px reference book. Bookshelf determines the available width.

Both supported versions use stand_h minus pl.above minus the rounded lift for standing pieces. The old code painted to pl.h, so an overhang could push the image into the plank. We retain stand_h from place, reverse the standing offset, and account for the post-layout row movement of hanging pieces. Tests run upstream ornamentY and _hangUnder against both checkouts. Book layout, native assets, and hit rectangles remain under Bookshelf control.

The 1.1.2 installer copies the local collections over the ZIP contents. Package names prefixed ckc114_ avoid that collision. scripts/package.py writes ckc_stock.lua with the stock hashes from assets/stock-112.json, assets/stock-113.json and the new PNGs. On startup ckc_art.lua verifies incoming bytes and atomically renames each into its canonical path only if absent or identical to old stock. A verified incoming copy is discarded when the existing file differs. Normal startup skips absent staging files. No image conversion runs on the device.

## Regenerate the two 1.1.4 sheets

Adjacent scenes extend into each other's grid cells. Use connected alpha regions to preserve each silhouette. Review the resulting previews before packaging.

```sh
python scripts/import_spritesheet.py assets/source/villains.png villains --silhouettes
python scripts/import_spritesheet.py assets/source/legends.png legends --silhouettes
```
