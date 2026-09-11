What is Object Builder?
----

Object Builder is the PokeMyth / OTClient asset editor for DAT/SPR/OTB (things and sprites). Windows only.

### IDs

* **ServerID** — id in OTB / `items.lua` / map. Does not change when a sprite is moved to another DAT subcategory.
* **ClientID** — id local to one DAT section (`ThingType.id`). Changes when the sprite changes section.
* **datCategory** — lua/OTB key (`item`, `corpseBase`, …) and wire byte 0–16. Canonical lookup is the pair `(datCategory, clientId)`.

Lua keys are always camelCase. C++ enums (`LOOK_CATEGORY_CORPSE_BASE`, `ThingCategoryCorpseBase`) keep the protocol names.

### Official profile — Version 3.33 (333)

Primary wire format for PokeMyth. **17 DAT sections** (order fixed). Section 0 (Item) remains the map/shop default.

0. Item (`item`) — maps, shop/use/equip until those packets grow a category byte  
1. Outfit (`outfit`)  
2. NPC (`npc`)  
3. Pokemon (`pokemon`)  
4. PokemonAddon (`pokemonAddon`)  
5. PokemonAbility (`pokemonAbility`)  
6. VisualEffect (`visualEffect`)  
7. Missile (`missile`)  
8. corpseBase  
9. corpseShiny  
10. corpseRegional  
11. corpsePokeMyth  
12. pokeball  
13. pokemonIconAlive  
14. pokemonIconFainted  
15. evolveStone  
16. megaStone  

Signatures: DAT `0x504D1333` (current, 17 sections), SPR `0x504D5350` (PMSP). Legacy DAT `0x504D0333` (8 sections) is still readable. OTB minor 59. OTB attribute `0x2E` stores `datCategory`.

**Follow-up (not in this editor):** shop / use / equip still send only `spriteId`. The server resolves with `getItemIdByClientId(spriteId)` → Item section. When a shop item leaves Item, those packets need a category byte.

Categories are **data-driven** via `CategoryDefinition` / `CategoryRegistry` (`otlib/things/`).  
Adding a future DAT section means registering one definition per profile, not rewriting switches across the app.

### Workflow

* **Open / New / Compile / Compile As** — edit PokeMyth 3.33 or classic Tibia 7.10–13.10 clients  
* **Open Dual** — open a second client as reference and copy items, outfits, effects, missiles (and PokeMyth categories) into the destination  
* **Item Editor** — OTB flags + `items.lua` attributes  
* **Object Viewer, Slicer, Sprites Optimizer**  
* Import/export **OBD** and sprite sheets (PNG/BMP/JPG)  
* Film Roll + pixel shift, Find (objects / unused sprites), Bulk Edit  

### Legacy clients

Classic 7.10–13.10 (four-section DAT) can be opened, edited, and compiled. Use Open Dual to copy assets into PokeMyth 3.33.

Some features:

* Frame groups, extended sprites, transparency  
* Import/export sprite sheets / OBD  
* Dual-mode copy from another client  
* Server attributes (OTB / items.lua)  

### Supported client versions

* **3.33 (primary)**
* 7.10 – 13.10 (classic DAT)

### Compiling (Windows)

Requires Adobe AIR 51.2 and the Apache Flex SDK used by `rebuild.bat`. Run `rebuild.bat` to produce `bin\ObjectBuilder.exe`.
