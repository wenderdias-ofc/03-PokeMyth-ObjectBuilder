What is Object Builder?
----

Object Builder is the PokeMyth asset editor for DAT/SPR/OTB (things and sprites). Windows only. The only authoring product is **PokeMyth 3.33**.

### IDs

* **ServerID** — id in OTB / `items.lua` / map. Does not change when a sprite is moved to another DAT subcategory.
* **ClientID** — id local to one DAT section (`ThingType.id`). Changes when the sprite changes section.
* **datCategory** — lua/OTB key (`item`, `corpseBase`, …) and wire byte 0–35. Canonical lookup is the pair `(datCategory, clientId)`.

Lua keys are always camelCase. C++ enums (`LOOK_CATEGORY_CORPSE_BASE`, `ThingCategoryCorpseBase`) keep the protocol names.

### Official profile — Version 3.33 (333)

Native wire format. **36 DAT sections** (ids 0–35, order fixed). Section 0 (Item) remains the map/shop default. A leaf is a DAT/SPR section with its own clientId space. Intermediate nodes (Corpses, Walls, Nature, Outfit group, …) are UI/`CategoryNode` groups only — not DAT sections.

Sidebar roots: Items, Skins, Pokémon, Effect, Missile. Selecting a root shows its `CategoryNode` subtree in the Spark subcategory DropDownList (disabled group headers + short leaf labels).

**Wire id → key (MUST MATCH):**

0. `item` — Items / All  
1. `outfit` — Skins  
2. `npc` — Skins / NPCs  
3. `pokemon` — Pokémon  
4. `pokemonAddon` — Pokémon / Movement  
5. `pokemonAbility` — Pokémon / Combat  
6. `visualEffect` — Move FX  
7. `missile` — Missile / Legacy  
8. `corpseBase` — Corpses / Base  
9. `corpseShiny` — Corpses / Shiny  
10. `corpsePokeMyth` — Corpses / Original  
11. `pokeball` — Pokeballs  
12. `pokemonIconAlive` — Pokémon Icons / Alive  
13. `pokemonIconFainted` — Pokémon Icons / Fainted  
14. `evolveStone` — Evo. Stones / Base Stone  
15. `megaStone` — Evo. Stones / Mega Stone  
16. `corpseAlolan` — Corpses / Alolan  
17. `corpseGalarian` — Corpses / Galarian  
18. `corpseHisuian` — Corpses / Hisuian  
19. `corpsePaldean` — Corpses / Paldean  
20. `evolveStoneShiny` — Evo. Stones / Shiny Stone  
21. `natureVegetation` — Nature / Vegetation  
22. `natureWater` — Nature / Water  
23. `natureTerrain` — Nature / Terrain  
24. `floor` — Walls / Floor  
25. `wall` — Walls / Wall  
26. `door` — Walls / Door  
27. `window` — Walls / Window  
28. `decoration` — Decoration  
29. `container` — Container  
30. `food` — Food  
31. `potion` — Potion  
32. `held` — Held  
33. `effectPokeball` — Pokéball FX  
34. `missileMove` — Missile / Move  
35. `missilePokeball` — Missile / Pokeball  

No `corpseRegional`. No `corpseMega`.

Corpses **UI order** (tree only; ids stay as above): Base, Shiny, Alolan, Galarian, Hisuian, Paldean, Original.

Evo Stones **UI order** + labels: Base Stone, Shiny Stone, Mega Stone.

Signatures:

* DAT `0x504D2433` — native write, **36 sections** (`"PM"` + `0x24` = 36 + `0x33`). Written by New / Compile. Files with this signature that do not contain 36 section counts are **rejected** with a clear error.
* DAT `0x504D2533` — previous 37-section catalog. **Migrate-read only**: drop empty `corpseRegional` (old id 10), remap former ids 11–36 → 10–35, mark dirty. Compile writes `0x504D2433`.
* DAT `0x504D1333` / `0x504D0333` — **rejected**. Classic/old 3.33 migrate paths are removed.
* SPR `0x504D5350` (PMSP).

Protocol revision **5** is Server / OTClient. Object Builder documents and writes **2433**.

OTB minor 59. OTB attribute `0x2E` stores `datCategory`. `items.lua` always writes `datCategory` (camelCase). A 2533-era OTB wire byte is remapped with the DAT migrate.

**Follow-up (not in this editor):** shop / use / equip still send only `spriteId`. The server resolves with `getItemIdByClientId(spriteId)` → Item section. When a shop item leaves Item, those packets need a category byte.

Categories are **data-driven** via `CategoryNode` / `CategoryDefinition` / `CategoryRegistry` (`otlib/things/`).  
Hierarchy is first-class (`parentKey` / `isGroup`). Adding a future DAT section means registering one leaf, not rewriting switches across the app.

### Workflow

* **New / Compile / Compile As** — always write PokeMyth 3.33 (36 sections, `0x504D2433`)  
* **Open** — open a native 36-section catalog, migrate-read a 37-section `0x504D2533` file, or import a classic Tibia DAT (promoted to 3.33 in memory; ITEM ids stay put)  
* **Open Dual** — open a second client as reference and copy items, outfits, effects, missiles (and PokeMyth categories) into the destination  
* **Move to subcategory** — move objects within the current sidebar root’s CategoryNode tree without changing ServerID; ClientID + `datCategory` update; loaded Server Items (items.xml / otb / lua) sync and Item Editor refreshes  
* **Item Editor** — OTB flags + `items.lua` attributes, including `datCategory`  
* **Object Viewer, Slicer, Sprites Optimizer**  
* Import/export **OBD** and sprite sheets (PNG/BMP/JPG)  
* Film Roll + pixel shift, Find (objects / unused sprites), Bulk Edit  

### Import-only classic clients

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
