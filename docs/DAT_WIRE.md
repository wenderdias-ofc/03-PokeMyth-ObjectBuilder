# PokeMyth 3.33 DAT wire table (LOCKED)

Object Builder native catalog. **Server, OTClient, and RME must match this table.**

| Field | Value |
| --- | --- |
| Client version | 333 / `3.33` |
| Native DAT signature | `0x504D4A33` (`"PM"` + `0x4A` = **74** sections + `0x33`) |
| Previous DAT signature (one-shot convert) | `0x504D4433` (`"PM"` + `0x44` = 68 + `0x33`) |
| SPR signature | `0x504D5350` (`PMSP`) |
| Header | `uint32` signature + **74** × `uint16` section max ids (little-endian) |
| Header size | 152 bytes |
| OTB minor | 59 |
| `datCategory` | camelCase key below; OTB attr `0x2E` |

After convert, Object Builder **reads and writes only** `0x504D4A33`. Classic Tibia 4-section DATs stay import-only and are unchanged. Every other PokeMyth signature (including `0x504D4133` and `0x504D2433`) is **rejected**.

Wire ids **0–73 follow the UI tree (leaves only)**. Groups are not DAT sections.

## Convert from `0x504D4433` (68 sections)

One-shot on open. Ids 0–67 are unchanged (append-only), so Thing bodies, ClientIDs and OTB/lua `datCategory` rows are kept as they are. Leaves 68–73 are added empty. Compile writes `0x504D4A33`. Unbound Things do **not** get empty ServerID rows.

## Locked section index → key

UI groups (`itemsPokemon`, `evoItems`, `heldItems`, `corpses`, `pokemonIcons`, `pokemonIconsAlive`, `pokemonIconsFainted`, `world`, `nature`, `architecture`, `outfits`, `pokemonFamily`, `pokemonSprites`, `pokemonAddons`, `pokemonActions`, `movement`, `effects`, `missiles`) are **not** DAT sections.

| Id | Key | UI path | Notes |
| ---: | --- | --- | --- |
| 0 | `item` | Items / Uncategorized | Map/shop default (B1 rename from All) |
| 1 | `pokeball` | Items / Pokémon / Poké Balls | |
| 2 | `evolveStone` | Items / Pokémon / Evo. Items / Evo. Stones | G1 label |
| 3 | `evolveStoneShiny` | Items / Pokémon / Evo. Items / Shiny Stones | G1 label |
| 4 | `megaStone` | Items / Pokémon / Evo. Items / Mega Stones | G1 label |
| 5 | `potion` | Items / Pokémon / Potions | |
| 6 | `heldX` | Items / Pokémon / Held Items / HeldX | C1; receives former `held` |
| 7 | `heldY` | Items / Pokémon / Held Items / HeldY | C1 new/empty |
| 8 | `heldZ` | Items / Pokémon / Held Items / HeldZ | C1 new/empty |
| 9 | `container` | Items / Pokémon / Containers | |
| 10 | `corpseBase` | Items / Pokémon / Pokémon Corpses / Base | |
| 11 | `corpseShiny` | Items / Pokémon / Pokémon Corpses / Shiny | |
| 12 | `corpseOriginal` | Items / Pokémon / Pokémon Corpses / Original | |
| 13 | `corpseAlolan` | Items / Pokémon / Pokémon Corpses / Alolan | |
| 14 | `corpseGalarian` | Items / Pokémon / Pokémon Corpses / Galarian | |
| 15 | `corpseHisuian` | Items / Pokémon / Pokémon Corpses / Hisuian | |
| 16 | `corpsePaldean` | Items / Pokémon / Pokémon Corpses / Paldean | |
| 17 | `pokemonIconAlive` | Items / Pokémon / Pokémon Icons / Alive / Base | Default server id 41679 |
| 18 | `pokemonIconAliveShiny` | … / Alive / Shiny | |
| 19 | `pokemonIconAliveMega` | … / Alive / Mega | |
| 20 | `pokemonIconAliveAlolan` | … / Alive / Alolan | |
| 21 | `pokemonIconAliveGalarian` | … / Alive / Galarian | |
| 22 | `pokemonIconAliveHisuian` | … / Alive / Hisuian | |
| 23 | `pokemonIconAlivePaldean` | … / Alive / Paldean | |
| 24 | `pokemonIconAliveOriginal` | … / Alive / Original | |
| 25 | `pokemonIconFainted` | Items / Pokémon / Pokémon Icons / Fainted / Base | Default server id 41680 |
| 26 | `pokemonIconFaintedShiny` | … / Fainted / Shiny | |
| 27 | `pokemonIconFaintedMega` | … / Fainted / Mega | |
| 28 | `pokemonIconFaintedAlolan` | … / Fainted / Alolan | |
| 29 | `pokemonIconFaintedGalarian` | … / Fainted / Galarian | |
| 30 | `pokemonIconFaintedHisuian` | … / Fainted / Hisuian | |
| 31 | `pokemonIconFaintedPaldean` | … / Fainted / Paldean | |
| 32 | `pokemonIconFaintedOriginal` | … / Fainted / Original | |
| 33 | `natureVegetation` | Items / World / Nature / Vegetation | |
| 34 | `natureWater` | Items / World / Nature / Water | |
| 35 | `natureTerrain` | Items / World / Nature / Terrain | |
| 36 | `floor` | Items / World / Architecture / Floors | |
| 37 | `wall` | Items / World / Architecture / Walls | |
| 38 | `door` | Items / World / Architecture / Doors | |
| 39 | `window` | Items / World / Architecture / Windows | |
| 40 | `decoration` | Items / World / Decorations | |
| 41 | `food` | Items / World / Food | P1 |
| 42 | `outfit` | Outfits / Trainers | F1 |
| 43 | `npc` | Outfits / NPCs | F1 |
| 44 | `pokemon` | Pokémon / Sprites / Base | |
| 45 | `pokemonShiny` | Pokémon / Sprites / Shiny | |
| 46 | `pokemonMega` | Pokémon / Sprites / Mega | |
| 47 | `pokemonAlolan` | Pokémon / Sprites / Alolan | |
| 48 | `pokemonGalarian` | Pokémon / Sprites / Galarian | |
| 49 | `pokemonHisuian` | Pokémon / Sprites / Hisuian | |
| 50 | `pokemonPaldean` | Pokémon / Sprites / Paldean | |
| 51 | `pokemonOriginal` | Pokémon / Sprites / Original | |
| 52 | `pokemonAddon` | Pokémon / Addons / Base | |
| 53 | `pokemonAddonShiny` | Pokémon / Addons / Shiny | |
| 54 | `pokemonAddonMega` | Pokémon / Addons / Mega | |
| 55 | `pokemonAddonAlolan` | Pokémon / Addons / Alolan | |
| 56 | `pokemonAddonGalarian` | Pokémon / Addons / Galarian | |
| 57 | `pokemonAddonHisuian` | Pokémon / Addons / Hisuian | |
| 58 | `pokemonAddonPaldean` | Pokémon / Addons / Paldean | |
| 59 | `pokemonAddonOriginal` | Pokémon / Addons / Original | |
| 60 | `pokemonFly` | Pokémon / Actions / Movement / Fly | from `pokemonMovement` |
| 61 | `pokemonSurf` | Pokémon / Actions / Movement / Surf | new/empty |
| 62 | `pokemonRide` | Pokémon / Actions / Movement / Ride | new/empty |
| 63 | `pokemonCombat` | Pokémon / Actions / Combat | from `pokemonAbility` (E2b) |
| 64 | `visualEffect` | Effects / Move Effects | |
| 65 | `effectPokeball` | Effects / Poké Ball Effects | |
| 66 | `missile` | Missiles / General | |
| 67 | `missilePokeball` | Missiles / Poké Balls | |
| 68 | `pokemonLoots` | Items / Pokémon / Pokemon Loots | new/empty |
| 69 | `economy` | Items / Pokémon / Economy | new/empty |
| 70 | `berries` | Items / Pokémon / Berries | new/empty |
| 71 | `pokemonItems` | Items / Pokémon / Pokemon Items | new/empty |
| 72 | `floorBorders` | Items / World / Floor Borders | new/empty |
| 73 | `structures` | Items / World / Structures | new/empty |

Do **not** reorder or renumber these ids.

Dedicated ThingTypeStorage maps (not extra-section dict): `item`, `outfit`, `npc`, `pokemon`, `pokemonAddon`, `pokemonCombat`, `visualEffect`, `missile`.

## Test checklist

1. Open a previous 68-section `0x504D4433` DAT → log says convert to native `0x504D4A33`; catalog is dirty; info panel shows the convert warning until Compile.
2. Sidebar: Items, Outfits, Pokémon, Effects, Missiles. Items tree: Uncategorized, Pokémon (Poké Balls, Evo. Items, Potions, HeldX/Y/Z, Containers, Corpses, Icons, Pokemon Loots, Economy, Berries, Pokemon Items), World (Nature, Architecture, Decorations, Food, Floor Borders, Structures).
3. Ids 0–67 keep their Things and ClientIDs; leaves 68–73 are empty. No new empty OTB rows; OTB `datCategory` values are unchanged.
4. Compile writes `0x504D4A33` with 74 counts; re-open does not convert again.
5. Open a `0x504D4133` or `0x504D2433` DAT → rejected with a clear error.
6. Open a classic 4-section Tibia DAT → still import-only.
7. New / Compile As of a blank catalog writes 74-section `0x504D4A33`.
8. Subcategory tree shows object counts; search box filters the tree and jumps ClientID (Enter) or ServerID (`#id`).
9. Trocar com ID… shows source/target previews and recent IDs. AIR: NativeMenuItem is add/remove, not `.visible`.
