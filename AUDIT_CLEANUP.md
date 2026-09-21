# Cleanup audit — PokeMyth-ObjectBuilder

**Mode:** audit only. This document lists candidates. It does not delete production code.

| Field | Value |
| --- | --- |
| Repo | `wenderdias-ofc/PokeMyth-ObjectBuilder` |
| Base | `main` @ `91279b8` — *Restore accidentally dropped syncOtbOnAdd setting.* |
| Native DAT | **write/open `0x504D4433` only** (68 sections) |
| Convert-on-open | `0x504D4133` (65 sections) → native 68-section in memory; compile writes `0x504D4433` |
| Classic Tibia | 7.10–13.10 **import / Open Dual only** (`DatProfile.CLASSIC_4`) |
| Date | 2026-09-21 |

Policies applied: **F3** (P0/P1 dead systems), **C1** (comments / dead helpers / obsolete migrate), **G1** (docs), **J1–J5** (AS3/MXML), **I1** (live gambiarras, list only). Prefer **false-negative on P0**.

Verifier: `python3 tools/verify_dat_wire.py` → `OK: 68 sections, signature 0x504D4433, registry/docs/verify aligned`.

---

## How to read

| Severity | Meaning |
| --- | --- |
| **P0** | Whole system/feature with **zero** remaining callers; later cleanup PR could delete it. None claimed unless proven. |
| **P1** | Dead feature *path* (UI/string/helper) that is not a KEEP contract, still not a whole product surface. |
| **P2** | Hygiene: unused getters, duplicate locale keys, stale wording. Safe to ignore until a dedicated cleanup PR. |
| **KEEP** | Do not remove. Live, import-only, convert-on-open, or explicitly protected. |
| **Do not break** | Trocar com ID, OTB `syncOtbOnAdd`, K-full `0x504D4433` convert. |

Evidence is static (grep + call graph). AIR/Flex was not compiled in this environment.

---

## KEEP (do not recommend removal)

### Native / K-full

- `ClientVersion.DAT_SIGNATURE = 0x504D4433`, `DAT_SECTION_COUNT = 68`.
- Compile always `new MetadataWriter6()` + that signature (`ThingTypeStorage.compile`).
- `docs/DAT_WIRE.md`, `tools/verify_dat_wire.py`, `src/otlib/things/DatWireVerify.as` (source-parsed by the Python tool; no AS call sites required).
- One-shot convert `0x504D4133` → 68-section (`tryLoadPokeMythLegacy65Format` / `convertLegacy65CatalogToNative`, OTB `migrateLegacy65Looks`).
- Retired 65-section keys used **only** as convert sources: `pokemonAbility`, `pokemonMovement`, `missileMove`, `held` (`ThingCategory` + `CategoryRegistry` map + `ItemsLuaReader` `missileMove` alias).

### Classic 4-section import (required)

Do **not** remove. Still selected by `LegacyVersionMigration.createReader` and `ThingTypeStorage.tryLoadClassicFormat`:

- `DatProfile.CLASSIC_4`, `CategoryRegistry.classic4()`
- `MetadataReader1`–`5`, `MetadataFlags1`–`5`
- `ThingSerializer.readProperties1`–`5` (classic OBD)
- `MetadataReader6` (native 4433, convert-source 4133, and classic 10.10+)
- All `versions.xml` **legacy** rows (7.10–13.10)
- Dual-mode copy: `LoadDualFilesCommand`, `ThingMigrator`, `MigrateNewCommand` / `MigrateReplaceCommand` (user Dual migrate, **not** DAT convert)

There is **no** classic DAT write path (`MetadataWriter1`–`5` already gone).

### Protected product features

- **Trocar com ID** — `SwapWithIdWindow`, `SwapOrMoveThingCommand`, `ThingRendererBase.setSwapWithIdPresent` (AIR menu add/remove).
- **OTB sync-on-add** — `ObjectBuilderSettings.syncOtbOnAdd` (default true), `syncOrCreateItem` / duplicate bypass. Do not use that path on update/move/swap.
- **K-full convert** — 4133→4433 on open; dirty/`datNeedsConvert` until Compile.

### Other live surfaces (not dead)

- Slicer, Object Viewer, Sprites Optimizer, Find, Bulk Edit, Item Editor, Open Dual, New/Compile As.
- Sprite similarity (`Fourier2D` / `SpriteSimilarity`) — Find sprite candidates.
- OTFI round-trip including `metadata-controller` (Files Info; does not pick a writer).
- Attribute catalog `src/config/attributes/pms333.xml` (only shipped server XML).

---

## F3 — Dead systems / features (P0 / P1)

### P0

**None.** Prefer false-negative. Every major editor surface still has a menu, worker command, or MXML embed.

Already **absent** from the tree (not leftover code to delete):

- Classic DAT writers (`MetadataWriter1`–`5`)
- `DatCategoryMigrator`, `createLegacyWriter`, `MetadataControllerStorage`
- Convert-on-open from `0x504D2433` / `0x504D2533` / `0x504D1333` (rejected by `isRejectedPokeMythDatSignature`: PM prefix and not 4433/4133)
- Compare Objects window (CHANGELOG 0.6.0 only; no class/menu remains)

### P1

**None claimed.** Locale strings for old tools (Frame Durations Optimizer, Frame Groups Converter, LookType Generator, Merge Client Files) are **J4**, not a remaining system. `ThingUtils.convertFrameGroups` is still used on OBD import (`ObjectBuilderWorker.processThingDataConversion`).

---

## C1 — Comments, dead helpers, obsolete migrate

### Obsolete PokeMyth migrate (after native-only `0x504D4433`)

| Path | Status |
| --- | --- |
| Convert `0x504D2433` / `0x504D2533` / `0x504D1333` | **Gone.** Rejected, not migrate-read. Do not re-add. |
| Convert `0x504D4133` (65→68) | **KEEP** — still coded and documented. Not obsolete until catalogs are all 4433. |
| Classic 4-section import | **KEEP** — still used. |
| Dual `MigrateNew` / `MigrateReplace` | **KEEP** — live Dual UI, not DAT-era leftover. |

### Dead helpers (P2 — not P0 systems)

| Item | Evidence |
| --- | --- |
| `ObjectBuilderWorker.getOfficialVersion()` | Defined ~4465; **no** calls in that file. Windows have their own copies (those **are** used). |
| `CategoryRegistry.forVersion()` | No `CategoryRegistry.forVersion` call sites. `profileForVersion` / `forProfile` remain live. |
| `CategoryRegistry.datSectionCount(profile)` | No call sites. `FilesInfoPanel` has a **local** `datSectionCount(info)`. |
| `ThingTypeStorage._thingsCount` | Written in count refresh; **never read**. |
| `ThingTypeStorage` dictionary getters `items` / `outfits` / `npcs` / `pokemons` / `pokemonAddons` / `pokemonAbilities` / `effects` / `missiles` | No `.items` / `.outfits` / … on a `ThingTypeStorage` instance; storage uses internals + `getThingType`. Counts (`itemsCount`, …) **are** used. |
| `CategoryRegistry` group `"pokemonOutfits"` + `ThingCategory.POKEMON_OUTFITS` | Registered as a group; **tree uses `pokemonSprites`**. No `normalizeKey` alias to `pokemonOutfits`. |
| `ObjectBuilder.mxml` `_canColorize` / `_isOutfit` | Assigned in the thing setter; **never read**. Live copies live on `ThingPreviewPanel`. |

### Useless comments (P2 samples)

- `ObjectBuilder.mxml` ~2782: commented `window.addEventListener(Event.CLOSE, … exit())`.
- `slicer/settings/SlicerSettings.as` ~72: commented `trace(error.message)`.
- `ObjectBuilderWorker.as` large `// ----` section banners (~1711, ~2076, ~4039).
- `MetadataWriter.as` per-field `// Write width` narration (~107–136).

Do not treat KEEP contract comments (`LegacyVersionMigration` quarantine header, `syncOrCreateItem` “do not use on update/move/swap”) as C1.

---

## G1 — Docs

### KEEP

- `docs/DAT_WIRE.md` — locked wire table. **Do not delete.**
- `tools/verify_dat_wire.py` + `DatWireVerify.as`.
- `README.md` current contract (4433 write, 4133 convert, classic import).
- `CHANGELOG.md` **historical** 2433/4133 entries under old versions — keep as history.
- `src/config/attributes/README.md` — matches `pms333.xml`.

### Stale wording (P2, edit later — do not drop the file)

`docs/DAT_WIRE.md` checklist item 1:

> Open a current native `0x504D4133` DAT → convert to `0x504D4433`

“Current native” is **`0x504D4433`**. 4133 is the **previous** convert source (table at top of the same file is correct). Checklist item 8 still says classic import must not rewrite as 4133 — keep that intent.

---

## J1 — Unused MXML components

**None confirmed.** Sampled windows (`SwapWithIdWindow`, `MigrateConfirmWindow`, `SpriteCandidatesWindow`, `ItemEditorWindow`, `QuantityPromptWindow`, `CreateTemplateWindow`, `DualModeViewUI` → `DualModeViewBase`, Toolbar skin) have `new`, embed, or MXML root use.

---

## J2 — Unused `[Bindable]` / unused state

| Item | Note |
| --- | --- |
| `ObjectBuilder.mxml` `_previewZoom` | `[Bindable]` but only assigned/read in script (`thingPreview.zoom`). Not a binding consumer. |
| `ObjectBuilder.mxml` `_canColorize` / `_isOutfit` | `[Bindable]` and unread (see C1). |
| `ThingPreviewPanel.showColorize` / `AssetBrowserPane.sideLabel` | Setters update children imperatively; Bindable is optional noise, **not** unused properties. |

---

## J3 — Dead CSS

**None confirmed.** `src/ObjectBuilder.css` is global Spark/MX skins (`com.mignari.skins.*`, Nail combo). No orphan `styleName` hunt proved a dead rule. False-negative.

---

## J4 — Unused / duplicate locale keys

Dynamic keys **are live** (do not delete as unused):

- `itemFamilyGroup` + capitalized `CategoryRegistry` group key (`evoItems` → `itemFamilyGroupEvoItems`, `architecture` → `itemFamilyGroupArchitecture`, …) via `ThingCategory.groupLabel` / `ItemSubCategory.groupLocale`.
- `{category}Short` via `ThingCategory.shortLabel` for **current** leaf keys.
- `menu.*` keys that `ob/menu/Menu.as` actually requests (`menu.file`, `menu.open`, `menu.compile`, …). Open Dual is the Open Assets window, not `menu.openDual`.

### Duplicate declarations (later value wins)

`animationDuration`, `zoom`, `outfits`, `container` (singular vs plural conflict), `importingObjects`, `confirmRemoveMultipleThings`, `objectCopied`, `propertiesCopied`, `patternsCopied`.

### High-confidence unused keys (no dynamic constructor)

| Key | Why |
| --- | --- |
| `asItem` | Only in `strings.properties`. |
| `itemFamilyGroupEvolutionStones` | Group key is `evoItems` → `itemFamilyGroupEvoItems`. |
| `itemFamilyGroupEvoStones` | Same; duplicate of Evo. Items naming. |
| `itemFamilyGroupWalls` | Group key is `architecture`. |
| `itemFamilyGroupPokemonOutfits` | Tree group is `pokemonSprites`. |
| `missileMoveShort` | Leaf merged into `missile`; convert still understands `missileMove` as **key**, not this string. |
| `pokemonAbilityShort` / `pokemonMovementShort` | Convert aliases, not current leaf `*Short` lookups (`pokemonCombatShort` / `pokemonFlyShort` are the live shorts). |
| `mergeClientFiles`, `lookTypeGenerator`, `frameDurationsOptimizer`, `frameGroupsConverter`, `convertOutfits`, `addRemoveFrameGroups`, `animationEditor` | No MXML `@Resource` / `Resources.getString` / menu builder use. |
| `destClientId`, `destClientIdHint` | Dual migrate UI does not reference these keys. |
| `menu.merge`, `menu.undo`, `menu.redo`, `menu.edit`, `menu.openDual`, `menu.save`, `menu.checkForUpdate`, `menu.helpContents` | Not requested by `Menu.as` (no Edit/Undo/Merge/Save/Update items). |

---

## J5 — Unused assets

| Item | Evidence |
| --- | --- |
| `assets/fonts/Ubuntu/*` | No embed / CSS `fontFamily` (CSS uses Verdana). Not in `asconfig.json` `airOptions.files`. |
| `Assets.PASTE`, `Assets.VIEWER`, `Assets.SLICER`, `Assets.ANIMATION` | `[Embed]` constants with **no** `Assets.*` consumers. Menu/tools do not use these classes. |
| `Assets.ITEM_EDITOR` | Second embed of `info.png` (same as `Assets.INFO`); no `ITEM_EDITOR` consumer. |

Do **not** delete icon PNGs used by other `Assets.*` constants or `assets/icon` (AIR app icon via `asconfig.json`).

`libs/*.swc` (`NailLib`, `mignari`, `mignari_core`, `blooddy_crypto`) are on `library-path`. Not unused.

---

## I1 — Live gambiarras (inventory only)

Do **not** “clean these up” as dead code. They are load-bearing.

1. **Classic destination promote** — `ObjectBuilderWorker.promoteDestinationToPokeMyth333()` after Open/Open Dual of a 4-section DAT; compile then writes 4433.
2. **4133 convert dirty flag** — `_convertedFromLegacy65` / `ClientInfo` convert warning until Compile (`datNeedsConvert`).
3. **Missile Move remap** — `_missileMoveIdRemap` when merging Legacy+Move into General during 65→68 convert; OTB looks retargeted.
4. **`syncOtbOnAdd`** — create OTB/lua row only for **new** Things; blocked on update/move/swap/recategorize (`syncOrCreateItem` comment).
5. **Duplicate-server-item bypass** — duplicate can force-create OTB even if the pref was off for a prior empty Thing (`ObjectBuilderWorker` ~2537).
6. **Trocar com ID vs AIR `NativeMenuItem.visible`** — `ThingRendererBase.setSwapWithIdPresent` add/remove `customItems` so Classic never shows the action (`DAT_WIRE.md` checklist 11).
7. **OTClient usable flag** — `MetadataWriter6`: usable expressed as `DEFAULT_ACTION` use because OTC remaps wire `>16` (`usable` → `NoMoveAnimation` trap).
8. **OTFI `metadata-controller`** — still read/written; no longer selects MetadataWriter; stripping breaks existing `.otfi`.
9. **Item Editor refresh-loop guard** — `ObjectBuilder.mxml` `_previewingItemEditorClientId` / ignore property change while worker updates.
10. **AIR file-association invoke** — `applicationInvokeHandler` + `_invokeArgs` before `creationComplete`.
11. **Lua `missileMove` on read** — `ItemsLuaReader` still accepts the old key so 65-section `items.lua` convert can retarget.

---

## Explicit non-recommendations

Do **not** ship a cleanup PR that:

- Removes Trocar com ID, Classic import, Dual migrate, or 4133→4433 convert.
- Gates or deletes `syncOtbOnAdd`.
- Changes K-full leaf order / signature (`0x504D4433`, ids 0–67).
- Deletes `docs/DAT_WIRE.md` or `tools/verify_dat_wire.py`.
- Collapses `MetadataReader1`–`5` because “native is 4433 only”.

Suggested later PRs (lists only, not this change):

1. Locale: drop duplicate keys + the unused table in J4.
2. Tiny dead helpers: Worker `getOfficialVersion`, `_thingsCount`, unused dictionary getters, `pokemonOutfits` group alias.
3. Wording fix in `DAT_WIRE.md` checklist item 1 (“previous 65-section native”, not “current native”).
4. Drop unused `Assets` embeds / Ubuntu fonts if a resources pass is desired.

---

## Evidence notes

- Signature policy: `src/otlib/core/ClientVersion.as` (`isReadablePokeMythDatSignature`, `isRejectedPokeMythDatSignature`); load: `ThingTypeStorage.loadDatFromReader` (~2075).
- Compile: `ThingTypeStorage.compile` → `MetadataWriter6` + `ClientVersion.DAT_SIGNATURE`.
- Classic reader factory: `src/otlib/core/LegacyVersionMigration.as`.
- Worker command registrations: `ObjectBuilderWorker.as` ~381–441; Dual migrate ~3524 / ~3570.
- Locale scan: keys not present as literals **and** not produced by `itemFamilyGroup*` / `*Short` / `Resources.getString("menu.…")` actually called from `Menu.as`.
- `python3 tools/verify_dat_wire.py` on this revision: OK.
