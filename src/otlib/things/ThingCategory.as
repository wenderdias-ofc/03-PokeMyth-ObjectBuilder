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

        public static const CORPSE_ALOLAN:String = "corpseAlolan";
        public static const CORPSE_GALARIAN:String = "corpseGalarian";
        public static const CORPSE_HISUIAN:String = "corpseHisuian";
        public static const CORPSE_PALDEAN:String = "corpsePaldean";
        public static const EVOLVE_STONE_SHINY:String = "evolveStoneShiny";
        public static const NATURE_VEGETATION:String = "natureVegetation";
        public static const NATURE_WATER:String = "natureWater";
        public static const NATURE_TERRAIN:String = "natureTerrain";
        public static const FLOOR:String = "floor";
        public static const WALL:String = "wall";
        public static const DOOR:String = "door";
        public static const WINDOW:String = "window";
        public static const DECORATION:String = "decoration";
        public static const CONTAINER:String = "container";
        public static const FOOD:String = "food";
        public static const POTION:String = "potion";
        public static const HELD:String = "held";
        public static const EFFECT_POKEBALL:String = "effectPokeball";
        public static const MISSILE_MOVE:String = "missileMove";
        public static const MISSILE_POKEBALL:String = "missilePokeball";

        /** Native PokeMyth 333 DAT / protocol sections (37). */
        private static var _pokemythCategories:Vector.<String>;
        public static function get POKEMYTH_CATEGORIES():Vector.<String>
        {
            if (!_pokemythCategories)
                _pokemythCategories = CategoryRegistry.sectionKeys(DatProfile.POKEMYTH_333);
            return _pokemythCategories;
        }

        /** Authoring / destination catalog — always the 37-section PokeMyth 333 table. */
        public static function getAuthoringCategories():Vector.<String>
        {
            return POKEMYTH_CATEGORIES;
        }

        public static function getAuthoringSidebarCategories():Vector.<String>
        {
            return CategoryRegistry.sidebarKeys(DatProfile.POKEMYTH_333);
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

        public static function sidebarRootFor(category:String):String
        {
            if (isNullOrEmpty(category))
                return ITEM;
            return CategoryRegistry.sidebarRootKey(DatProfile.POKEMYTH_333, category);
        }

        public static function hasSubcategoryTree(category:String, versionValue:uint = 0):Boolean
        {
            var profile:String = (versionValue == 0)
                ? DatProfile.POKEMYTH_333
                : CategoryRegistry.profileForVersion(versionValue);
            return CategoryRegistry.hasSubcategoryTree(profile, category);
        }

        public static function sidebarRootForVersion(category:String, versionValue:uint):String
        {
            var profile:String = CategoryRegistry.profileForVersion(versionValue);
            if (isNullOrEmpty(category))
                return ITEM;
            return CategoryRegistry.sidebarRootKey(profile, category);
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

        /** Pokemon / PokemonAddon / PokemonAbility (no trainer color mask). */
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

        /**
         * DAT sections stored in ThingTypeStorage extra maps (wire id >= 8).
         * Includes item-family leaves plus effectPokeball / missileMove / missilePokeball.
         */
        public static function usesExtraStorage(category:String):Boolean
        {
            var def:CategoryDefinition = definitionForAny(category);
            return def != null && def.isDatSection && def.id >= 8;
        }

        public static function isEffect(category:String):Boolean
        {
            return category == EFFECT || category == VISUAL_EFFECT || category == EFFECT_POKEBALL;
        }

        public static function isMissileFamily(category:String):Boolean
        {
            return category == MISSILE || category == MISSILE_MOVE || category == MISSILE_POKEBALL;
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
            if (def && def.isDatSection)
                return def.key;

            def = CategoryRegistry.getByKey(DatProfile.CLASSIC_4, value);
            return (def && def.isDatSection) ? def.key : null;
        }

        /**
         * Protocol / PokeMyth 333 DAT section index (0–36).
         * OTB attr 0x2E and lua datCategory use this native table.
         */
        public static function getCategoryByValue(value:uint):String
        {
            var def:CategoryDefinition = CategoryRegistry.getById(DatProfile.POKEMYTH_333, value);
            return def ? def.key : null;
        }

        /** Protocol / PokeMyth 333 DAT section index (0–36). */
        public static function getValue(category:String):uint
        {
            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, category);
            if (def && def.isDatSection)
                return def.id;
            return 0xFF;
        }

        /** Canonical camelCase lua/OTB key; defaults to item. */
        public static function luaKey(category:String):String
        {
            var key:String = getCategory(category);
            return key ? key : ITEM;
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
            if (def && def.isDatSection)
                return def;
            def = CategoryRegistry.getByKey(DatProfile.CLASSIC_4, category);
            return (def && def.isDatSection) ? def : null;
        }
    }
}
