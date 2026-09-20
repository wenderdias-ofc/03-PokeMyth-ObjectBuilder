# PokeMyth 3.33 DAT wire table (LOCKED)

Object Builder native catalog. **Server and OTClient must match this table.**

| Field | Value |
| --- | --- |
| Client version | 333 / `3.33` |
| Native DAT signature | `0x504D4133` (`"PM"` + `0x41` = **65** sections + `0x33`) |
| Previous DAT signature (one-shot convert) | `0x504D2433` (`"PM"` + `0x24` = 36 + `0x33`) |
| SPR signature | `0x504D5350` (`PMSP`) |
| Header | `uint32` signature + **65** × `uint16` section max ids (little-endian) |
| Header size | 134 bytes |
| OTB minor | 59 |
| `datCategory` | camelCase key below; OTB attr `0x2E` |

After convert, Object Builder **reads and writes only** `0x504D4133`. Classic Tibia 4-section DATs stay import-only and are unchanged.

## Convert from `0x504D2433` (36 sections)

Ids **0–35 keep the same keys**. Bodies are copied in place (zero-loss). New leaves (36–64) start empty except for the usual ID-1 DAT stub.

| Old 36-section role | New leaf |
| --- | --- |
| `pokemon` (id 3) | Pokémon / **Base** |
| `pokemonAddon` (id 4) | Addons / **Base** (was UI-labeled Movement) |
| `pokemonAbility` (id 5) | **Combat** (existing sprites stay; ClientIDs unchanged) |
| `pokemonIconAlive` (id 12) | Pokémon Icons / Alive / **Base** (server default **41679**) |
| `pokemonIconFainted` (id 13) | Pokémon Icons / Fainted / **Base** (server default **41680**) |
| `outfit` (id 1) | **Trainers** (rename only) |

New **Movement** (`pokemonMovement`, id 50) starts empty. Other variant leaves start empty. No new default ServerIDs. Unbound Things do not get empty OTB rows.

## Locked section index → key

UI groups (`pokemonFamily`, `pokemonOutfits`, `pokemonAddons`, `pokemonIcons`, `pokemonIconsAlive`, `pokemonIconsFainted`, `corpses`, `evoStones`, `nature`, `walls`) are **not** DAT sections.

| Id | Key | UI path | Notes |
| ---: | --- | --- | --- |
| 0 | `item` | Items / All | Map/shop default |
| 1 | `outfit` | Trainers | Was Skins |
| 2 | `npc` | Trainers / NPCs | |
| 3 | `pokemon` | Pokémon / Base | Former Pokémon root |
| 4 | `pokemonAddon` | Addons / Base | Former Movement label |
| 5 | `pokemonAbility` | Combat | |
| 6 | `visualEffect` | Move FX | |
| 7 | `missile` | Missile / Legacy | |
| 8 | `corpseBase` | Corpses / Base | |
| 9 | `corpseShiny` | Corpses / Shiny | |
| 10 | `corpseOriginal` | Corpses / Original | |
| 11 | `pokeball` | Pokeballs | |
| 12 | `pokemonIconAlive` | Pokémon Icons / Alive / Base | Default server id 41679 |
| 13 | `pokemonIconFainted` | Pokémon Icons / Fainted / Base | Default server id 41680 |
| 14 | `evolveStone` | Evo. Stones / Base Stone | |
| 15 | `megaStone` | Evo. Stones / Mega Stone | |
| 16 | `corpseAlolan` | Corpses / Alolan | |
| 17 | `corpseGalarian` | Corpses / Galarian | |
| 18 | `corpseHisuian` | Corpses / Hisuian | |
| 19 | `corpsePaldean` | Corpses / Paldean | |
| 20 | `evolveStoneShiny` | Evo. Stones / Shiny Stone | |
| 21 | `natureVegetation` | Nature / Vegetation | |
| 22 | `natureWater` | Nature / Water | |
| 23 | `natureTerrain` | Nature / Terrain | |
| 24 | `floor` | Walls / Floor | |
| 25 | `wall` | Walls / Wall | |
| 26 | `door` | Walls / Door | |
| 27 | `window` | Walls / Window | |
| 28 | `decoration` | Decoration | |
| 29 | `container` | Container | |
| 30 | `food` | Food | |
| 31 | `potion` | Potion | |
| 32 | `held` | Held | |
| 33 | `effectPokeball` | Pokéball FX | |
| 34 | `missileMove` | Missile / Move | |
| 35 | `missilePokeball` | Missile / Pokeball | |
| 36 | `pokemonShiny` | Pokémon / Shiny | New, empty on convert |
| 37 | `pokemonMega` | Pokémon / Mega | New, empty on convert |
| 38 | `pokemonAlolan` | Pokémon / Alolan | New, empty on convert |
| 39 | `pokemonGalarian` | Pokémon / Galarian | New, empty on convert |
| 40 | `pokemonHisuian` | Pokémon / Hisuian | New, empty on convert |
| 41 | `pokemonPaldean` | Pokémon / Paldean | New, empty on convert |
| 42 | `pokemonOriginal` | Pokémon / Original | New, empty on convert |
| 43 | `pokemonAddonShiny` | Addons / Shiny | New, empty on convert |
| 44 | `pokemonAddonMega` | Addons / Mega | New, empty on convert |
| 45 | `pokemonAddonAlolan` | Addons / Alolan | New, empty on convert |
| 46 | `pokemonAddonGalarian` | Addons / Galarian | New, empty on convert |
| 47 | `pokemonAddonHisuian` | Addons / Hisuian | New, empty on convert |
| 48 | `pokemonAddonPaldean` | Addons / Paldean | New, empty on convert |
| 49 | `pokemonAddonOriginal` | Addons / Original | New, empty on convert |
| 50 | `pokemonMovement` | Movement | New, empty on convert |
| 51 | `pokemonIconAliveShiny` | Pokémon Icons / Alive / Shiny | New, empty on convert |
| 52 | `pokemonIconAliveMega` | Pokémon Icons / Alive / Mega | New, empty on convert |
| 53 | `pokemonIconAliveAlolan` | Pokémon Icons / Alive / Alolan | New, empty on convert |
| 54 | `pokemonIconAliveGalarian` | Pokémon Icons / Alive / Galarian | New, empty on convert |
| 55 | `pokemonIconAliveHisuian` | Pokémon Icons / Alive / Hisuian | New, empty on convert |
| 56 | `pokemonIconAlivePaldean` | Pokémon Icons / Alive / Paldean | New, empty on convert |
| 57 | `pokemonIconAliveOriginal` | Pokémon Icons / Alive / Original | New, empty on convert |
| 58 | `pokemonIconFaintedShiny` | Pokémon Icons / Fainted / Shiny | New, empty on convert |
| 59 | `pokemonIconFaintedMega` | Pokémon Icons / Fainted / Mega | New, empty on convert |
| 60 | `pokemonIconFaintedAlolan` | Pokémon Icons / Fainted / Alolan | New, empty on convert |
| 61 | `pokemonIconFaintedGalarian` | Pokémon Icons / Fainted / Galarian | New, empty on convert |
| 62 | `pokemonIconFaintedHisuian` | Pokémon Icons / Fainted / Hisuian | New, empty on convert |
| 63 | `pokemonIconFaintedPaldean` | Pokémon Icons / Fainted / Paldean | New, empty on convert |
| 64 | `pokemonIconFaintedOriginal` | Pokémon Icons / Fainted / Original | New, empty on convert |

Do **not** reorder or renumber these ids.

## Test checklist

1. Open a current native `0x504D2433` DAT → log says convert to `0x504D4133`; catalog is dirty.
2. Pokémon subcategory tree shows Base…Original, Addons Base…Original, Movement, Combat.
3. Pokémon / Base still has the old Pokémon sprites; Addons / Base has old addon sprites; other variants empty (ID-1 stub only).
4. Sidebar **Trainers** (was Skins); NPCs still under Trainers; outfit ids unchanged.
5. Pokémon Icons: Alive/Fainted each have eight leaves; Alive/Base and Fainted/Base keep prior icon content (and server ids 41679 / 41680 if those OTB rows existed).
6. Compile writes `0x504D4133` with 65 counts; re-open does not convert again.
7. Open a classic 4-section Tibia DAT → still import-only; not rewritten as 36-section 2433.
8. New / Compile As of a blank catalog writes 65-section 4133.
