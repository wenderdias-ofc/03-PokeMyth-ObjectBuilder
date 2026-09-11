/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Stable category keys + helpers that delegate to CategoryRegistry.
*/

package otlib.things
{
    import nail.errors.AbstractClassError;
    import nail.utils.isNullOrEmpty;

    import otlib.core.ClientVersion;

    public final class ThingCategory
    {
        public function ThingCategory(value:String)
        {
            throw new AbstractClassError(ThingCategory);
        }

        public static const ITEM:String = "item";
        public static const OUTFIT:String = "outfit";
        public static const NPC:String = "npc";
        public static const POKEMON:String = "pokemon";
        public static const POKEMON_ADDON:String = "pokemonAddon";
        public static const POKEMON_ABILITY:String = "pokemonAbility";
        public static const EFFECT:String = "effect";
        public static const VISUAL_EFFECT:String = "visualEffect";
        public static const MISSILE:String = "missile";

        public static const CORPSE_BASE:String = "corpseBase";
        public static const CORPSE_SHINY:String = "corpseShiny";
        public static const CORPSE_REGIONAL:String = "corpseRegional";
        public static const CORPSE_POKEMYTH:String = "corpsePokeMyth";
        public static const POKEBALL:String = "pokeball";
        public static const POKEMON_ICON_ALIVE:String = "pokemonIconAlive";
        public static const POKEMON_ICON_FAINTED:String = "pokemonIconFainted";
        public static const EVOLVE_STONE:String = "evolveStone";
        public static const MEGA_STONE:String = "megaStone";

        /** Classic Tibia DAT sections (4) — keys from CLASSIC_4 registry. */
        private static var _classicCategories:Vector.<String>;
        public static function get CLASSIC_CATEGORIES():Vector.<String>
        {
            if (!_classicCategories)
                _classicCategories = CategoryRegistry.sectionKeys(DatProfile.CLASSIC_4);
            return _classicCategories;
        }

        /** PokeMyth 333 DAT / protocol sections (17). */
        private static var _pokemythCategories:Vector.<String>;
        public static function get POKEMYTH_CATEGORIES():Vector.<String>
        {
            if (!_pokemythCategories)
                _pokemythCategories = CategoryRegistry.sectionKeys(DatProfile.POKEMYTH_333);
            return _pokemythCategories;
        }

        public static function isPokeMythVersion(versionValue:uint):Boolean
        {
            return ClientVersion.isCurrent(versionValue);
        }

        public static function getCategoriesForVersion(versionValue:uint):Vector.<String>
        {
            return CategoryRegistry.sectionKeys(CategoryRegistry.profileForVersion(versionValue));
        }

        public static function getSidebarCategoriesForVersion(versionValue:uint):Vector.<String>
        {
            return CategoryRegistry.sidebarKeys(CategoryRegistry.profileForVersion(versionValue));
        }

        public static function isValidForVersion(category:String, versionValue:uint):Boolean
        {
            return CategoryRegistry.getByKey(CategoryRegistry.profileForVersion(versionValue), category) != null;
        }

        public static function isPokemon(category:String):Boolean
        {
            return category == POKEMON;
        }

        public static function isPokemonAddon(category:String):Boolean
        {
            return category == POKEMON_ADDON;
        }

        public static function isPokemonAbility(category:String):Boolean
        {
            return category == POKEMON_ABILITY;
        }

        public static function isNpc(category:String):Boolean
        {
            return category == NPC;
        }

        /** Sprites with directions, layers and frame groups. */
        public static function hasDirectionalSprites(category:String):Boolean
        {
            var def:CategoryDefinition = definitionForAny(category);
            return def != null && def.hasDirection;
        }

        /** Pokemon-like single-layer look (no trainer color mask). */
        public static function isPokemonFamily(category:String):Boolean
        {
            var def:CategoryDefinition = definitionForAny(category);
            return def != null && def.isPokemonFamily;
        }

        public static function isItemFamily(category:String):Boolean
        {
            var def:CategoryDefinition = definitionForAny(category);
            return def != null && def.isItemFamily;
        }

        /** Item-family DAT leaf (not the ITEMS section itself). */
        public static function isItemFamilyLeaf(category:String):Boolean
        {
            return isItemFamily(category) && category != ITEM;
        }

        public static function isEffect(category:String):Boolean
        {
            return category == EFFECT || category == VISUAL_EFFECT;
        }

        public static function isValid(category:String):Boolean
        {
            return definitionForAny(category) != null
                || category == EFFECT
                || category == VISUAL_EFFECT;
        }

        public static function getMinId(category:String):uint
        {
            var def:CategoryDefinition = definitionForAny(category);
            return def != null ? def.firstClientId : 1;
        }

        public static function getCategory(value:String):String
        {
            if (isNullOrEmpty(value))
                return null;

            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, value);
            if (def)
                return def.key;

            def = CategoryRegistry.getByKey(DatProfile.CLASSIC_4, value);
            return def ? def.key : null;
        }

        /**
         * Protocol / PokeMyth 333 DAT section index (0–16).
         * Classic DAT uses a different physical order (item, outfit, effect, missile).
         */
        public static function getCategoryByValue(value:uint):String
        {
            var def:CategoryDefinition = CategoryRegistry.getById(DatProfile.POKEMYTH_333, value);
            return def ? def.key : null;
        }

        /** Protocol / PokeMyth 333 DAT section index (0–16). */
        public static function getValue(category:String):uint
        {
            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, category);
            return def ? def.id : 0xFF;
        }

        /** Classic DAT physical section index (0–3): item, outfit, effect, missile. */
        public static function getClassicValue(category:String):uint
        {
            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.CLASSIC_4, category);
            return def ? def.id : 0xFF;
        }

        public static function getClassicCategoryByValue(value:uint):String
        {
            var def:CategoryDefinition = CategoryRegistry.getById(DatProfile.CLASSIC_4, value);
            return def ? def.key : null;
        }

        public static function displayName(category:String):String
        {
            var def:CategoryDefinition = definitionForAny(category);
            return def ? def.name : category;
        }

        private static function definitionForAny(category:String):CategoryDefinition
        {
            if (isNullOrEmpty(category))
                return null;

            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, category);
            if (def)
                return def;
            def = CategoryRegistry.getByKey(DatProfile.CLASSIC_4, category);
            return def;
        }
    }
}
