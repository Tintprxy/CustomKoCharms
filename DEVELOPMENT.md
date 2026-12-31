# Development

Use Python 3.12 on Linux with libarchive.so.13 and libcrypto.so.3 installed.

```sh
python -m pip install -r requirements.txt
python scripts/import_spritesheet.py my-sheet.png my-set --columns 5 --rows 2
python scripts/package.py
KOREADER=/path/to/koreader BOOKSHELF6=/path/to/bookshelf6 BOOKSHELF=/path/to/bookshelf.koplugin KOREADER_BASE=/path/to/koreader-base python tests/test_all.py -v
```

Inspect previews before packaging. Red cells indicate boundaries requiring review. Correct the source or use --accept-edges after review. Existing output names are overwritten. The three supplied collections are AI adaptations of the inline reference sheets.

The migration tests read v1.1.0 from Git commit e30998f. Use a full checkout. See the workflow for pinned dependencies.

## Integration

[Bookshelf 6.0.2](https://github.com/AndyHazz/bookshelf.koplugin/tree/5f726c253c5cb4d5a2a2137af52731562e1cb9b7) and 7.0.2 both scan loose files and one level of packs in settings/bookshelf/ornaments and the legacy icons/bookshelf.ornaments directory. Both use parseHeader for SVG, parsePngHeader for PNG, sizeFor and place for geometry, and Ornament:paintTo with render(entry, width, height, inverting, mirror). Both use an 80% default standing height. Custom images fit within those native slots. Version 6 has no page snapshot, speculative page or keyboard ring methods. Only the 7.x adapter wraps _pagePxCapture and _pageAheadSafe and draws paintKeyRing. The plugin delegates image caching and 7.x contrast to the upstream renderer.


- [KOReader PluginLoader](https://github.com/koreader/koreader/blob/924d001730797e0d844b86837862d4ec5680b9e5/frontend/pluginloader.lua) supplies the active path and enabled plugin metadata. Only folders ending in .koplugin are loaded.
- [Bookshelf 7.0.2](https://github.com/AndyHazz/bookshelf.koplugin/tree/37a57d36053df4714790267d4b641f9a3b0c4195) supplies ornament slots, metrics and cached renders. The plugin wraps methods in memory. On 7.x it suppresses page snapshots and speculative builds while active to avoid stale selections. Page turns may be slower. Other 7.0.x patches from 7.0.2 onward require matching methods. Future minor versions require review.
- [KOReader frontend](https://github.com/koreader/koreader/tree/924d001730797e0d844b86837862d4ec5680b9e5/frontend/ui) provides NetworkMgr:runWhenConnected, Trapper:wrap, dismissableRunInSubprocess, confirm, InputDialog and InfoMessage.
- [KOReader base](https://github.com/koreader/koreader-base/tree/b34b9a7903544abb087669b094e86879ec0a4523) provides patched hostname-checking LuaSec, the CA bundle, LibreSSL and ffi/archiver. The updater requires those features. It fetches GitHub's latest stable release only, checks the Bookshelf family marker and SHA-256 from GitHub, and accepts only plugin Lua, listed documentation and collection PNGs. The checksum detects corruption. Trust rests on GitHub HTTPS and repository access controls.
- Device tests pending for menu placement, Colorsoft color and alpha, Wi-Fi, TLS, token entry, confirmation, free space, folder swaps, reboot persistence, rollback and other installed mods. Automated tests use simulated UI, filesystem bindings and HTTP, real LuaJIT, KOReader's archive reader, host libarchive and OpenSSL.

## Credits

AndyHazz and contributors maintain Bookshelf separately under AGPL v3. KOReader is a separate AGPL project. Retain license and copyright notices, document changes, and provide corresponding source when distributing covered software. See LICENSE including section 13 for network use. No rights to artwork or underlying characters are granted. Dragon Ball, Naruto and Sonic characters and marks belong to their respective rights holders. No affiliation or ownership is claimed.
