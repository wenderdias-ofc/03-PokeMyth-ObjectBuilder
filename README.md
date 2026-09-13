What is Object Builder?
----

Object Builder is the PokeMyth asset editor for DAT/SPR/OTB (things and sprites). Windows only. The only authoring product is **PokeMyth 3.33**.

### IDs

* **ServerID** — id in OTB / `items.lua` / map. Does not change when a sprite is moved to another DAT subcategory.
* **ClientID** — id local to one DAT section (`ThingType.id`). Changes when the sprite changes section.
* **datCategory** — lua/OTB key (`item`, `corpseBase`, …) and wire byte 0–36. Canonical lookup is the pair `(datCategory, clientId)`.

Lua keys are always camelCase. C++ enums (`LOOK_CATEGORY_CORPSE_BASE`, `ThingCategoryCorpseBase`) keep the protocol names.

### Official profile — Version 3.33 (333)

Native wire format. **37 DAT sections** (order fixed, append-only). Section 0 (Item) remains the map/shop default. A leaf is a DAT/SPR section with its own clientId space. Intermediate nodes (Corpses, Walls, Nature, Outfit group, …) are UI/`CategoryNode` groups only — not DAT sections.

Sidebar roots: Item, Outfit, Pokemon, Effect, Missile. Selecting a root shows its `CategoryNode` subtree in the Spark subcategory DropDownList (disabled group headers + short leaf labels).

**0–16 STABLE** (never reorder/renumber):

0. `item` — ITEM / Items (legacy)  
1. `outfit` — OUTFIT / Skins  
2. `npc` — OUTFIT / NPCs  
3. `pokemon` — POKEMON / Pokémon  
4. `pokemonAddon` — POKEMON / Movement  
5. `pokemonAbility` — POKEMON / Combat  
6. `visualEffect` — EFFECT / Move FX  
7. `missile` — MISSILE / Legacy  
8. `corpseBase` — Corpses / Base  
9. `corpseShiny` — Corpses / Shiny  
10. `corpseRegional` — Corpses / Regional  
11. `corpsePokeMyth` — Corpses / Original  
12. `pokeball` — Pokeballs  
13. `pokemonIconAlive` — Pokémon Icons / Alive  
14. `pokemonIconFainted` — Pokémon Icons / Fainted  
15. `evolveStone` — Evo. Stones / Base Stones  
16. `megaStone` — Evo. Stones / Mega Stones  

**17–36 append-only empty leaves** (no sprite migration; no mega corpses):

17. `corpseAlolan`  18. `corpseGalarian`  19. `corpseHisuian`  20. `corpsePaldean`  
21. `evolveStoneShiny`  
22. `natureVegetation`  23. `natureWater`  24. `natureTerrain`  
25. `floor`  26. `wall`  27. `door`  28. `window`  
29. `decoration`  30. `container`  31. `food`  32. `potion`  33. `held`  
34. `effectPokeball`  
35. `missileMove`  36. `missilePokeball`  

Signatures:

* DAT `0x504D2533` — current, **37 sections** (`"PM"` + `0x25` = 37 + `0x33`). Written by New / Compile. Files with this signature that do not contain 37 section counts are **rejected** with a clear error. Section ids are never remapped.
* DAT `0x504D1333` — previous 17-section catalog. **Migrate-read only**: load sections 0–16 in place, append empty leaves 17–36, mark dirty. Compile writes `0x504D2533`. Not a silent remap.
* DAT `0x504D0333` — original 8-section catalog. Same migrate-read policy (now promoted to 37).
* SPR `0x504D5350` (PMSP).

OTB minor 59. OTB attribute `0x2E` stores `datCategory`. `items.lua` always writes `datCategory` (camelCase).

**Follow-up (not in this editor):** shop / use / equip still send only `spriteId`. The server resolves with `getItemIdByClientId(spriteId)` → Item section. When a shop item leaves Item, those packets need a category byte.

Categories are **data-driven** via `CategoryNode` / `CategoryDefinition` / `CategoryRegistry` (`otlib/things/`).  
Hierarchy is first-class (`parentKey` / `isGroup`). Adding a future DAT section means registering one leaf, not rewriting switches across the app.

### Workflow

* **New / Compile / Compile As** — always write PokeMyth 3.33 (37 sections, `0x504D2533`)  
* **Open** — open a PokeMyth 3.33 catalog (37-section, or migrate-read 17/8-section), or import a classic Tibia DAT (promoted to 3.33 in memory; ITEM ids stay put)  
* **Open Dual** — open a second client as reference and copy items, outfits, effects, missiles (and PokeMyth categories) into the destination  
* **Move to subcategory** — move item-family objects between Item and the leaves without changing ServerID  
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
