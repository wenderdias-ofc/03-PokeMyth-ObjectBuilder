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
    import otlib.resources.Resources;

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
        public static const POKEMON_COMBAT:String = "pokemonCombat";
        /** Previous Combat key. Convert maps this to pokemonCombat. */
        public static const POKEMON_ABILITY:String = "pokemonAbility";
        public static const POKEMON_FAMILY:String = "pokemonFamily";
        public static const POKEMON_SPRITES:String = "pokemonSprites";
        public static const POKEMON_ADDONS:String = "pokemonAddons";
        public static const POKEMON_FLY:String = "pokemonFly";
        public static const POKEMON_SURF:String = "pokemonSurf";
        public static const POKEMON_RIDE:String = "pokemonRide";
        /** Previous Movement leaf. Convert maps this to pokemonFly. */
        public static const POKEMON_MOVEMENT:String = "pokemonMovement";
        public static const POKEMON_SHINY:String = "pokemonShiny";
        public static const POKEMON_MEGA:String = "pokemonMega";
        public static const POKEMON_ALOLAN:String = "pokemonAlolan";
        public static const POKEMON_GALARIAN:String = "pokemonGalarian";
        public static const POKEMON_HISUIAN:String = "pokemonHisuian";
        public static const POKEMON_PALDEAN:String = "pokemonPaldean";
        public static const POKEMON_ORIGINAL:String = "pokemonOriginal";
        public static const POKEMON_ADDON_SHINY:String = "pokemonAddonShiny";
        public static const POKEMON_ADDON_MEGA:String = "pokemonAddonMega";
        public static const POKEMON_ADDON_ALOLAN:String = "pokemonAddonAlolan";
        public static const POKEMON_ADDON_GALARIAN:String = "pokemonAddonGalarian";
        public static const POKEMON_ADDON_HISUIAN:String = "pokemonAddonHisuian";
        public static const POKEMON_ADDON_PALDEAN:String = "pokemonAddonPaldean";
        public static const POKEMON_ADDON_ORIGINAL:String = "pokemonAddonOriginal";
        public static const POKEMON_ICONS_ALIVE:String = "pokemonIconsAlive";
        public static const POKEMON_ICONS_FAINTED:String = "pokemonIconsFainted";
        public static const POKEMON_ICON_ALIVE_SHINY:String = "pokemonIconAliveShiny";
        public static const POKEMON_ICON_ALIVE_MEGA:String = "pokemonIconAliveMega";
        public static const POKEMON_ICON_ALIVE_ALOLAN:String = "pokemonIconAliveAlolan";
        public static const POKEMON_ICON_ALIVE_GALARIAN:String = "pokemonIconAliveGalarian";
        public static const POKEMON_ICON_ALIVE_HISUIAN:String = "pokemonIconAliveHisuian";
        public static const POKEMON_ICON_ALIVE_PALDEAN:String = "pokemonIconAlivePaldean";
        public static const POKEMON_ICON_ALIVE_ORIGINAL:String = "pokemonIconAliveOriginal";
        public static const POKEMON_ICON_FAINTED_SHINY:String = "pokemonIconFaintedShiny";
        public static const POKEMON_ICON_FAINTED_MEGA:String = "pokemonIconFaintedMega";
        public static const POKEMON_ICON_FAINTED_ALOLAN:String = "pokemonIconFaintedAlolan";
        public static const POKEMON_ICON_FAINTED_GALARIAN:String = "pokemonIconFaintedGalarian";
        public static const POKEMON_ICON_FAINTED_HISUIAN:String = "pokemonIconFaintedHisuian";
        public static const POKEMON_ICON_FAINTED_PALDEAN:String = "pokemonIconFaintedPaldean";
        public static const POKEMON_ICON_FAINTED_ORIGINAL:String = "pokemonIconFaintedOriginal";
        public static const EFFECT:String = "effect";
        public static const VISUAL_EFFECT:String = "visualEffect";
        public static const MISSILE:String = "missile";

        public static const CORPSE_BASE:String = "corpseBase";
        public static const CORPSE_SHINY:String = "corpseShiny";
        public static const CORPSE_ORIGINAL:String = "corpseOriginal";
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
        public static const HELD_X:String = "heldX";
        public static const HELD_Y:String = "heldY";
        public static const HELD_Z:String = "heldZ";
        public static const POKEMON_LOOTS:String = "pokemonLoots";
        public static const ECONOMY:String = "economy";
        public static const BERRIES:String = "berries";
        public static const POKEMON_ITEMS:String = "pokemonItems";
        public static const FLOOR_BORDERS:String = "floorBorders";
        public static const STRUCTURES:String = "structures";
        /** Previous single Held leaf. Convert maps this to heldX. */
        public static const HELD:String = "held";
        public static const EFFECT_POKEBALL:String = "effectPokeball";
        /** Previous Missile / Move leaf. Convert merges this into missile. */
        public static const MISSILE_MOVE:String = "missileMove";
        public static const MISSILE_POKEBALL:String = "missilePokeball";
        public static const OUTFITS:String = "outfits";
        public static const EFFECTS:String = "effects";
        public static const MISSILES:String = "missiles";

        /** Native PokeMyth 333 DAT / protocol sections (74). */
        private static var _pokemythCategories:Vector.<String>;
        public static function get POKEMYTH_CATEGORIES():Vector.<String>
        {
            if (!_pokemythCategories)
                _pokemythCategories = CategoryRegistry.sectionKeys(DatProfile.POKEMYTH_333);
            return _pokemythCategories;
        }

        /** Authoring / destination catalog — always the native PokeMyth 333 table. */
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
            return category == POKEMON_COMBAT || category == POKEMON_ABILITY;
        }

        public static function isPokemonMovement(category:String):Boolean
        {
            return category == POKEMON_FLY || category == POKEMON_SURF
                || category == POKEMON_RIDE || category == POKEMON_MOVEMENT;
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

        public static function sameFamily(a:String, b:String):Boolean
        {
            return CategoryRegistry.sameFamily(DatProfile.POKEMYTH_333, a, b);
        }

        public static function familyLeafKeys(category:String):Vector.<String>
        {
            return CategoryRegistry.familyLeafKeys(DatProfile.POKEMYTH_333, category);
        }

        /** Item-family DAT leaf (not the ITEMS section itself). */
        public static function isItemFamilyLeaf(category:String):Boolean
        {
            return isItemFamily(category) && category != ITEM;
        }

        /**
         * Dedicated ThingTypeStorage maps: item, outfit, npc, pokemon,
         * pokemonAddon, pokemonCombat, visualEffect, missile.
         */
        public static function usesDedicatedStorage(category:String):Boolean
        {
            switch (category)
            {
                case ITEM:
                case OUTFIT:
                case NPC:
                case POKEMON:
                case POKEMON_ADDON:
                case POKEMON_COMBAT:
                case POKEMON_ABILITY:
                case EFFECT:
                case VISUAL_EFFECT:
                case MISSILE:
                    return true;
            }
            return false;
        }

        /**
         * DAT sections stored in ThingTypeStorage extra maps (not a dedicated dictionary).
         */
        public static function usesExtraStorage(category:String):Boolean
        {
            if (category == MISSILE_MOVE || category == POKEMON_MOVEMENT || category == HELD)
                return true;
            var def:CategoryDefinition = definitionForAny(category);
            return def != null && def.isDatSection && !usesDedicatedStorage(def.key);
        }

        public static function isEffect(category:String):Boolean
        {
            return category == EFFECT || category == VISUAL_EFFECT || category == EFFECT_POKEBALL;
        }

        public static function isMissileFamily(category:String):Boolean
        {
            return category == MISSILE || category == MISSILE_MOVE || category == MISSILE_POKEBALL;
        }

        /** Outfit, NPC, Pokémon 44–63, effects, and missiles. Item leaves are excluded. */
        public static function supportsPixelAlign(category:String):Boolean
        {
            if (category == OUTFIT || category == NPC)
                return true;
            return isPokemonFamily(category) || isEffect(category) || isMissileFamily(category);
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
         * Protocol / PokeMyth 333 DAT section index (0–73).
         * OTB attr 0x2E and lua datCategory use this native table.
         */
        public static function getCategoryByValue(value:uint):String
        {
            var def:CategoryDefinition = CategoryRegistry.getById(DatProfile.POKEMYTH_333, value);
            return def ? def.key : null;
        }

        /** Protocol / PokeMyth 333 DAT section index (0–73). */
        public static function getValue(category:String):uint
        {
            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, category);
            if (def && def.isDatSection)
                return def.id;
            return 0xFF;
        }

        /**
         * If `category` is a UI group, the first DAT leaf under it; otherwise the DAT key.
         */
        public static function resolveDatSection(category:String):String
        {
            var key:String = getCategory(category);
            if (key)
                return key;

            var leaves:Vector.<String> = CategoryRegistry.familyLeafKeys(DatProfile.POKEMYTH_333, category);
            if (leaves && leaves.length > 0)
                return leaves[0];
            return category;
        }

        /** Sidebar root label (Items, Outfits, Pokémon, Effects, Missiles). */
        public static function sidebarLabel(category:String):String
        {
            var key:String = sidebarRootFor(category);
            switch (key)
            {
                case ITEM:
                    return tr("items") || "Items";
                case OUTFIT:
                case OUTFITS:
                    return tr("outfits") || "Outfits";
                case POKEMON:
                case POKEMON_FAMILY:
                    return tr("pokemonFamily") || "Pokémon";
                case VISUAL_EFFECT:
                case EFFECTS:
                    return tr("effects") || "Effects";
                case MISSILE:
                case MISSILES:
                    return tr("missiles") || "Missiles";
            }
            return displayName(key);
        }

        /**
         * Breadcrumb / title path: Corpses / Alolan, Items / All, Trainers.
         */
        public static function breadcrumb(category:String):String
        {
            if (isNullOrEmpty(category))
                return tr("itemsAll") || "Items / All";

            var key:String = getCategory(category);
            if (!key)
                key = category;

            if (key == ITEM)
                return tr("itemsAll") || "Items / Uncategorized";

            var full:String = tr(key);
            if (full && full.indexOf(" / ") >= 0)
                return full;

            var node:CategoryNode = CategoryRegistry.nodeByKey(DatProfile.POKEMYTH_333, key);
            if (node && node.showInSidebar && node.isDatSection)
            {
                var side:String = sidebarLabel(key);
                var rootShort:String = shortLabel(key, node.definition);
                if (rootShort && rootShort != side)
                    return side + " / " + rootShort;
                return side;
            }

            if (node && node.parentKey)
            {
                var parent:CategoryNode = CategoryRegistry.nodeByKey(DatProfile.POKEMYTH_333, node.parentKey);
                if (parent)
                {
                    var leaf:String = shortLabel(key, node.definition);
                    if (parent.isGroup)
                        return groupLabel(parent.key) + " / " + leaf;
                    if (parent.showInSidebar)
                        return sidebarLabel(parent.key) + " / " + leaf;
                }
            }

            return full || displayName(key);
        }

        private static function shortLabel(key:String, def:CategoryDefinition):String
        {
            var shortName:String = tr(key + "Short");
            if (shortName)
                return shortName;
            var full:String = tr(key);
            if (full)
            {
                var sep:int = full.lastIndexOf(" / ");
                if (sep >= 0 && sep + 3 < full.length)
                    return full.substring(sep + 3);
            }
            return def && def.name ? def.name : key;
        }

        private static function groupLabel(groupKey:String):String
        {
            if (!groupKey)
                return "";
            var locKey:String = "itemFamilyGroup" + groupKey.charAt(0).toUpperCase() + groupKey.substring(1);
            var trs:String = tr(locKey);
            if (trs)
                return trs;
            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, groupKey);
            return def && def.name ? def.name : groupKey;
        }

        private static function tr(resourceName:String):String
        {
            if (!Resources.manager || !resourceName)
                return null;
            var value:String = Resources.getString(resourceName);
            if (!value || value.length == 0 || value == resourceName)
                return null;
            return value;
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
