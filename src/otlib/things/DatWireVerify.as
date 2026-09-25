/*
*  Local check that CategoryRegistry native leaves match the locked 74-section wire.
*  Run via tools/verify_dat_wire.py (source parse) or call DatWireVerify.errors().
*/

package otlib.things
{
    import nail.errors.AbstractClassError;

    public final class DatWireVerify
    {
        public function DatWireVerify()
        {
            throw new AbstractClassError(DatWireVerify);
        }

        public static const NATIVE_SIGNATURE:uint = 0x504D4A33;
        public static const NATIVE_SECTION_COUNT:uint = 74;

        public static const EXPECTED_KEYS:Array = [
            "item", "pokeball", "evolveStone", "evolveStoneShiny", "megaStone",
            "potion", "heldX", "heldY", "heldZ", "container",
            "corpseBase", "corpseShiny", "corpseOriginal", "corpseAlolan",
            "corpseGalarian", "corpseHisuian", "corpsePaldean",
            "pokemonIconAlive", "pokemonIconAliveShiny", "pokemonIconAliveMega",
            "pokemonIconAliveAlolan", "pokemonIconAliveGalarian",
            "pokemonIconAliveHisuian", "pokemonIconAlivePaldean", "pokemonIconAliveOriginal",
            "pokemonIconFainted", "pokemonIconFaintedShiny", "pokemonIconFaintedMega",
            "pokemonIconFaintedAlolan", "pokemonIconFaintedGalarian",
            "pokemonIconFaintedHisuian", "pokemonIconFaintedPaldean", "pokemonIconFaintedOriginal",
            "natureVegetation", "natureWater", "natureTerrain",
            "floor", "wall", "door", "window", "decoration", "food",
            "outfit", "npc",
            "pokemon", "pokemonShiny", "pokemonMega", "pokemonAlolan",
            "pokemonGalarian", "pokemonHisuian", "pokemonPaldean", "pokemonOriginal",
            "pokemonAddon", "pokemonAddonShiny", "pokemonAddonMega", "pokemonAddonAlolan",
            "pokemonAddonGalarian", "pokemonAddonHisuian", "pokemonAddonPaldean", "pokemonAddonOriginal",
            "pokemonFly", "pokemonSurf", "pokemonRide", "pokemonCombat",
            "visualEffect", "effectPokeball", "missile", "missilePokeball",
            "pokemonLoots", "economy", "berries", "pokemonItems",
            "floorBorders", "structures"
        ];

        public static function errors():Vector.<String>
        {
            var out:Vector.<String> = new Vector.<String>();
            var keys:Vector.<String> = CategoryRegistry.sectionKeys(DatProfile.POKEMYTH_333);
            if (keys.length != NATIVE_SECTION_COUNT)
                out.push("section count " + keys.length + " != " + NATIVE_SECTION_COUNT);
            if (keys.length != EXPECTED_KEYS.length)
                out.push("EXPECTED_KEYS length mismatch");
            var n:uint = Math.min(keys.length, EXPECTED_KEYS.length);
            for (var i:uint = 0; i < n; i++)
            {
                if (keys[i] != EXPECTED_KEYS[i])
                    out.push("id " + i + " key " + keys[i] + " != " + EXPECTED_KEYS[i]);
                var def:CategoryDefinition = CategoryRegistry.getById(DatProfile.POKEMYTH_333, i);
                if (!def || def.key != EXPECTED_KEYS[i])
                    out.push("getById(" + i + ") mismatch");
            }
            return out;
        }
    }
}
