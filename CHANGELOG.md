### 0.6.9

* CategoryNode: six new item leaves 68–73 (Pokemon Loots, Economy, Berries, Pokemon Items, Floor Borders, Structures). Native DAT `0x504D4A33` (**74** sections). One-shot convert from `0x504D4433` (68 sections) on open: ids 0–67 and OTB `datCategory` stay unchanged. Every other PokeMyth signature is rejected.
* Batch **Trocar com ID** and **Create N** for multiple selected objects. New objects never get an invented ServerID.
* Open Dual: hide reference objects already migrated to the destination (client-pair fingerprint).

### 0.6.8

* CategoryNode K-full: wire ids 0–67 follow the UI tree. Native DAT `0x504D4433` (**68** sections). One-shot convert from `0x504D4133` (65 sections) on open; compile writes only 4433. Classic 4-section DAT still import-only. `0x504D2433` is rejected.
* Locked wire table: `docs/DAT_WIRE.md`. Missiles Legacy+Move merge into General; Movement → Fly; `pokemonAbility` → `pokemonCombat`; Held → HeldX; HeldY/Z, Surf, Ride start empty. No empty OTB rows for unbound Things.
* OB extras: object counts on the subcategory tree, catalog search (name / ClientID / `#ServerID`), Trocar com ID previews + recent IDs, convert warning until Compile.

### 0.6.7

* CategoryNode: Pokémon outfits (Base/Shiny/Mega/Alolan/Galarian/Hisuian/Paldean/Original), Addons (same eight), Movement, Combat. Pokémon Icons Alive/Fainted each have the same eight leaves.
* Skins sidebar renamed **Trainers** (same `outfit` / `npc` ids and content).
* Native DAT signature `0x504D4133` (**65** sections). One-shot convert from `0x504D2433` (36 sections) on open; compile writes only 4133. Classic 4-section DAT still import-only.
* Locked wire table: `docs/DAT_WIRE.md`. Alive/Base and Fainted/Base keep server-item defaults 41679 / 41680. No empty OTB rows for unbound Things.

### 0.6.6

* Native catalog is `0x504D2433` only (36 DAT sections). Previous catalogs are rejected (no migrate-read).
* KEEP Classic Dual (not a native-only purge): `CLASSIC_4`, `LegacyVersionMigration`, MetadataReader 1–5, Dual migrate, and all `versions.xml` legacy rows (7.10–13.10, including 10.56).
* Client Versions / `versions.xml`: New Version is only `3.33` (`0x504D2433`). Previous catalogs are not loaded as selectable versions. All Classic/Legacy rows stay.
* DAT/lua/OTB key for Corpses / Original is `corpseOriginal` (wire id 10). No retired-key aliases.

### 0.6.5

* CategoryNode v1.1: native write `0x504D2433` (**36** DAT sections, ids 0–35).
* Previous catalogs rejected; compile writes 2433.
* Protocol revision **5** is Server/OTClient; Object Builder documents 2433.
* Corpses UI order: Base, Shiny, Alolan, Galarian, Hisuian, Paldean, Original. Evo stones: Base Stone, Shiny Stone, Mega Stone.
* Breadcrumb / title shows the real path (`Corpses / Alolan`, `Items / All`, `Skins`). Items Legacy → All. `effectPokeball` → Pokéball FX.
* Move to subcategory: CategoryNode tree for the current sidebar root (Items, Skins, Pokémon, Effect, Missile). Keeps ServerID; updates ClientID + `datCategory`; syncs loaded Server Items and refreshes Item Editor.
* Sprites Optimizer walks all CategoryNode DAT leaves and guards null/OOB sprite ids on native 3.33 / 2433.

### 0.6.4

* CategoryNode hierarchy v1: expanded DAT sections. Intermediate nodes (Corpses, Walls, Nature, Outfit/Pokemon/Effect/Missile groups) are UI/registry only.
* New / Compile write the then-current native catalog. Mismatched section count is rejected with a clear error (no remap).
* Previous catalogs were migrate-read only at the time (load existing sections, append empty new leaves).
* Sidebar roots: Item, Outfit, Pokemon, Effect, Missile. Spark DropDownList shows the CategoryNode subtree (disabled group headers + short leaf labels). Corpses: Base, Shiny, Original, Alolan, Galarian, Hisuian, Paldean. `evolveStone` is Base Stones.

### 0.6.3

* ITEMS subcategory DropDownList: grouped leaves use short names (`Base`, not `Corpses / Base`) under disabled group headers, with a light `- ` indent. Same Spark DropDownList and category keys; move-to-subcategory menus keep full names.

### 0.6.2

Phase 1 category-system audit (no dropdown redesign):

* Removed unused classic-write factory (`createLegacyWriter`, `MetadataControllerStorage` plugin registry).
* Compile always writes native 17-section DAT + U32 SPR; dropped leftover legacy-to-new compile confirm / reload.
* Classic 7.10–13.10 stays import-only and is quarantined on MetadataReader 1–5 / Flags 1–5 / `readProperties1–5`.
* Unknown / 0 version values resolve to the native 17-section profile, not CLASSIC_4.

### 0.6.1

Native PokeMyth 3.33 category model:

* New / Compile always write 17-section DAT + SPR `PMSP`.
* Item-family leaves stay registry-driven subcategories under Items (ITEM section ids unchanged).
* OTB attr `0x2E` and lua `datCategory` (camelCase) always round-trip.
* Removed unused `DatCategoryMigrator`, unused classic write APIs, and the unused `sharesEffectStorage` flag.
* Classic 7.10–13.10 remains import-only (Open / Open Dual). MetadataReader 1–5 kept to decode those catalogs.

### 0.6.0

Features:

* Compare Objects window - select two or more objects and open a side-by-side comparison window from the context menu.
* Copy/Paste Attributes for items - copy server item attributes from one object and paste them onto another, with a confirmation prompt before overwriting.
* "Wrap" pixel shift mode in the sprite editor - wrap edge pixels to the opposite side instead of blocking the shift at the sprite boundary.
* Size stepper in Grid view - adjust thumbnail size for the Objects and Sprites grids, with automatic cropping and bitmap smoothing.
* New "Duplicate copies server item attributes (items.xml + .otb)" preference - duplicating an object can also carry over its server item attributes.
* Wider Objects/Sprites panels with more grid columns.

Bug Fixes:

* Fixed copy/paste of objects not working consistently across List, Grid, and Found view modes.
* Fixed multi-select operations (delete, export, etc.) not respecting the active List/Grid/Found view.
* Fixed sprite grid not refreshing when jumping to a page; extracted a shared ListViewPager used by both lists.
* Fixed trailing underscore in exported thing filenames.
* Fixed a shallow-copy bug when pasting item attributes - nested (Canary-style) attribute dictionaries are now deep-copied, so source and target objects no longer share references.
* Trimmed whitespace in items.xml output and stopped writing name/description into item templates.
* Reduced film roll selection border from 2px to 1px.

### 0.5.9

Features:

* Edit Pixels - shift sprite pixels in any direction with boundary protection using arrow keys or on-screen buttons.
* Film Roll view for browsing animation frames in a filmstrip layout.
* Pixel grid overlay for precise sprite editing.
* Multi-frame selection in Film Roll via Ctrl+Click (toggle individual frames) and Ctrl+A (select all). Shift pixels on all selected frames at once with arrow keys. Selected frames highlighted with orange border.
* Bulk Editor expanded with missing properties (ground speed, light, minimap, offset, elevation, cloth, default action, lens help, market, writable) and version-dependent property visibility.

Bug Fixes:

* Fixed _changed flag not reset after save, causing false "Save changes?" dialog.
* Fixed pink fields when shifting pixels on non-transparent clients.

### 0.5.8

Features:

* Export All button for Objects and Sprites panels - exports all items at once without manual selection.
* Load SPR feature - allows loading a standalone SPR file directly.
* More grid view options for the sprite list.
* Enhanced preview zoom with deferred rendering.
* File -> New Window support for opening multiple instances.
* Quick Save shortcut.
* Bulk replace objects functionality.
* Export range selection for objects and sprites.
* PNG replace support - replace sprites directly from PNG files.
* 4K / high-DPI display support improvements.

Bug Fixes:

* Fixed keyboard shortcuts firing when typing in text fields.
* Fixed grid sprite renderer event handlers.
* Fixed bulk edit window serialization and improved its UI.

### 0.5.7

Features:

* Introduction of the Item Editor for modifying server attributes (OTB flags and XML attributes).
* Significant performance improvements in Sprite handling (SpriteData, SpriteHash), Bitmap utilities, and rendering (reusable render buffers).
* Improved progress bar for loading/saving.
* Split copy/paste functionality for Patterns and Properties.
* Added detailed logging for attribute changes.

Bug Fixes:

* Various fixes and refactoring.

### 0.5.6

Features:

* Added incomplete bones attribute
* Increased limits in some NumericStepper fields
* Objects bulk editor window
* New context menu options (copy/paste objects and attributes)

Bug Fixes:

* Fixed importing sprite sheets
* Fixed #12
* Various other fixes

### 0.5.5

Features:

* New versions 12.31+
* A window to change frame durations for all objects at once.
* Support for negative offsets.

Bug Fixes:

* Fixes related to duration settings and frame groups.
* Fixed sort order when adding, replacing, or drag-dropping sprites and objects.

### 0.5.4

Features:

* New option to load sprites larger than 32x32

Bug Fixes:

* Fixed replace sprites
* Fixes for frame groups in bindable thing type
* Attempt to fix loading sprite sheets via drag drop on thing, not working properly for outfits...

### 0.5.3

Features:

* Added better error info when using the fill option incorrectly

Bug Fixes:

* Fixed bugs with exporting outfits as image
* Fixed overlapped direction buttons

### 0.5.2

Features:

* New option in sprites contextmenu, fill current thing with selected sprites(open object thing, select sprites and click INSERT)
* Now slicer can save empty sprites

### 0.5.1

Features:

* Better extra name for exporting OBD

Bug Fixes:

* Client without frame groups will not be able to use new OBD v3

### 0.5.0

Features:

* Support for versions 10.57+
* Support frame groups for old versions, converting old outfits to frame groups
* OBD version 3.0
* Fixes

### 0.4.0

Features:

* Support for versions 10.50 - 10.56
* Finds an item by name or part of the name.
* New Versions window.
* Optimize Sprites tool.
* Rotate and flip image in the Slicer tool.
* Move the cells by using the arrows in the Slicer tool.
* OTFI files.
* Support for improved animations for old versions.
* OBD version 2.0
* Lots of UI tweaks.

### 0.3.4

Features:

* Added: New NumericStepper in the object list.

### 0.3.3

Bug Fixes:

* Fix flags swapped in the versions 7.55 - 7.72

### 0.3.2

Features:

* Animation controls. Allows navigate to the first, previous, next or last frames.
* Lens help property. Works like the old option 'Actioned' in other editors.
* Amount option. Allows to load 100-500 objects/sprites at a time.
* Find animated objects.
* Check for application updates.
* UI improvements.

Bug Fixes:

* Fix import/replace on Mac OS X.
* Fix rename file on Mac OS X.
* Fix showing compile question even if nothing has changed.

### 0.3.1

Features:

* Animation Editor

### 0.3

Features:

* Support for versions 7.10 - 7.92 & 10.38 - 10.41
* Find unused sprites.
* Object and sprite lists allows multiple selection for import/export.
* Replace multiple objects and sprites.
* New button for Object Viewer.
* New button for Slicer.
* UI improvements.

### 0.2.9

Features:

* Support for version 10.38
* Support for transparency.
* Compiles in temporary files first.
* Export multiple objects.
* UI fixes and improvements.

### 0.2.8

Features:

* Support for multi languages [English, Polish, Portuguese]
* Object list.
* Progress bar for import / export.
* Detect extended clients.
* Keyboard shortcuts.
* Support for all signatures 8.00 - 10.37
* Draw crop size.
* UI fixes and improvements.

### 0.2.7

Features:

* Support for version 10.37
* Support for extended clients.
* Find Objects
* Look Generator
* Allow maximize the application.
* Checks if is compiled at closing.

Bugfixes:

* Fixed the bug when texture values is modified.

### 0.2.6

Features:

* Support for version 10.36
* Drag and drop sprite sheet from file system.

Bugfixes:

* Fix log messages.

### 0.2.5

Features:

* Support for versions 8.00 - 8.54
* Support for version 10.35
* Create empty client files.
* Paste sprite from clipboard.
* Copy sprite to clipboard.
* Drag and drop sprites from files system.
* Drag and drop objects from files system.

### 0.2.4

Features:

* Direction buttons for outfits and missiles.
* Option auto save for objects.
* Compiling very faster if nothing was changed in the sprite list.
* New log window and messages for property changes.
* New slider.
* Buttons for tool bar.
* Less pop-up windows.

### 0.2.3

Features:

* Export objects as sprite sheet with PNG, BMP or JPG formats.
* Remove objects.
* Import multiple sprites.
* Export selected sprites to PNG, BMP or JPG formats.
* Create a new sprite.
* Remove selected sprites.
* New tool for crop images larger than 32x32 pixels.
* Context menu for sprite list.

Bugfixes:

* Fix don't load in Windows 7 SP1.

### 0.2.2

Features:

* Added support to versions 8.60 - 9.54

Bugfixes:

* Fix error handlers.

### 0.2.1

Features:

* Added export and import objects with obd file format.

Bugfixes:

* Fix sort list of versions.
* Fix crop size label.
* Fix animations maximum value.

### 0.2.0

Features:

* Added support to versions 9.60 - 10.21

Bugfixes:

* Fix import and export browse directory.
* Fix 'laying corpse' to 'lying object'
