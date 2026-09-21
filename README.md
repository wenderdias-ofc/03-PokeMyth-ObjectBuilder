What is Object Builder?
----

Object Builder is the PokeMyth asset editor for DAT/SPR/OTB (things and sprites). Windows only. The only authoring product is **PokeMyth 3.33**.

### IDs

* **ServerID** — id in OTB / `items.lua` / map. Does not change when a sprite is moved to another DAT subcategory.
* **ClientID** — id local to one DAT section (`ThingType.id`). Changes when the sprite changes section.
* **datCategory** — lua/OTB key (`item`, `corpseBase`, …) and wire id 0–67. Canonical lookup is the pair `(datCategory, clientId)`.

Lua keys are always camelCase. C++ enums (`LOOK_CATEGORY_CORPSE_BASE`, `ThingCategoryCorpseBase`) keep the protocol names.

### Official profile — Version 3.33 (333)

Native wire format. **68 DAT sections** (ids 0–67, order = UI tree leaves). Section 0 (Uncategorized / former Item) remains the map/shop default. A leaf is a DAT/SPR section with its own clientId space. Intermediate nodes (Pokémon under Items, World, Evo. Items, Held Items, Corpses, Icons, Nature, Architecture, Outfits, Sprites, Addons, Actions, Movement, …) are UI/`CategoryNode` groups only — not DAT sections.

Sidebar roots: Items, Outfits, Pokémon, Effects, Missiles. Selecting a root shows its `CategoryNode` subtree in the Spark subcategory DropDownList (disabled group headers + short leaf labels + object counts).

**Locked wire table** (ids, keys, signature, old→new migrate map): see [`docs/DAT_WIRE.md`](docs/DAT_WIRE.md).

Pokémon **UI tree** (sidebar): Sprites (Base…Original) · Addons (same eight) · Actions (Movement: Fly / Surf / Ride · Combat).

Pokémon Icons **UI tree**: Alive / Fainted each have the same eight variant leaves. Server-item defaults stay **Alive/Base = 41679** and **Fainted/Base = 41680**.

Corpses **UI order**: Base, Shiny, Original, Alolan, Galarian, Hisuian, Paldean.

Evo. Items: Evo. Stones, Shiny Stones, Mega Stones.

Signatures:

* DAT `0x504D4433` — native write/open, **68 sections** (`"PM"` + `0x44` = 68 + `0x33`). Written by New / Compile. Files with this signature that do not contain 68 section counts are **rejected** with a clear error.
* DAT `0x504D4133` — previous **65-section** native. Converted **once** on open (explicit key map; missiles Legacy+Move merge into General). After convert, only `0x504D4433` is written.
* Other PokeMyth signatures are **rejected**. Classic Tibia DATs stay import-only.
* SPR `0x504D5350` (PMSP).

Protocol revision **5** is Server / OTClient. Object Builder documents and writes **4433**.

OTB minor 59. OTB attribute `0x2E` stores `datCategory`. `items.lua` always writes `datCategory` (camelCase).

**Follow-up (not in this editor):** shop / use / equip still send only `spriteId`. The server resolves with `getItemIdByClientId(spriteId)` → Item section. When a shop item leaves Item, those packets need a category byte.

Categories are **data-driven** via `CategoryNode` / `CategoryDefinition` / `CategoryRegistry` (`otlib/things/`).  
Hierarchy is first-class (`parentKey` / `isGroup`). Adding a future DAT section means registering one leaf, not rewriting switches across the app.

### Workflow

* **New / Compile / Compile As** — always write PokeMyth 3.33 (68 sections, `0x504D4433`)  
* **Open** — open a native 68-section `0x504D4433` catalog, convert a previous 65-section `0x504D4133` catalog once, or import a classic Tibia DAT (promoted to 3.33 in memory; ITEM ids stay put)  
* **Open Dual** — open a second client as reference and copy items, outfits, effects, missiles (and PokeMyth categories) into the destination  
* **Move to subcategory** — move objects within the current sidebar root’s CategoryNode tree without changing ServerID; ClientID + `datCategory` update; loaded Server Items (items.xml / otb / lua) sync and Item Editor refreshes  
* **Item Editor** — OTB flags + `items.lua` attributes, including `datCategory`  
* **Object Viewer, Slicer, Sprites Optimizer**  
* Import/export **OBD** and sprite sheets (PNG/BMP/JPG)  
* Film Roll + pixel shift, Find (objects / unused sprites), Bulk Edit  

### Import-only classic clients

**Required keep.** Classic Tibia import and Open Dual (classic source → PokeMyth dest) stay. Do not remove `CLASSIC_4`, `LegacyVersionMigration`, `MetadataReader1–5`, Dual migrate, or legacy `versions.xml` rows.

Classic Tibia 7.10–13.10 (four-section DAT) can be **opened as a source**. Destination catalogs are always PokeMyth 3.33. Use Open Dual to copy assets into 3.33. New and Compile no longer target classic layouts.

Classic READ is quarantined (`MetadataReader1–5`, `DatProfile.CLASSIC_4`, `ThingSerializer.readProperties1–5`). There is no classic WRITE / compile path.

Some features:

* Frame groups, extended sprites, transparency  
* Import/export sprite sheets / OBD  
* Dual-mode copy from another client  
* Server attributes (OTB / items.lua)  

### Supported client versions

* **3.33 (authoring)**
* 7.10 – 13.10 (import / Open Dual reference only)

### Compiling (Windows)

Requires Adobe AIR 51.2 and the Apache Flex SDK used by `rebuild.bat`. Run `rebuild.bat` to produce `bin\ObjectBuilder.exe`.
