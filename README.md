# CustomKoCharms 1.0.0

A KOReader plugin for the spine view of [AndyHazz's Bookshelf](https://github.com/AndyHazz/bookshelf.koplugin).
Test target [7.0.2, 37a57d3](https://github.com/AndyHazz/bookshelf.koplugin/tree/37a57d36053df4714790267d4b641f9a3b0c4195).
Experimental on Kindle Colorsoft. No physical device test yet.

The three sheets in assets/source are AI adaptations of the supplied inline
references. Details differ from those references. The ZIP includes ten
full-color transparent PNGs per collection.

[Avatar](previews/avatar.png) · [Villains](previews/villains.png) · [Legends](previews/legends.png)

## Install on Kindle

1. With KOReader fully exited, back up the Kindle's koreader folder to your computer.
   Confirm Bookshelf is installed and working. Check its version in the plugin metadata.
   This add-on requires the ornament implementation described below.
2. Download **CustomKoCharms.zip** from [Releases](https://github.com/Tintprxy/CustomKoCharms/releases/tag/v1.0.0).
   Extract it on your computer. Copy the entire customkocharms.koplugin folder
   into the Kindle's koreader/plugins folder beside bookshelf.koplugin.
   Check for koreader/plugins/customkocharms.koplugin/main.lua with no extra nesting.
3. Eject safely and start KOReader. If necessary enable CustomKoCharms in
   Tools → More tools → Plugin management and restart. Open Tools → More tools →
   CustomKoCharms. Menu grouping varies by KOReader build.
4. Use Bookshelf's spine layout, enable ornaments for that shelf and choose
   a nonzero frequency. Leave at least one native ornament enabled in its
   theme. Check a few pages with room for decorations. No new slots are added.
   If the menu reports a missing dependency, verify Bookshelf and restart.
   For an older or separate Charms patch, disable this plugin until compatibility is checked.

## Controls

All collections start enabled. Tap a collection, then toggle Use collection
or individual filenames. Hold a filename for the KOReader image viewer.
For one collection, turn the others off and leave original mixing off.
Enable all collections respects individually hidden files. Restore defaults
resets both levels. If nothing usable remains, native Bookshelf takes over.

Opening a new shelf widget and changing the shelf or page can shuffle the deck.
Returning to a parked window may keep its choices. With both switches off,
the same order is used until Shuffle now. Changes apply on the next shelf paint.
A shuffle can happen to select a previous piece. Each file path is drawn once
per page. One pose per character groups custom filenames by the part before
a double hyphen. Surplus slots stay empty when choices run out. With only
Avatar and one pose enabled, expect one avatar. Mixing originals allows
Bookshelf's original choice in each slot. Native items have no pose metadata.

## Add artwork

Copy a folder such as collections/my-set inside customkocharms.koplugin.
Put PNGs or simple SVGs with a viewBox directly inside it. Use distinct filenames
like fox--sleeping.png and fox--reading.png. Use small transparent PNGs for color.
Restart or reopen the menu to scan. Rename replaced files to avoid stale renders.
Use only trusted local art. Bad headers are skipped. If decoding fails at paint
time the plugin falls back to the native slot. No network or Python is needed
on the Kindle.

To prepare new sheets on a computer, run from this repository with Python 3.12.

```sh
python -m pip install -r requirements.txt
python scripts/import_spritesheet.py my-sheet.png my-set --columns 5 --rows 2
python scripts/package.py
```

Use a transparent or uniform background and gutters. The importer looks near
grid seams for straight dividers, removes connected matte and tiny components,
and fits each piece to a transparent 256 px square. Inspect previews/my-set.png.
Red borders stop export. Fix the sheet or explicitly pass --accept-edges after
review. A clipped source cannot be restored by the importer. Enclosed matte,
pale edges and disconnected details need visual review. Reimporting overwrites
matching names and leaves unrelated files intact. Back up before importing.

## Update, disable and roll back

Exit KOReader and move the old plugin folder to your computer. Install the
new folder, then copy back personal collection folders. To undo an update,
exit and swap the saved folder back. To remove, back up custom art and remove
only customkocharms.koplugin while KOReader is stopped. If startup ever fails,
remove that folder over USB. Preferences under customkocharms_v1 in KOReader
settings are harmless when absent from the plugin list. Restore defaults before
removal to clear selections. No Bookshelf data migration is needed.

## Integration and limits

Bookshelf calls these pieces ornaments. Book Nook Charms handles reader bookmarks
and is unrelated. Bookshelf reads PNG/SVG files in settings/bookshelf/ornaments
and legacy icons/bookshelf.ornaments, loose or in pack folders. Its per-shelf
deck selects pieces for shelf ends, breaks, slack and bare planks. The native
layout budgets about 80% of standing height before scale and width limits.
CustomKoCharms wraps widget methods in memory, fits replacement art inside
those rectangles and uses Bookshelf's cached RenderImage path. It leaves
the deck, original files, organization, reading progress and core files alone.
Native taps, pins and long presses still refer to the underlying ornament.
Use the plugin menu to manage custom artwork. While active, speculative page
building and rendered page snapshots are suppressed to avoid stale choices.
Page turns may be slower. The plugin requests a repaint only on control changes.
Other patches wrapping the same methods and future Bookshelf versions need testing.

Run `BOOKSHELF=/path/to/bookshelf.koplugin python tests/test_all.py -v`
after packaging. Tests use upstream ornament code with simulated LuaJIT host,
filesystem bindings and drawing. On hardware verify menu location, previews,
night mode, Colorsoft color and alpha, page turns, wake and resume, restart
persistence, interactions with other modifications and performance. Compare
book positions and progress before enabling and after removal.

## Credits and rights

Plugin and tooling are licensed under GNU AGPL v3 (LICENSE). AndyHazz and
Bookshelf contributors maintain the original AGPL v3 plugin, distributed
separately. Keep copyright and license notices, identify changes and provide
corresponding source when distributing covered software. See section 13 for
modified software offered over a network. KOReader is a separate AGPL project.
The software license grants no rights to the artwork or underlying characters.
Dragon Ball, Naruto and Sonic characters and marks belong to their respective
rights holders. No affiliation or ownership is claimed. Keep the artwork for
personal use unless you hold the rights to redistribute it.
