/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Native category table for PokeMyth 3.33. CLASSIC_4 is import-only.
*  Lua/OTB keys are camelCase (corpseBase). UI labels come from locale.
*  Hierarchy is first-class CategoryNode (groups are not DAT sections).
*  Wire order of DAT sections 0–73 follows the UI tree (leaves only).
*/

package otlib.things
{
    import flash.utils.Dictionary;

    import nail.errors.AbstractClassError;
    import nail.utils.StringUtil;
    import nail.utils.isNullOrEmpty;

    import otlib.core.ClientVersion;

    public final class CategoryRegistry
    {
        private static var _pokemyth333:Vector.<CategoryDefinition>;
        private static var _pokemythGroups:Vector.<CategoryDefinition>;
        private static var _classic4:Vector.<CategoryDefinition>;
        private static var _pokemythTree:Vector.<CategoryNode>;
        private static var _pokemythNodes:Dictionary;
        private static var _classicTree:Vector.<CategoryNode>;
        private static var _classicNodes:Dictionary;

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

        public static function profileForVersion(versionValue:uint):String
        {
            if (versionValue == 0 || ClientVersion.isCurrent(versionValue))
                return DatProfile.POKEMYTH_333;
            return DatProfile.CLASSIC_4;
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

            if (profile == DatProfile.POKEMYTH_333)
            {
                var groups:Vector.<CategoryDefinition> = pokemythGroups();
                for (i = 0; i < groups.length; i++)
                {
                    if (groups[i].key == normalized)
                        return groups[i];
                }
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

        /** Ordered keys shown in the left-hand category dropdown (sidebar roots). */
        public static function sidebarKeys(profile:String):Vector.<String>
        {
            var roots:Vector.<CategoryNode> = tree(profile);
            var keys:Vector.<String> = new Vector.<String>();
            for (var i:uint = 0; i < roots.length; i++)
            {
                if (roots[i].showInSidebar)
                    keys.push(roots[i].key);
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

        /**
         * DAT sections stored in the extra-section dictionary.
         * Not a dedicated item / outfit / npc / pokemon / addon / combat / effect / missile map.
         */
        public static function extraSectionKeys(profile:String):Vector.<String>
        {
            var list:Vector.<CategoryDefinition> = forProfile(profile);
            var keys:Vector.<String> = new Vector.<String>();
            for (var i:uint = 0; i < list.length; i++)
            {
                if (list[i].isDatSection && !ThingCategory.usesDedicatedStorage(list[i].key))
                    keys.push(list[i].key);
            }
            return keys;
        }

        /**
         * Frozen 65-section key order of signature 0x504D4133 (convert-on-open only).
         */
        public static function legacy65SectionKeys():Vector.<String>
        {
            return Vector.<String>([
                ThingCategory.ITEM,
                ThingCategory.OUTFIT,
                ThingCategory.NPC,
                ThingCategory.POKEMON,
                ThingCategory.POKEMON_ADDON,
                ThingCategory.POKEMON_ABILITY,
                ThingCategory.VISUAL_EFFECT,
                ThingCategory.MISSILE,
                ThingCategory.CORPSE_BASE,
                ThingCategory.CORPSE_SHINY,
                ThingCategory.CORPSE_ORIGINAL,
                ThingCategory.POKEBALL,
                ThingCategory.POKEMON_ICON_ALIVE,
                ThingCategory.POKEMON_ICON_FAINTED,
                ThingCategory.EVOLVE_STONE,
                ThingCategory.MEGA_STONE,
                ThingCategory.CORPSE_ALOLAN,
                ThingCategory.CORPSE_GALARIAN,
                ThingCategory.CORPSE_HISUIAN,
                ThingCategory.CORPSE_PALDEAN,
                ThingCategory.EVOLVE_STONE_SHINY,
                ThingCategory.NATURE_VEGETATION,
                ThingCategory.NATURE_WATER,
                ThingCategory.NATURE_TERRAIN,
                ThingCategory.FLOOR,
                ThingCategory.WALL,
                ThingCategory.DOOR,
                ThingCategory.WINDOW,
                ThingCategory.DECORATION,
                ThingCategory.CONTAINER,
                ThingCategory.FOOD,
                ThingCategory.POTION,
                ThingCategory.HELD,
                ThingCategory.EFFECT_POKEBALL,
                ThingCategory.MISSILE_MOVE,
                ThingCategory.MISSILE_POKEBALL,
                ThingCategory.POKEMON_SHINY,
                ThingCategory.POKEMON_MEGA,
                ThingCategory.POKEMON_ALOLAN,
                ThingCategory.POKEMON_GALARIAN,
                ThingCategory.POKEMON_HISUIAN,
                ThingCategory.POKEMON_PALDEAN,
                ThingCategory.POKEMON_ORIGINAL,
                ThingCategory.POKEMON_ADDON_SHINY,
                ThingCategory.POKEMON_ADDON_MEGA,
                ThingCategory.POKEMON_ADDON_ALOLAN,
                ThingCategory.POKEMON_ADDON_GALARIAN,
                ThingCategory.POKEMON_ADDON_HISUIAN,
                ThingCategory.POKEMON_ADDON_PALDEAN,
                ThingCategory.POKEMON_ADDON_ORIGINAL,
                ThingCategory.POKEMON_MOVEMENT,
                ThingCategory.POKEMON_ICON_ALIVE_SHINY,
                ThingCategory.POKEMON_ICON_ALIVE_MEGA,
                ThingCategory.POKEMON_ICON_ALIVE_ALOLAN,
                ThingCategory.POKEMON_ICON_ALIVE_GALARIAN,
                ThingCategory.POKEMON_ICON_ALIVE_HISUIAN,
                ThingCategory.POKEMON_ICON_ALIVE_PALDEAN,
                ThingCategory.POKEMON_ICON_ALIVE_ORIGINAL,
                ThingCategory.POKEMON_ICON_FAINTED_SHINY,
                ThingCategory.POKEMON_ICON_FAINTED_MEGA,
                ThingCategory.POKEMON_ICON_FAINTED_ALOLAN,
                ThingCategory.POKEMON_ICON_FAINTED_GALARIAN,
                ThingCategory.POKEMON_ICON_FAINTED_HISUIAN,
                ThingCategory.POKEMON_ICON_FAINTED_PALDEAN,
                ThingCategory.POKEMON_ICON_FAINTED_ORIGINAL
            ]);
        }


        /** Frozen 68-section key order of signature 0x504D4433 (convert-on-open only). */
        public static function previous68SectionKeys():Vector.<String>
        {
            var all:Vector.<String> = sectionKeys(DatProfile.POKEMYTH_333);
            var out:Vector.<String> = new Vector.<String>();
            var n:uint = Math.min(all.length, 68);
            for (var i:uint = 0; i < n; i++)
                out.push(all[i]);
            // If registry already has 74, first 68 are the previous native leaves (append-only).
            return out;
        }

        public static function keyByLegacy65Id(id:uint):String
        {
            var keys:Vector.<String> = legacy65SectionKeys();
            if (id >= keys.length)
                return null;
            return keys[id];
        }

        public static function migrateKeyFromLegacy65(oldKey:String):String
        {
            if (!oldKey || oldKey.length == 0)
                return ThingCategory.ITEM;
            switch (oldKey)
            {
                case ThingCategory.POKEMON_ABILITY:
                    return ThingCategory.POKEMON_COMBAT;
                case ThingCategory.POKEMON_MOVEMENT:
                    return ThingCategory.POKEMON_FLY;
                case ThingCategory.HELD:
                    return ThingCategory.HELD_X;
                case ThingCategory.MISSILE_MOVE:
                    return ThingCategory.MISSILE;
            }
            var def:CategoryDefinition = getByKey(DatProfile.POKEMYTH_333, oldKey);
            if (def && def.isDatSection)
                return def.key;
            return oldKey;
        }

        /** Sidebar roots as CategoryNode trees. */
        public static function tree(profile:String):Vector.<CategoryNode>
        {
            if (profile == DatProfile.CLASSIC_4)
                return classicTree();
            return pokemythTree();
        }

        public static function nodeByKey(profile:String, key:String):CategoryNode
        {
            if (isNullOrEmpty(key))
                return null;
            var nodes:Dictionary = (profile == DatProfile.CLASSIC_4) ? classicNodes() : pokemythNodes();
            var node:CategoryNode = nodes[key] as CategoryNode;
            if (node)
                return node;
            var normalized:String = normalizeKey(key);
            return nodes[normalized] as CategoryNode;
        }

        /** Sidebar root key for a leaf or group (Item / Outfit / Pokemon / Effect / Missile). */
        public static function sidebarRootKey(profile:String, category:String):String
        {
            var node:CategoryNode = nodeByKey(profile, category);
            while (node)
            {
                if (node.showInSidebar)
                    return node.key;
                if (!node.parentKey || node.parentKey.length == 0)
                    break;
                node = nodeByKey(profile, node.parentKey);
            }

            var def:CategoryDefinition = getByKey(profile, category);
            if (def && def.isItemFamily)
                return ThingCategory.ITEM;
            return category;
        }

        public static function hasSubcategoryTree(profile:String, category:String):Boolean
        {
            var rootKey:String = sidebarRootKey(profile, category);
            var root:CategoryNode = nodeByKey(profile, rootKey);
            return root != null && root.children && root.children.length > 0;
        }

        /** DAT-section leaves under the same sidebar family (including the root if it is a section). */
        public static function familyLeafKeys(profile:String, category:String):Vector.<String>
        {
            var keys:Vector.<String> = new Vector.<String>();
            var root:CategoryNode = nodeByKey(profile, sidebarRootKey(profile, category));
            collectDatLeaves(root, keys);
            return keys;
        }

        public static function sameFamily(profile:String, a:String, b:String):Boolean
        {
            if (isNullOrEmpty(a) || isNullOrEmpty(b))
                return false;
            return sidebarRootKey(profile, a) == sidebarRootKey(profile, b);
        }

        private static function collectDatLeaves(node:CategoryNode, keys:Vector.<String>):void
        {
            if (!node)
                return;
            if (node.isDatSection)
                keys.push(node.key);
            if (!node.children)
                return;
            for (var i:uint = 0; i < node.children.length; i++)
                collectDatLeaves(node.children[i], keys);
        }

        // ------------------------------------------------------------------
        // Profiles (wire tables — do not reorder DAT ids)
        // ------------------------------------------------------------------

        private static function pokemyth333():Vector.<CategoryDefinition>
        {
            if (!_pokemyth333)
            {
                _pokemyth333 = Vector.<CategoryDefinition>([
                    // Wire ids 0–73 = UI tree leaf order. Groups are not sections.
                    def(0, ThingCategory.ITEM, "Uncategorized", 100, false, true, "item", "mapItem", false, true, true, "", ""),
                    def(1, ThingCategory.POKEBALL, "Poké Balls", 1, false, true, "item", "mapItem", false, true, false, "", "itemsPokemon"),
                    def(2, ThingCategory.EVOLVE_STONE, "Evo. Stones", 1, false, true, "item", "mapItem", false, true, false, "EvoItems", "evoItems"),
                    def(3, ThingCategory.EVOLVE_STONE_SHINY, "Shiny Stones", 1, false, true, "item", "mapItem", false, true, false, "EvoItems", "evoItems"),
                    def(4, ThingCategory.MEGA_STONE, "Mega Stones", 1, false, true, "item", "mapItem", false, true, false, "EvoItems", "evoItems"),
                    def(5, ThingCategory.POTION, "Potions", 1, false, true, "item", "mapItem", false, true, false, "", "itemsPokemon"),
                    def(6, ThingCategory.HELD_X, "HeldX", 1, false, true, "item", "mapItem", false, true, false, "HeldItems", "heldItems"),
                    def(7, ThingCategory.HELD_Y, "HeldY", 1, false, true, "item", "mapItem", false, true, false, "HeldItems", "heldItems"),
                    def(8, ThingCategory.HELD_Z, "HeldZ", 1, false, true, "item", "mapItem", false, true, false, "HeldItems", "heldItems"),
                    def(9, ThingCategory.CONTAINER, "Containers", 1, false, true, "item", "mapItem", false, true, false, "", "itemsPokemon"),
                    def(10, ThingCategory.CORPSE_BASE, "Base", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(11, ThingCategory.CORPSE_SHINY, "Shiny", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(12, ThingCategory.CORPSE_ORIGINAL, "Original", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(13, ThingCategory.CORPSE_ALOLAN, "Alolan", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(14, ThingCategory.CORPSE_GALARIAN, "Galarian", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(15, ThingCategory.CORPSE_HISUIAN, "Hisuian", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(16, ThingCategory.CORPSE_PALDEAN, "Paldean", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(17, ThingCategory.POKEMON_ICON_ALIVE, "Base", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(18, ThingCategory.POKEMON_ICON_ALIVE_SHINY, "Shiny", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(19, ThingCategory.POKEMON_ICON_ALIVE_MEGA, "Mega", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(20, ThingCategory.POKEMON_ICON_ALIVE_ALOLAN, "Alolan", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(21, ThingCategory.POKEMON_ICON_ALIVE_GALARIAN, "Galarian", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(22, ThingCategory.POKEMON_ICON_ALIVE_HISUIAN, "Hisuian", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(23, ThingCategory.POKEMON_ICON_ALIVE_PALDEAN, "Paldean", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(24, ThingCategory.POKEMON_ICON_ALIVE_ORIGINAL, "Original", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(25, ThingCategory.POKEMON_ICON_FAINTED, "Base", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(26, ThingCategory.POKEMON_ICON_FAINTED_SHINY, "Shiny", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(27, ThingCategory.POKEMON_ICON_FAINTED_MEGA, "Mega", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(28, ThingCategory.POKEMON_ICON_FAINTED_ALOLAN, "Alolan", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(29, ThingCategory.POKEMON_ICON_FAINTED_GALARIAN, "Galarian", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(30, ThingCategory.POKEMON_ICON_FAINTED_HISUIAN, "Hisuian", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(31, ThingCategory.POKEMON_ICON_FAINTED_PALDEAN, "Paldean", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(32, ThingCategory.POKEMON_ICON_FAINTED_ORIGINAL, "Original", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(33, ThingCategory.NATURE_VEGETATION, "Vegetation", 1, false, true, "item", "mapItem", false, true, false, "Nature", "nature"),
                    def(34, ThingCategory.NATURE_WATER, "Water", 1, false, true, "item", "mapItem", false, true, false, "Nature", "nature"),
                    def(35, ThingCategory.NATURE_TERRAIN, "Terrain", 1, false, true, "item", "mapItem", false, true, false, "Nature", "nature"),
                    def(36, ThingCategory.FLOOR, "Floors", 1, false, true, "item", "mapItem", false, true, false, "Architecture", "architecture"),
                    def(37, ThingCategory.WALL, "Walls", 1, false, true, "item", "mapItem", false, true, false, "Architecture", "architecture"),
                    def(38, ThingCategory.DOOR, "Doors", 1, false, true, "item", "mapItem", false, true, false, "Architecture", "architecture"),
                    def(39, ThingCategory.WINDOW, "Windows", 1, false, true, "item", "mapItem", false, true, false, "Architecture", "architecture"),
                    def(40, ThingCategory.DECORATION, "Decorations", 1, false, true, "item", "mapItem", false, true, false, "", "world"),
                    def(41, ThingCategory.FOOD, "Food", 1, false, true, "item", "mapItem", false, true, false, "", "world"),
                    def(42, ThingCategory.OUTFIT, "Trainers", 1, true, false, "outfitColorized", "browseOnly", false, false, false, "", "outfits"),
                    def(43, ThingCategory.NPC, "NPCs", 1, true, false, "creatureLook", "creatureNpc", false, false, false, "", "outfits"),
                    def(44, ThingCategory.POKEMON, "Base", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Sprites", "pokemonSprites"),
                    def(45, ThingCategory.POKEMON_SHINY, "Shiny", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Sprites", "pokemonSprites"),
                    def(46, ThingCategory.POKEMON_MEGA, "Mega", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Sprites", "pokemonSprites"),
                    def(47, ThingCategory.POKEMON_ALOLAN, "Alolan", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Sprites", "pokemonSprites"),
                    def(48, ThingCategory.POKEMON_GALARIAN, "Galarian", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Sprites", "pokemonSprites"),
                    def(49, ThingCategory.POKEMON_HISUIAN, "Hisuian", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Sprites", "pokemonSprites"),
                    def(50, ThingCategory.POKEMON_PALDEAN, "Paldean", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Sprites", "pokemonSprites"),
                    def(51, ThingCategory.POKEMON_ORIGINAL, "Original", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Sprites", "pokemonSprites"),
                    def(52, ThingCategory.POKEMON_ADDON, "Base", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(53, ThingCategory.POKEMON_ADDON_SHINY, "Shiny", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(54, ThingCategory.POKEMON_ADDON_MEGA, "Mega", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(55, ThingCategory.POKEMON_ADDON_ALOLAN, "Alolan", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(56, ThingCategory.POKEMON_ADDON_GALARIAN, "Galarian", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(57, ThingCategory.POKEMON_ADDON_HISUIAN, "Hisuian", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(58, ThingCategory.POKEMON_ADDON_PALDEAN, "Paldean", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(59, ThingCategory.POKEMON_ADDON_ORIGINAL, "Original", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(60, ThingCategory.POKEMON_FLY, "Fly", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Movement", "movement"),
                    def(61, ThingCategory.POKEMON_SURF, "Surf", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Movement", "movement"),
                    def(62, ThingCategory.POKEMON_RIDE, "Ride", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Movement", "movement"),
                    def(63, ThingCategory.POKEMON_COMBAT, "Combat", 1, true, false, "creatureLook", "browseOnly", true, false, false, "", "pokemonActions"),
                    def(64, ThingCategory.VISUAL_EFFECT, "Move Effects", 1, false, false, "effect", "browseOnly", false, false, false, "", "effects"),
                    def(65, ThingCategory.EFFECT_POKEBALL, "Poké Ball Effects", 1, false, false, "effect", "browseOnly", false, false, false, "", "effects"),
                    def(66, ThingCategory.MISSILE, "General", 1, false, false, "missile", "browseOnly", false, false, false, "", "missiles"),
                    def(67, ThingCategory.MISSILE_POKEBALL, "Poké Balls", 1, false, false, "missile", "browseOnly", false, false, false, "", "missiles"),
                    def(68, ThingCategory.POKEMON_LOOTS, "Pokemon Loots", 1, false, true, "item", "mapItem", false, true, false, "", "itemsPokemon"),
                    def(69, ThingCategory.ECONOMY, "Economy", 1, false, true, "item", "mapItem", false, true, false, "", "itemsPokemon"),
                    def(70, ThingCategory.BERRIES, "Berries", 1, false, true, "item", "mapItem", false, true, false, "", "itemsPokemon"),
                    def(71, ThingCategory.POKEMON_ITEMS, "Pokemon Items", 1, false, true, "item", "mapItem", false, true, false, "", "itemsPokemon"),
                    def(72, ThingCategory.FLOOR_BORDERS, "Floor Borders", 1, false, true, "item", "mapItem", false, true, false, "", "world"),
                    def(73, ThingCategory.STRUCTURES, "Structures", 1, false, true, "item", "mapItem", false, true, false, "", "world")
                ]);
            }
            return _pokemyth333;
        }

        private static function pokemythGroups():Vector.<CategoryDefinition>
        {
            if (!_pokemythGroups)
            {
                _pokemythGroups = Vector.<CategoryDefinition>([
                    group("itemsPokemon", "Pokémon", "item"),
                    group("evoItems", "Evo. Items", "itemsPokemon"),
                    group("heldItems", "Held Items", "itemsPokemon"),
                    group("corpses", "Pokémon Corpses", "itemsPokemon"),
                    group("pokemonIcons", "Pokémon Icons", "itemsPokemon"),
                    group("pokemonIconsAlive", "Alive", "pokemonIcons"),
                    group("pokemonIconsFainted", "Fainted", "pokemonIcons"),
                    group("world", "World", "item"),
                    group("nature", "Nature", "world"),
                    group("architecture", "Architecture", "world"),
                    group("outfits", "Outfits", ""),
                    group("pokemonFamily", "Pokémon", ""),
                    group("pokemonSprites", "Sprites", "pokemonFamily"),
                    group("pokemonAddons", "Addons", "pokemonFamily"),
                    group("pokemonActions", "Actions", "pokemonFamily"),
                    group("movement", "Movement", "pokemonActions"),
                    group("effects", "Effects", ""),
                    group("missiles", "Missiles", "")
                ]);
            }
            return _pokemythGroups;
        }

        private static function classic4():Vector.<CategoryDefinition>
        {
            if (!_classic4)
            {
                _classic4 = Vector.<CategoryDefinition>([
                    def(0, ThingCategory.ITEM, "Item", 100, false, true, "item", "mapItem", false, true, true, "", ""),
                    def(1, ThingCategory.OUTFIT, "Outfit", 1, true, false, "outfitColorized", "browseOnly", false),
                    def(2, ThingCategory.EFFECT, "Effect", 1, false, false, "effect", "browseOnly", false),
                    def(3, ThingCategory.MISSILE, "Missile", 1, false, false, "missile", "browseOnly", false)
                ]);
            }
            return _classic4;
        }

        private static function pokemythTree():Vector.<CategoryNode>
        {
            if (_pokemythTree)
                return _pokemythTree;

            pokemyth333();
            pokemythGroups();
            _pokemythNodes = new Dictionary();

            var item:CategoryNode = rootLeaf(ThingCategory.ITEM);
            var itemsPokemon:CategoryNode = groupNode("itemsPokemon");
            itemsPokemon.addChild(leaf(ThingCategory.POKEBALL));
            itemsPokemon.addChild(groupWithLeaves("evoItems", [
                ThingCategory.EVOLVE_STONE, ThingCategory.EVOLVE_STONE_SHINY, ThingCategory.MEGA_STONE
            ]));
            itemsPokemon.addChild(leaf(ThingCategory.POTION));
            itemsPokemon.addChild(groupWithLeaves("heldItems", [
                ThingCategory.HELD_X, ThingCategory.HELD_Y, ThingCategory.HELD_Z
            ]));
            itemsPokemon.addChild(leaf(ThingCategory.CONTAINER));
            itemsPokemon.addChild(groupWithLeaves("corpses", [
                ThingCategory.CORPSE_BASE, ThingCategory.CORPSE_SHINY,
                ThingCategory.CORPSE_ORIGINAL, ThingCategory.CORPSE_ALOLAN,
                ThingCategory.CORPSE_GALARIAN, ThingCategory.CORPSE_HISUIAN,
                ThingCategory.CORPSE_PALDEAN
            ]));
            var icons:CategoryNode = groupNode("pokemonIcons");
            icons.addChild(groupWithLeaves("pokemonIconsAlive", [
                ThingCategory.POKEMON_ICON_ALIVE,
                ThingCategory.POKEMON_ICON_ALIVE_SHINY, ThingCategory.POKEMON_ICON_ALIVE_MEGA,
                ThingCategory.POKEMON_ICON_ALIVE_ALOLAN, ThingCategory.POKEMON_ICON_ALIVE_GALARIAN,
                ThingCategory.POKEMON_ICON_ALIVE_HISUIAN, ThingCategory.POKEMON_ICON_ALIVE_PALDEAN,
                ThingCategory.POKEMON_ICON_ALIVE_ORIGINAL
            ]));
            icons.addChild(groupWithLeaves("pokemonIconsFainted", [
                ThingCategory.POKEMON_ICON_FAINTED,
                ThingCategory.POKEMON_ICON_FAINTED_SHINY, ThingCategory.POKEMON_ICON_FAINTED_MEGA,
                ThingCategory.POKEMON_ICON_FAINTED_ALOLAN, ThingCategory.POKEMON_ICON_FAINTED_GALARIAN,
                ThingCategory.POKEMON_ICON_FAINTED_HISUIAN, ThingCategory.POKEMON_ICON_FAINTED_PALDEAN,
                ThingCategory.POKEMON_ICON_FAINTED_ORIGINAL
            ]));
            itemsPokemon.addChild(icons);
            itemsPokemon.addChild(leaf(ThingCategory.POKEMON_LOOTS));
            itemsPokemon.addChild(leaf(ThingCategory.ECONOMY));
            itemsPokemon.addChild(leaf(ThingCategory.BERRIES));
            itemsPokemon.addChild(leaf(ThingCategory.POKEMON_ITEMS));
            item.addChild(itemsPokemon);

            var world:CategoryNode = groupNode("world");
            world.addChild(groupWithLeaves("nature", [
                ThingCategory.NATURE_VEGETATION, ThingCategory.NATURE_WATER, ThingCategory.NATURE_TERRAIN
            ]));
            world.addChild(groupWithLeaves("architecture", [
                ThingCategory.FLOOR, ThingCategory.WALL, ThingCategory.DOOR, ThingCategory.WINDOW
            ]));
            world.addChild(leaf(ThingCategory.DECORATION));
            world.addChild(leaf(ThingCategory.FOOD));
            world.addChild(leaf(ThingCategory.FLOOR_BORDERS));
            world.addChild(leaf(ThingCategory.STRUCTURES));
            item.addChild(world);

            var outfits:CategoryNode = rootGroup(ThingCategory.OUTFITS);
            outfits.addChild(leaf(ThingCategory.OUTFIT));
            outfits.addChild(leaf(ThingCategory.NPC));

            var pokemon:CategoryNode = rootGroup(ThingCategory.POKEMON_FAMILY);
            pokemon.addChild(groupWithLeaves("pokemonSprites", [
                ThingCategory.POKEMON,
                ThingCategory.POKEMON_SHINY, ThingCategory.POKEMON_MEGA,
                ThingCategory.POKEMON_ALOLAN, ThingCategory.POKEMON_GALARIAN,
                ThingCategory.POKEMON_HISUIAN, ThingCategory.POKEMON_PALDEAN,
                ThingCategory.POKEMON_ORIGINAL
            ]));
            pokemon.addChild(groupWithLeaves("pokemonAddons", [
                ThingCategory.POKEMON_ADDON,
                ThingCategory.POKEMON_ADDON_SHINY, ThingCategory.POKEMON_ADDON_MEGA,
                ThingCategory.POKEMON_ADDON_ALOLAN, ThingCategory.POKEMON_ADDON_GALARIAN,
                ThingCategory.POKEMON_ADDON_HISUIAN, ThingCategory.POKEMON_ADDON_PALDEAN,
                ThingCategory.POKEMON_ADDON_ORIGINAL
            ]));
            var actions:CategoryNode = groupNode("pokemonActions");
            actions.addChild(groupWithLeaves("movement", [
                ThingCategory.POKEMON_FLY, ThingCategory.POKEMON_SURF, ThingCategory.POKEMON_RIDE
            ]));
            actions.addChild(leaf(ThingCategory.POKEMON_COMBAT));
            pokemon.addChild(actions);

            var effects:CategoryNode = rootGroup(ThingCategory.EFFECTS);
            effects.addChild(leaf(ThingCategory.VISUAL_EFFECT));
            effects.addChild(leaf(ThingCategory.EFFECT_POKEBALL));

            var missiles:CategoryNode = rootGroup(ThingCategory.MISSILES);
            missiles.addChild(leaf(ThingCategory.MISSILE));
            missiles.addChild(leaf(ThingCategory.MISSILE_POKEBALL));

            _pokemythTree = Vector.<CategoryNode>([item, outfits, pokemon, effects, missiles]);
            return _pokemythTree;
        }

        private static function pokemythNodes():Dictionary
        {
            pokemythTree();
            return _pokemythNodes;
        }

        private static function classicTree():Vector.<CategoryNode>
        {
            if (_classicTree)
                return _classicTree;

            classic4();
            _classicNodes = new Dictionary();
            _classicTree = new Vector.<CategoryNode>();
            var list:Vector.<CategoryDefinition> = classic4();
            for (var i:uint = 0; i < list.length; i++)
            {
                var node:CategoryNode = new CategoryNode(
                    list[i].key, "", false, true, true, list[i]);
                _classicNodes[node.key] = node;
                _classicTree.push(node);
            }
            return _classicTree;
        }

        private static function classicNodes():Dictionary
        {
            classicTree();
            return _classicNodes;
        }

        private static function rootLeaf(key:String):CategoryNode
        {
            var node:CategoryNode = leaf(key);
            node.showInSidebar = true;
            node.parentKey = "";
            remember(node);
            return node;
        }

        private static function leaf(key:String):CategoryNode
        {
            var defn:CategoryDefinition = getByKey(DatProfile.POKEMYTH_333, key);
            var node:CategoryNode = new CategoryNode(
                key,
                defn ? defn.parentKey : "",
                false,
                true,
                defn ? defn.showInSidebar : false,
                defn);
            remember(node);
            return node;
        }

        private static function rootGroup(key:String):CategoryNode
        {
            var gdef:CategoryDefinition = getByKey(DatProfile.POKEMYTH_333, key);
            var node:CategoryNode = new CategoryNode(
                key, "", true, false, true, gdef);
            remember(node);
            return node;
        }

        private static function groupNode(groupKey:String):CategoryNode
        {
            var gdef:CategoryDefinition = getByKey(DatProfile.POKEMYTH_333, groupKey);
            var node:CategoryNode = new CategoryNode(
                groupKey,
                gdef ? gdef.parentKey : "",
                true,
                false,
                false,
                gdef);
            remember(node);
            return node;
        }

        private static function groupWithLeaves(groupKey:String, leafKeys:Array):CategoryNode
        {
            var gdef:CategoryDefinition = getByKey(DatProfile.POKEMYTH_333, groupKey);
            var node:CategoryNode = new CategoryNode(
                groupKey,
                gdef ? gdef.parentKey : "",
                true,
                false,
                false,
                gdef);
            remember(node);
            for (var i:uint = 0; i < leafKeys.length; i++)
                node.addChild(leaf(String(leafKeys[i])));
            return node;
        }

        private static function remember(node:CategoryNode):void
        {
            if (!_pokemythNodes)
                _pokemythNodes = new Dictionary();
            _pokemythNodes[node.key] = node;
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
            isPokemonFamily:Boolean,
            isItemFamily:Boolean = false,
            showInSidebar:Boolean = true,
            uiGroup:String = "",
            parentKey:String = ""):CategoryDefinition
        {
            return new CategoryDefinition(
                id, key, name, firstClientId, true, true, true,
                hasDirection, usesOtbClientId, renderMode, paletteType,
                isPokemonFamily, isItemFamily, showInSidebar, uiGroup, parentKey, false);
        }

        private static function group(key:String, name:String, parentKey:String):CategoryDefinition
        {
            return new CategoryDefinition(
                0xFF, key, name, 0, false, false, false,
                false, false, "none", "none",
                false, false, false, "", parentKey, true);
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
                case "pokemoncombat":
                case "pokemon_combat":
                    return ThingCategory.POKEMON_COMBAT;
                case "pokemonfamily":
                case "pokemon_family":
                    return ThingCategory.POKEMON_FAMILY;
                case "pokemonaddons":
                case "pokemon_addons":
                    return ThingCategory.POKEMON_ADDONS;
                case "pokemonmovement":
                case "pokemon_movement":
                case "pokemonfly":
                case "pokemon_fly":
                    return ThingCategory.POKEMON_FLY;
                case "pokemonsurf":
                case "pokemon_surf":
                    return ThingCategory.POKEMON_SURF;
                case "pokemonride":
                case "pokemon_ride":
                    return ThingCategory.POKEMON_RIDE;
                case "pokemonshiny":
                case "pokemon_shiny":
                    return ThingCategory.POKEMON_SHINY;
                case "pokemonmega":
                case "pokemon_mega":
                    return ThingCategory.POKEMON_MEGA;
                case "pokemonalolan":
                case "pokemon_alolan":
                    return ThingCategory.POKEMON_ALOLAN;
                case "pokemongalarian":
                case "pokemon_galarian":
                    return ThingCategory.POKEMON_GALARIAN;
                case "pokemonhisuian":
                case "pokemon_hisuian":
                    return ThingCategory.POKEMON_HISUIAN;
                case "pokemonpaldean":
                case "pokemon_paldean":
                    return ThingCategory.POKEMON_PALDEAN;
                case "pokemonoriginal":
                case "pokemon_original":
                    return ThingCategory.POKEMON_ORIGINAL;
                case "pokemonaddonshiny":
                case "pokemon_addon_shiny":
                    return ThingCategory.POKEMON_ADDON_SHINY;
                case "pokemonaddonmega":
                case "pokemon_addon_mega":
                    return ThingCategory.POKEMON_ADDON_MEGA;
                case "pokemonaddonalolan":
                case "pokemon_addon_alolan":
                    return ThingCategory.POKEMON_ADDON_ALOLAN;
                case "pokemonaddongalarian":
                case "pokemon_addon_galarian":
                    return ThingCategory.POKEMON_ADDON_GALARIAN;
                case "pokemonaddonhisuian":
                case "pokemon_addon_hisuian":
                    return ThingCategory.POKEMON_ADDON_HISUIAN;
                case "pokemonaddonpaldean":
                case "pokemon_addon_paldean":
                    return ThingCategory.POKEMON_ADDON_PALDEAN;
                case "pokemonaddonoriginal":
                case "pokemon_addon_original":
                    return ThingCategory.POKEMON_ADDON_ORIGINAL;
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
                case "corpseoriginal":
                case "corpse_original":
                    return ThingCategory.CORPSE_ORIGINAL;
                case "pokeball":
                    return ThingCategory.POKEBALL;
                case "pokemoniconalive":
                case "pokemon_icon_alive":
                    return ThingCategory.POKEMON_ICON_ALIVE;
                case "pokemoniconfainted":
                case "pokemon_icon_fainted":
                    return ThingCategory.POKEMON_ICON_FAINTED;
                case "pokemoniconaliveshiny":
                case "pokemon_icon_alive_shiny":
                    return ThingCategory.POKEMON_ICON_ALIVE_SHINY;
                case "pokemoniconalivemega":
                case "pokemon_icon_alive_mega":
                    return ThingCategory.POKEMON_ICON_ALIVE_MEGA;
                case "pokemoniconalivealolan":
                case "pokemon_icon_alive_alolan":
                    return ThingCategory.POKEMON_ICON_ALIVE_ALOLAN;
                case "pokemoniconalivegalarian":
                case "pokemon_icon_alive_galarian":
                    return ThingCategory.POKEMON_ICON_ALIVE_GALARIAN;
                case "pokemoniconalivehisuian":
                case "pokemon_icon_alive_hisuian":
                    return ThingCategory.POKEMON_ICON_ALIVE_HISUIAN;
                case "pokemoniconalivepaldean":
                case "pokemon_icon_alive_paldean":
                    return ThingCategory.POKEMON_ICON_ALIVE_PALDEAN;
                case "pokemoniconaliveoriginal":
                case "pokemon_icon_alive_original":
                    return ThingCategory.POKEMON_ICON_ALIVE_ORIGINAL;
                case "pokemoniconfaintedshiny":
                case "pokemon_icon_fainted_shiny":
                    return ThingCategory.POKEMON_ICON_FAINTED_SHINY;
                case "pokemoniconfaintedmega":
                case "pokemon_icon_fainted_mega":
                    return ThingCategory.POKEMON_ICON_FAINTED_MEGA;
                case "pokemoniconfaintedalolan":
                case "pokemon_icon_fainted_alolan":
                    return ThingCategory.POKEMON_ICON_FAINTED_ALOLAN;
                case "pokemoniconfaintedgalarian":
                case "pokemon_icon_fainted_galarian":
                    return ThingCategory.POKEMON_ICON_FAINTED_GALARIAN;
                case "pokemoniconfaintedhisuian":
                case "pokemon_icon_fainted_hisuian":
                    return ThingCategory.POKEMON_ICON_FAINTED_HISUIAN;
                case "pokemoniconfaintedpaldean":
                case "pokemon_icon_fainted_paldean":
                    return ThingCategory.POKEMON_ICON_FAINTED_PALDEAN;
                case "pokemoniconfaintedoriginal":
                case "pokemon_icon_fainted_original":
                    return ThingCategory.POKEMON_ICON_FAINTED_ORIGINAL;
                case "evolvestone":
                case "evolve_stone":
                    return ThingCategory.EVOLVE_STONE;
                case "megastone":
                case "mega_stone":
                    return ThingCategory.MEGA_STONE;
                case "corpsealolan":
                case "corpse_alolan":
                    return ThingCategory.CORPSE_ALOLAN;
                case "corpsegalarian":
                case "corpse_galarian":
                    return ThingCategory.CORPSE_GALARIAN;
                case "corpsehisuian":
                case "corpse_hisuian":
                    return ThingCategory.CORPSE_HISUIAN;
                case "corpsepaldean":
                case "corpse_paldean":
                    return ThingCategory.CORPSE_PALDEAN;
                case "evolvestoneshiny":
                case "evolve_stone_shiny":
                    return ThingCategory.EVOLVE_STONE_SHINY;
                case "naturevegetation":
                case "nature_vegetation":
                    return ThingCategory.NATURE_VEGETATION;
                case "naturewater":
                case "nature_water":
                    return ThingCategory.NATURE_WATER;
                case "natureterrain":
                case "nature_terrain":
                    return ThingCategory.NATURE_TERRAIN;
                case "floor":
                    return ThingCategory.FLOOR;
                case "wall":
                    return ThingCategory.WALL;
                case "door":
                    return ThingCategory.DOOR;
                case "window":
                    return ThingCategory.WINDOW;
                case "decoration":
                    return ThingCategory.DECORATION;
                case "container":
                    return ThingCategory.CONTAINER;
                case "food":
                    return ThingCategory.FOOD;
                case "potion":
                    return ThingCategory.POTION;
                case "held":
                    return ThingCategory.HELD_X;
                case "heldx":
                case "held_x":
                    return ThingCategory.HELD_X;
                case "heldy":
                case "held_y":
                    return ThingCategory.HELD_Y;
                case "heldz":
                case "held_z":
                    return ThingCategory.HELD_Z;
                case "pokemonloots":
                case "pokemon_loots":
                    return ThingCategory.POKEMON_LOOTS;
                case "economy":
                    return ThingCategory.ECONOMY;
                case "berries":
                    return ThingCategory.BERRIES;
                case "pokemonitems":
                case "pokemon_items":
                    return ThingCategory.POKEMON_ITEMS;
                case "floorborders":
                case "floor_borders":
                    return ThingCategory.FLOOR_BORDERS;
                case "structures":
                    return ThingCategory.STRUCTURES;
                case "effectpokeball":
                case "effect_pokeball":
                    return ThingCategory.EFFECT_POKEBALL;
                case "missilemove":
                case "missile_move":
                    return ThingCategory.MISSILE;
                case "missilepokeball":
                case "missile_pokeball":
                    return ThingCategory.MISSILE_POKEBALL;
                case "corpses":
                    return "corpses";
                case "pokemonicons":
                case "pokemon_icons":
                    return "pokemonIcons";
                case "pokemoniconsalive":
                case "pokemon_icons_alive":
                    return ThingCategory.POKEMON_ICONS_ALIVE;
                case "pokemoniconsfainted":
                case "pokemon_icons_fainted":
                    return ThingCategory.POKEMON_ICONS_FAINTED;
                case "evostones":
                case "evo_stones":
                case "evoitems":
                case "evo_items":
                    return "evoItems";
                case "helditems":
                case "held_items":
                    return "heldItems";
                case "itemspokemon":
                case "items_pokemon":
                    return "itemsPokemon";
                case "world":
                    return "world";
                case "architecture":
                    return "architecture";
                case "outfits":
                    return ThingCategory.OUTFITS;
                case "effects":
                    return ThingCategory.EFFECTS;
                case "missiles":
                    return ThingCategory.MISSILES;
                case "pokemonsprites":
                case "pokemon_sprites":
                    return ThingCategory.POKEMON_SPRITES;
                case "pokemonactions":
                case "pokemon_actions":
                    return "pokemonActions";
                case "movement":
                    return "movement";
                case "nature":
                    return "nature";
                case "walls":
                    return "architecture";
            }
            return value;
        }
    }
}
