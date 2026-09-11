/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Registry of CategoryDefinition per DatProfile. Behavior-preserving.
*  Lua/OTB keys are camelCase (corpseBase). UI labels come from locale.
*/

package otlib.things
{
    import nail.errors.AbstractClassError;
    import nail.utils.StringUtil;
    import nail.utils.isNullOrEmpty;

    import otlib.core.ClientVersion;

    public final class CategoryRegistry
    {
        private static var _pokemyth333:Vector.<CategoryDefinition>;
        private static var _classic4:Vector.<CategoryDefinition>;

        public function CategoryRegistry()
        {
            throw new AbstractClassError(CategoryRegistry);
        }

        public static function forProfile(profile:String):Vector.<CategoryDefinition>
        {
            switch (profile)
            {
                case DatProfile.POKEMYTH_333:
                    return pokemyth333();
                case DatProfile.CLASSIC_4:
                    return classic4();
            }
            return pokemyth333();
        }

        /**
         * Resolve profile from client version value (same rules as getCategoriesForVersion).
         */
        public static function forVersion(versionValue:uint):Vector.<CategoryDefinition>
        {
            return forProfile(profileForVersion(versionValue));
        }

        public static function profileForVersion(versionValue:uint):String
        {
            return ClientVersion.isCurrent(versionValue) ? DatProfile.POKEMYTH_333 : DatProfile.CLASSIC_4;
        }

        public static function getById(profile:String, id:uint):CategoryDefinition
        {
            var list:Vector.<CategoryDefinition> = forProfile(profile);
            for (var i:uint = 0; i < list.length; i++)
            {
                if (list[i].id == id && list[i].isDatSection)
                    return list[i];
            }
            return null;
        }

        public static function getByKey(profile:String, key:String):CategoryDefinition
        {
            if (isNullOrEmpty(key))
                return null;

            var normalized:String = normalizeKey(key);
            var list:Vector.<CategoryDefinition> = forProfile(profile);
            for (var i:uint = 0; i < list.length; i++)
            {
                if (list[i].key == normalized)
                    return list[i];
            }
            return null;
        }

        /** Ordered dat-section keys for a profile (same order as DAT header). */
        public static function sectionKeys(profile:String):Vector.<String>
        {
            var list:Vector.<CategoryDefinition> = forProfile(profile);
            var keys:Vector.<String> = new Vector.<String>();
            for (var i:uint = 0; i < list.length; i++)
            {
                if (list[i].isDatSection)
                    keys.push(list[i].key);
            }
            return keys;
        }

        public static function datSectionCount(profile:String):uint
        {
            var count:uint = 0;
            var list:Vector.<CategoryDefinition> = forProfile(profile);
            for (var i:uint = 0; i < list.length; i++)
            {
                if (list[i].isDatSection)
                    count++;
            }
            return count;
        }

        /** Ordered keys shown in the left-hand category dropdown. */
        public static function sidebarKeys(profile:String):Vector.<String>
        {
            var list:Vector.<CategoryDefinition> = forProfile(profile);
            var keys:Vector.<String> = new Vector.<String>();
            for (var i:uint = 0; i < list.length; i++)
            {
                if (list[i].isDatSection && list[i].showInSidebar)
                    keys.push(list[i].key);
            }
            return keys;
        }

        public static function itemFamilyLeafKeys(profile:String):Vector.<String>
        {
            var list:Vector.<CategoryDefinition> = forProfile(profile);
            var keys:Vector.<String> = new Vector.<String>();
            for (var i:uint = 0; i < list.length; i++)
            {
                if (list[i].isDatSection && list[i].isItemFamily && list[i].key != ThingCategory.ITEM)
                    keys.push(list[i].key);
            }
            return keys;
        }

        // ------------------------------------------------------------------
        // Profiles (wire tables — do not reorder)
        // ------------------------------------------------------------------

        private static function pokemyth333():Vector.<CategoryDefinition>
        {
            if (!_pokemyth333)
            {
                _pokemyth333 = Vector.<CategoryDefinition>([
                    def(0, ThingCategory.ITEM, "Item", 100, false, true, "item", "mapItem", false, false, true, true, ""),
                    def(1, ThingCategory.OUTFIT, "Outfit", 1, true, false, "outfitColorized", "browseOnly", false, false),
                    def(2, ThingCategory.NPC, "Npc", 1, true, false, "creatureLook", "creatureNpc", false, false),
                    def(3, ThingCategory.POKEMON, "Pokemon", 1, true, false, "creatureLook", "creaturePokemon", false, true),
                    def(4, ThingCategory.POKEMON_ADDON, "PokemonAddon", 1, true, false, "creatureLook", "browseOnly", false, true),
                    def(5, ThingCategory.POKEMON_ABILITY, "PokemonAbility", 1, true, false, "creatureLook", "browseOnly", false, true),
                    def(6, ThingCategory.VISUAL_EFFECT, "VisualEffect", 1, false, false, "effect", "browseOnly", true, false),
                    def(7, ThingCategory.MISSILE, "Missile", 1, false, false, "missile", "browseOnly", false, false),
                    def(8, ThingCategory.CORPSE_BASE, "Base", 1, false, true, "item", "mapItem", false, false, true, false, "Corpses"),
                    def(9, ThingCategory.CORPSE_SHINY, "Shiny", 1, false, true, "item", "mapItem", false, false, true, false, "Corpses"),
                    def(10, ThingCategory.CORPSE_REGIONAL, "Regional", 1, false, true, "item", "mapItem", false, false, true, false, "Corpses"),
                    def(11, ThingCategory.CORPSE_POKEMYTH, "PokeMyth", 1, false, true, "item", "mapItem", false, false, true, false, "Corpses"),
                    def(12, ThingCategory.POKEBALL, "Pokeball", 1, false, true, "item", "mapItem", false, false, true, false, ""),
                    def(13, ThingCategory.POKEMON_ICON_ALIVE, "Alive", 1, false, true, "item", "mapItem", false, false, true, false, "Pokemon Icons"),
                    def(14, ThingCategory.POKEMON_ICON_FAINTED, "Fainted", 1, false, true, "item", "mapItem", false, false, true, false, "Pokemon Icons"),
                    def(15, ThingCategory.EVOLVE_STONE, "Stone", 1, false, true, "item", "mapItem", false, false, true, false, "Evolution Stones"),
                    def(16, ThingCategory.MEGA_STONE, "Mega Stone", 1, false, true, "item", "mapItem", false, false, true, false, "Evolution Stones")
                ]);
            }
            return _pokemyth333;
        }

        private static function classic4():Vector.<CategoryDefinition>
        {
            if (!_classic4)
            {
                _classic4 = Vector.<CategoryDefinition>([
                    def(0, ThingCategory.ITEM, "Item", 100, false, true, "item", "mapItem", false, false, true, true, ""),
                    def(1, ThingCategory.OUTFIT, "Outfit", 1, true, false, "outfitColorized", "browseOnly", false, false),
                    def(2, ThingCategory.EFFECT, "Effect", 1, false, false, "effect", "browseOnly", true, false),
                    def(3, ThingCategory.MISSILE, "Missile", 1, false, false, "missile", "browseOnly", false, false)
                ]);
            }
            return _classic4;
        }

        private static function def(
            id:uint,
            key:String,
            name:String,
            firstClientId:uint,
            hasDirection:Boolean,
            usesOtbClientId:Boolean,
            renderMode:String,
            paletteType:String,
            sharesEffectStorage:Boolean,
            isPokemonFamily:Boolean,
            isItemFamily:Boolean = false,
            showInSidebar:Boolean = true,
            uiGroup:String = ""):CategoryDefinition
        {
            return new CategoryDefinition(
                id, key, name, firstClientId, true, true, true,
                hasDirection, usesOtbClientId, renderMode, paletteType, sharesEffectStorage,
                isPokemonFamily, isItemFamily, showInSidebar, uiGroup);
        }

        private static function normalizeKey(value:String):String
        {
            value = StringUtil.toKeyString(value);
            switch (value)
            {
                case "item":
                    return ThingCategory.ITEM;
                case "outfit":
                    return ThingCategory.OUTFIT;
                case "npc":
                    return ThingCategory.NPC;
                case "pokemon":
                    return ThingCategory.POKEMON;
                case "pokemonaddon":
                case "pokemon_addon":
                    return ThingCategory.POKEMON_ADDON;
                case "pokemonability":
                case "pokemon_ability":
                    return ThingCategory.POKEMON_ABILITY;
                case "effect":
                    return ThingCategory.EFFECT;
                case "visualeffect":
                case "visual_effect":
                    return ThingCategory.VISUAL_EFFECT;
                case "missile":
                    return ThingCategory.MISSILE;
                case "corpsebase":
                case "corpse_base":
                    return ThingCategory.CORPSE_BASE;
                case "corpseshiny":
                case "corpse_shiny":
                    return ThingCategory.CORPSE_SHINY;
                case "corpseregional":
                case "corpse_regional":
                    return ThingCategory.CORPSE_REGIONAL;
                case "corpsepokemyth":
                case "corpsepokemonmyth":
                case "corpse_pokemyth":
                case "corpse_poke_myth":
                    return ThingCategory.CORPSE_POKEMYTH;
                case "pokeball":
                    return ThingCategory.POKEBALL;
                case "pokemoniconalive":
                case "pokemon_icon_alive":
                    return ThingCategory.POKEMON_ICON_ALIVE;
                case "pokemoniconfainted":
                case "pokemon_icon_fainted":
                    return ThingCategory.POKEMON_ICON_FAINTED;
                case "evolvestone":
                case "evolve_stone":
                    return ThingCategory.EVOLVE_STONE;
                case "megastone":
                case "mega_stone":
                    return ThingCategory.MEGA_STONE;
            }
            return value;
        }
    }
}
