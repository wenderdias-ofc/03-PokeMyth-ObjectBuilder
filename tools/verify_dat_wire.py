#!/usr/bin/env python3
"""Check CategoryRegistry native def() ids/keys against locked DAT_WIRE.md / DatWireVerify."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REGISTRY = ROOT / "src/otlib/things/CategoryRegistry.as"
DAT_WIRE = ROOT / "docs/DAT_WIRE.md"
VERIFY = ROOT / "src/otlib/things/DatWireVerify.as"
CLIENT = ROOT / "src/otlib/core/ClientVersion.as"

EXPECTED = [
    "item",
    "pokeball",
    "evolveStone",
    "evolveStoneShiny",
    "megaStone",
    "potion",
    "heldX",
    "heldY",
    "heldZ",
    "container",
    "corpseBase",
    "corpseShiny",
    "corpseOriginal",
    "corpseAlolan",
    "corpseGalarian",
    "corpseHisuian",
    "corpsePaldean",
    "pokemonIconAlive",
    "pokemonIconAliveShiny",
    "pokemonIconAliveMega",
    "pokemonIconAliveAlolan",
    "pokemonIconAliveGalarian",
    "pokemonIconAliveHisuian",
    "pokemonIconAlivePaldean",
    "pokemonIconAliveOriginal",
    "pokemonIconFainted",
    "pokemonIconFaintedShiny",
    "pokemonIconFaintedMega",
    "pokemonIconFaintedAlolan",
    "pokemonIconFaintedGalarian",
    "pokemonIconFaintedHisuian",
    "pokemonIconFaintedPaldean",
    "pokemonIconFaintedOriginal",
    "natureVegetation",
    "natureWater",
    "natureTerrain",
    "floor",
    "wall",
    "door",
    "window",
    "decoration",
    "food",
    "outfit",
    "npc",
    "pokemon",
    "pokemonShiny",
    "pokemonMega",
    "pokemonAlolan",
    "pokemonGalarian",
    "pokemonHisuian",
    "pokemonPaldean",
    "pokemonOriginal",
    "pokemonAddon",
    "pokemonAddonShiny",
    "pokemonAddonMega",
    "pokemonAddonAlolan",
    "pokemonAddonGalarian",
    "pokemonAddonHisuian",
    "pokemonAddonPaldean",
    "pokemonAddonOriginal",
    "pokemonFly",
    "pokemonSurf",
    "pokemonRide",
    "pokemonCombat",
    "visualEffect",
    "effectPokeball",
    "missile",
    "missilePokeball",
    "pokemonLoots",
    "economy",
    "berries",
    "pokemonItems",
    "floorBorders",
    "structures",
]


def fail(msg: str) -> None:
    print("FAIL:", msg)
    sys.exit(1)


def main() -> None:
    if len(EXPECTED) != 74:
        fail(f"EXPECTED length {len(EXPECTED)} != 74")

    text = REGISTRY.read_text(encoding="utf-8")
    defs = re.findall(
        r"def\((\d+),\s*ThingCategory\.([A-Z0-9_]+)",
        text,
    )
    # First 74 def() in pokemyth333() — skip classic4 by stopping at 67.
    native = []
    for sid, const in defs:
        i = int(sid)
        if i == 0 and native:
            break
        native.append((i, const))
    if len(native) != 74:
        fail(f"parsed {len(native)} native def() rows, expected 74")
    for i, (sid, const) in enumerate(native):
        if sid != i:
            fail(f"def id {sid} out of order at index {i}")

    verify = VERIFY.read_text(encoding="utf-8")
    keys = re.findall(r'"([A-Za-z0-9]+)"', verify.split("EXPECTED_KEYS")[1].split("];")[0])
    if keys != EXPECTED:
        fail("DatWireVerify.EXPECTED_KEYS != script EXPECTED")

    for i, key in enumerate(EXPECTED):
        if f"`{key}`" not in DAT_WIRE.read_text(encoding="utf-8"):
            fail(f"docs/DAT_WIRE.md missing `{key}`")

    client = CLIENT.read_text(encoding="utf-8")
    if "0x504D4A33" not in client or "DAT_SECTION_COUNT:uint = 74" not in client:
        fail("ClientVersion native signature/count mismatch")

    header = (ROOT / "src/otlib/things/MetadataFilePosition.as").read_text(encoding="utf-8")
    if "HEADER_SIZE:uint = 152" not in header:
        fail("HEADER_SIZE must be 152 (4 + 74*2)")

    print("OK: 74 sections, signature 0x504D4A33, registry/docs/verify aligned")


if __name__ == "__main__":
    main()
