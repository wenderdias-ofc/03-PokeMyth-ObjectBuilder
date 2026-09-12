#!/usr/bin/env python3
"""Static check for the item-family picker data contract (no AIR required)."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def locale_keys(text: str) -> dict[str, str]:
    keys = {}
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        keys[key] = value
    return keys


def brace_balance(text: str, path: str) -> list[str]:
    errors = []
    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    in_str = None
    i = 0
    line = 1
    while i < len(text):
        ch = text[i]
        if ch == "\n":
            line += 1
        if in_str:
            if ch == "\\" and i + 1 < len(text):
                i += 2
                continue
            if ch == in_str:
                in_str = None
            i += 1
            continue
        if ch in ("'", '"'):
            in_str = ch
        elif ch in "([{":
            stack.append((ch, line))
        elif ch in ")]}":
            if not stack or stack[-1][0] != pairs[ch]:
                errors.append(f"{path}:{line}: unmatched {ch}")
            else:
                stack.pop()
        i += 1
    for ch, ln in stack:
        errors.append(f"{path}:{ln}: unclosed {ch}")
    return errors


def parse_registry_defs(text: str) -> list[dict]:
    # def(id, ThingCategory.KEY, "Name", firstClientId, ..., uiGroup)
    pattern = re.compile(
        r'def\(\s*(\d+)\s*,\s*ThingCategory\.([A-Z0-9_]+)\s*,\s*"([^"]+)"\s*,\s*(\d+)[^)]*?(?:,\s*"([^"]*)")?\s*\)',
        re.S,
    )
    rows = []
    for match in pattern.finditer(text):
        rows.append(
            {
                "id": int(match.group(1)),
                "const": match.group(2),
                "name": match.group(3),
                "first_id": int(match.group(4)),
                "ui_group": match.group(5) or "",
            }
        )
    return rows


def parse_thing_category_keys(text: str) -> dict[str, str]:
    keys = {}
    for match in re.finditer(r'public static const ([A-Z0-9_]+):String = "([^"]+)"', text):
        keys[match.group(1)] = match.group(2)
    return keys


def main() -> int:
    errors: list[str] = []
    locale = locale_keys(read("locale/en_US/strings.properties"))
    required = [
        "itemFamilyIdsFrom",
        "itemFamilySection",
        "itemFamilyPickerTooltip",
        "itemFamilyGroupCorpses",
        "itemFamilyGroupPokemonIcons",
        "itemFamilyGroupEvolutionStones",
        "corpseBase",
        "corpseShiny",
        "corpseRegional",
        "corpsePokeMyth",
        "pokeball",
        "pokemonIconAlive",
        "pokemonIconFainted",
        "evolveStone",
        "megaStone",
        "items",
        "item",
    ]
    for key in required:
        if key not in locale:
            errors.append(f"missing locale key: {key}")

    # Short leaf names — no slash fake-hierarchy.
    for key in (
        "corpseBase",
        "corpseShiny",
        "corpseRegional",
        "corpsePokeMyth",
        "pokemonIconAlive",
        "pokemonIconFainted",
        "evolveStone",
        "megaStone",
    ):
        value = locale.get(key, "")
        if " / " in value:
            errors.append(f"locale {key} still uses slash hierarchy: {value}")

    if "{0}" not in locale.get("itemFamilyIdsFrom", ""):
        errors.append("itemFamilyIdsFrom must include {0} for first client id")
    if "{0}" not in locale.get("itemFamilySection", ""):
        errors.append("itemFamilySection must include {0} for DAT index")

    const_to_key = parse_thing_category_keys(read("src/otlib/things/ThingCategory.as"))
    defs = parse_registry_defs(read("src/otlib/things/CategoryRegistry.as"))
    if len(defs) < 17:
        errors.append(f"expected >= 17 PokeMyth defs, got {len(defs)}")

    item_family = []
    for row in defs:
        key = const_to_key.get(row["const"])
        if not key:
            continue
        row["key"] = key
        if row["const"] == "ITEM" or row["ui_group"] or key in (
            "pokeball",
            "corpseBase",
            "pokemonIconAlive",
            "evolveStone",
            "megaStone",
        ):
            item_family.append(row)

    # Simulate picker rows the same way ItemSubCategory does.
    leaves = [d for d in defs if d.get("key") and d["const"] != "ITEM" and d["const"] not in (
        "OUTFIT", "NPC", "POKEMON", "POKEMON_ADDON", "POKEMON_ABILITY",
        "EFFECT", "VISUAL_EFFECT", "MISSILE",
    )]
    # item-family leaves are isItemFamily && key != item. Registry order after missile.
    leaf_keys = [d for d in defs if d["const"] in (
        "CORPSE_BASE", "CORPSE_SHINY", "CORPSE_REGIONAL", "CORPSE_POKEMYTH",
        "POKEBALL", "POKEMON_ICON_ALIVE", "POKEMON_ICON_FAINTED",
        "EVOLVE_STONE", "MEGA_STONE",
    )]

    if len(leaf_keys) != 9:
        errors.append(f"expected 9 item-family leaves, got {len(leaf_keys)}")

    item_def = next((d for d in defs if d["const"] == "ITEM"), None)
    if not item_def or item_def["first_id"] != 100:
        errors.append("ITEM firstClientId must stay 100")
    for leaf in leaf_keys:
        if leaf["first_id"] != 1:
            errors.append(f"{leaf['const']} firstClientId must stay 1, got {leaf['first_id']}")

    # Wiring
    picker_users = [
        "src/ObjectBuilder.mxml",
        "src/ob/components/AssetBrowserPane.mxml",
        "src/otlib/components/ServerItemPanel.mxml",
    ]
    for path in picker_users:
        text = read(path)
        if "ItemFamilyPicker" not in text:
            errors.append(f"{path} does not use ItemFamilyPicker")
        if re.search(r'id="subCategoryDropDown"[\s\S]{0,200}labelField=', text):
            errors.append(f"{path} still uses stock labelField on subcategory picker")

    css = read("src/ObjectBuilder.css")
    if "otlib|ItemFamilyPicker" not in css:
        errors.append("ObjectBuilder.css missing ItemFamilyPicker dark skin")

    as_files = [
        "src/otlib/things/ItemSubCategory.as",
        "src/otlib/components/ItemFamilyPicker.as",
        "src/otlib/components/renders/ItemFamilyPickerRenderer.as",
    ]
    for path in as_files:
        errors.extend(brace_balance(read(path), path))
        if "classic" in read(path).lower() and "write" in read(path).lower():
            # only fail if we reintroduced classic write helpers
            if "createLegacyWriter" in read(path):
                errors.append(f"{path} reintroduces classic write path")

    # Contract unchanged
    registry = read("src/otlib/things/CategoryRegistry.as")
    thing_cat = read("src/otlib/things/ThingCategory.as")
    if "CORPSE_BASE" not in thing_cat or "corpseBase" not in thing_cat:
        errors.append("ThingCategory lost corpseBase contract")
    if "itemFamilyLeafKeys" not in registry:
        errors.append("CategoryRegistry.itemFamilyLeafKeys missing")

    print("Item-family picker static check")
    print(f"  locale keys: {len(required)} required present={all(k in locale for k in required)}")
    print(f"  registry defs parsed: {len(defs)}")
    print(f"  item-family leaves: {len(leaf_keys)}")
    if item_def:
        print(f"  ITEM firstId={item_def['first_id']} section={item_def['id']}")
    for leaf in leaf_keys:
        key = const_to_key.get(leaf["const"], "?")
        print(f"  leaf {leaf['id']:2} {key:20} firstId={leaf['first_id']} group={leaf['ui_group']!r} label={locale.get(key, '?')}")
    print(f"  picker rows (conceptual): Items + {sum(1 for d in leaf_keys if d['ui_group'])} grouped + headers + ungrouped")

    if errors:
        print("FAILED:")
        for err in errors:
            print("  -", err)
        return 1
    print("OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
