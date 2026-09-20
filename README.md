What is Object Builder?
----

Object Builder is the PokeMyth asset editor for DAT/SPR/OTB (things and sprites). Windows only. The only authoring product is **PokeMyth 3.33**.

### IDs

* **ServerID** — id in OTB / `items.lua` / map. Does not change when a sprite is moved to another DAT subcategory.
* **ClientID** — id local to one DAT section (`ThingType.id`). Changes when the sprite changes section.
* **datCategory** — lua/OTB key (`item`, `corpseBase`, …) and wire id 0–64. Canonical lookup is the pair `(datCategory, clientId)`.

Lua keys are always camelCase. C++ enums (`LOOK_CATEGORY_CORPSE_BASE`, `ThingCategoryCorpseBase`) keep the protocol names.

### Official profile — Version 3.33 (333)

Native wire format. **65 DAT sections** (ids 0–64, order fixed). Section 0 (Item) remains the map/shop default. A leaf is a DAT/SPR section with its own clientId space. Intermediate nodes (Corpses, Walls, Nature, Pokémon / Addons / Alive / Fainted groups, …) are UI/`CategoryNode` groups only — not DAT sections.

Sidebar roots: Items, Trainers, Pokémon, Effect, Missile. Selecting a root shows its `CategoryNode` subtree in the Spark subcategory DropDownList (disabled group headers + short leaf labels).

**Locked wire table** (ids, keys, signature): see [`docs/DAT_WIRE.md`](docs/DAT_WIRE.md). Ids 0–35 keep the previous 36-section keys. Ids 36–64 are new Pokémon outfit / addon / movement / icon variant leaves.

Pokémon **UI tree** (sidebar): Pokémon (Base, Shiny, Mega, Alolan, Galarian, Hisuian, Paldean, Original) · Addons (same eight) · Movement · Combat.

Pokémon Icons **UI tree**: Alive / Fainted each have the same eight variant leaves. Server-item defaults stay **Alive/Base = 41679** and **Fainted/Base = 41680**.

Corpses **UI order** (tree only; ids stay as in the wire table): Base, Shiny, Alolan, Galarian, Hisuian, Paldean, Original.

Evo Stones **UI order** + labels: Base Stone, Shiny Stone, Mega Stone.

Signatures:

* DAT `0x504D4133` — native write/open, **65 sections** (`"PM"` + `0x41` = 65 + `0x33`). Written by New / Compile. Files with this signature that do not contain 65 section counts are **rejected** with a clear error.
* DAT `0x504D2433` — previous **36-section** native. Converted **once** on open (content stays on Base / Combat keys; new leaves empty). After convert, only `0x504D4133` is written.
* Other PokeMyth signatures are **rejected**. Classic Tibia DATs stay import-only.
* SPR `0x504D5350` (PMSP).

Protocol revision **5** is Server / OTClient. Object Builder documents and writes **4133**.

OTB minor 59. OTB attribute `0x2E` stores `datCategory`. `items.lua` always writes `datCategory` (camelCase).

**Follow-up (not in this editor):** shop / use / equip still send only `spriteId`. The server resolves with `getItemIdByClientId(spriteId)` → Item section. When a shop item leaves Item, those packets need a category byte.

Categories are **data-driven** via `CategoryNode` / `CategoryDefinition` / `CategoryRegistry` (`otlib/things/`).  
Hierarchy is first-class (`parentKey` / `isGroup`). Adding a future DAT section means registering one leaf, not rewriting switches across the app.

### Workflow

* **New / Compile / Compile As** — always write PokeMyth 3.33 (65 sections, `0x504D4133`)  
* **Open** — open a native 65-section `0x504D4133` catalog, convert a previous 36-section `0x504D2433` catalog once, or import a classic Tibia DAT (promoted to 3.33 in memory; ITEM ids stay put)  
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
