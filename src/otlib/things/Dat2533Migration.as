/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  One-shot migrate-read of user DAT 0x504D2533 (37 sections).
*  Drops empty corpseRegional (old id 10) and remaps former ids 11–36 → 10–35.
*  Compile writes 0x504D2433. After that, Server/clients use 2433 only.
*/

package otlib.things
{
    import nail.errors.AbstractClassError;
    import nail.logging.Log;

    import otlib.core.ClientVersion;

    public final class Dat2533Migration
    {
        public static const SIGNATURE:uint = 0x504D2533;
        public static const SECTION_COUNT:uint = 37;
        public static const HEADER_SIZE:uint = 78;
        public static const REGIONAL_INDEX:uint = 10;
        public static const DROPPED_KEY:String = "corpseRegional";

        /** True after a 2533 DAT was migrate-read so OTB attr 0x2E wire ids remap. */
        public static var active:Boolean = false;

        public function Dat2533Migration()
        {
            throw new AbstractClassError(Dat2533Migration);
        }

        /**
         * Old 2533 wire id → new 2433 wire id.
         * 0–9 stay. 10 (corpseRegional) → 0xFF (dropped). 11–36 → 10–35.
         */
        public static function remapWireId(oldId:uint):uint
        {
            if (oldId == REGIONAL_INDEX)
                return 0xFF;
            if (oldId > REGIONAL_INDEX && oldId <= 36)
                return uint(oldId - 1);
            return oldId;
        }

        /**
         * Old 2533 section key at file index 0–36.
         * Index 10 is corpseRegional (dropped; not a 2433 DAT section).
         */
        public static function oldKeyAt(index:uint):String
        {
            switch (index)
            {
                case 0: return ThingCategory.ITEM;
                case 1: return ThingCategory.OUTFIT;
                case 2: return ThingCategory.NPC;
                case 3: return ThingCategory.POKEMON;
                case 4: return ThingCategory.POKEMON_ADDON;
                case 5: return ThingCategory.POKEMON_ABILITY;
                case 6: return ThingCategory.VISUAL_EFFECT;
                case 7: return ThingCategory.MISSILE;
                case 8: return ThingCategory.CORPSE_BASE;
                case 9: return ThingCategory.CORPSE_SHINY;
                case 10: return DROPPED_KEY;
                case 11: return ThingCategory.CORPSE_POKEMYTH;
                case 12: return ThingCategory.POKEBALL;
                case 13: return ThingCategory.POKEMON_ICON_ALIVE;
                case 14: return ThingCategory.POKEMON_ICON_FAINTED;
                case 15: return ThingCategory.EVOLVE_STONE;
                case 16: return ThingCategory.MEGA_STONE;
                case 17: return ThingCategory.CORPSE_ALOLAN;
                case 18: return ThingCategory.CORPSE_GALARIAN;
                case 19: return ThingCategory.CORPSE_HISUIAN;
                case 20: return ThingCategory.CORPSE_PALDEAN;
                case 21: return ThingCategory.EVOLVE_STONE_SHINY;
                case 22: return ThingCategory.NATURE_VEGETATION;
                case 23: return ThingCategory.NATURE_WATER;
                case 24: return ThingCategory.NATURE_TERRAIN;
                case 25: return ThingCategory.FLOOR;
                case 26: return ThingCategory.WALL;
                case 27: return ThingCategory.DOOR;
                case 28: return ThingCategory.WINDOW;
                case 29: return ThingCategory.DECORATION;
                case 30: return ThingCategory.CONTAINER;
                case 31: return ThingCategory.FOOD;
                case 32: return ThingCategory.POTION;
                case 33: return ThingCategory.HELD;
                case 34: return ThingCategory.EFFECT_POKEBALL;
                case 35: return ThingCategory.MISSILE_MOVE;
                case 36: return ThingCategory.MISSILE_POKEBALL;
            }
            return null;
        }

        /** 37 on-disk counts → 36 in-memory counts (skip corpseRegional). */
        public static function remapCounts(oldCounts:Vector.<uint>):Vector.<uint>
        {
            var out:Vector.<uint> = new Vector.<uint>(ClientVersion.DAT_SECTION_COUNT, true);
            var o:uint = 0;
            var limit:uint = oldCounts ? oldCounts.length : 0;
            for (var i:uint = 0; i < SECTION_COUNT; i++)
            {
                if (i == REGIONAL_INDEX)
                    continue;
                if (o >= out.length)
                    break;
                out[o++] = (i < limit) ? oldCounts[i] : 0;
            }
            return out;
        }

        public static function regionalCount(oldCounts:Vector.<uint>):uint
        {
            if (!oldCounts || oldCounts.length <= REGIONAL_INDEX)
                return 0;
            return oldCounts[REGIONAL_INDEX];
        }

        public static function warnIfRegionalNotEmpty(count:uint):void
        {
            if (count > 1)
                Log.warn("2533→2433 migrate: dropping corpseRegional (count=" + count + "). Section is not in 0x504D2433.");
        }
    }
}
