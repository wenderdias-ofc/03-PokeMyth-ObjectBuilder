/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Native category table for PokeMyth 3.33. CLASSIC_4 is import-only.
*  Lua/OTB keys are camelCase (corpseBase). UI labels come from locale.
*  Hierarchy is first-class CategoryNode (groups are not DAT sections).
*  Wire order of DAT sections 0–64 is fixed — do not reorder/renumber.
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

        /**
         * Resolve profile from client version value (same rules as getCategoriesForVersion).
         */
        public static function forVersion(versionValue:uint):Vector.<CategoryDefinition>
        {
            return forProfile(profileForVersion(versionValue));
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
         * DAT sections stored in the extra-section dictionary (wire id >= 8).
         * Not a dedicated items/outfits/npc/pokemon/effect/missile map.
         */
        public static function extraSectionKeys(profile:String):Vector.<String>
        {
            var list:Vector.<CategoryDefinition> = forProfile(profile);
            var keys:Vector.<String> = new Vector.<String>();
            for (var i:uint = 0; i < list.length; i++)
            {
                if (list[i].isDatSection && list[i].id >= 8)
                    keys.push(list[i].key);
            }
            return keys;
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
                    // Wire ids 0–35 — do not reorder/renumber. Tree UI order may differ.
                    def(0, ThingCategory.ITEM, "All", 100, false, true, "item", "mapItem", false, true, true, "", ""),
                    def(1, ThingCategory.OUTFIT, "Trainers", 1, true, false, "outfitColorized", "browseOnly", false, false, true, "", ""),
                    def(2, ThingCategory.NPC, "NPCs", 1, true, false, "creatureLook", "creatureNpc", false, false, false, "", "outfit"),
                    def(3, ThingCategory.POKEMON, "Base", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Pokémon", "pokemonOutfits"),
                    def(4, ThingCategory.POKEMON_ADDON, "Base", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(5, ThingCategory.POKEMON_ABILITY, "Combat", 1, true, false, "creatureLook", "browseOnly", true, false, false, "", "pokemonFamily"),
                    def(6, ThingCategory.VISUAL_EFFECT, "Move FX", 1, false, false, "effect", "browseOnly", false, false, true, "", ""),
                    def(7, ThingCategory.MISSILE, "Legacy", 1, false, false, "missile", "browseOnly", false, false, true, "", ""),
                    def(8, ThingCategory.CORPSE_BASE, "Base", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(9, ThingCategory.CORPSE_SHINY, "Shiny", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(10, ThingCategory.CORPSE_ORIGINAL, "Original", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(11, ThingCategory.POKEBALL, "Pokeballs", 1, false, true, "item", "mapItem", false, true, false, "", "item"),
                    def(12, ThingCategory.POKEMON_ICON_ALIVE, "Base", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(13, ThingCategory.POKEMON_ICON_FAINTED, "Base", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(14, ThingCategory.EVOLVE_STONE, "Base Stone", 1, false, true, "item", "mapItem", false, true, false, "EvoStones", "evoStones"),
                    def(15, ThingCategory.MEGA_STONE, "Mega Stone", 1, false, true, "item", "mapItem", false, true, false, "EvoStones", "evoStones"),
                    def(16, ThingCategory.CORPSE_ALOLAN, "Alolan", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(17, ThingCategory.CORPSE_GALARIAN, "Galarian", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(18, ThingCategory.CORPSE_HISUIAN, "Hisuian", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(19, ThingCategory.CORPSE_PALDEAN, "Paldean", 1, false, true, "item", "mapItem", false, true, false, "Corpses", "corpses"),
                    def(20, ThingCategory.EVOLVE_STONE_SHINY, "Shiny Stone", 1, false, true, "item", "mapItem", false, true, false, "EvoStones", "evoStones"),
                    def(21, ThingCategory.NATURE_VEGETATION, "Vegetation", 1, false, true, "item", "mapItem", false, true, false, "Nature", "nature"),
                    def(22, ThingCategory.NATURE_WATER, "Water", 1, false, true, "item", "mapItem", false, true, false, "Nature", "nature"),
                    def(23, ThingCategory.NATURE_TERRAIN, "Terrain", 1, false, true, "item", "mapItem", false, true, false, "Nature", "nature"),
                    def(24, ThingCategory.FLOOR, "Floor", 1, false, true, "item", "mapItem", false, true, false, "Walls", "walls"),
                    def(25, ThingCategory.WALL, "Wall", 1, false, true, "item", "mapItem", false, true, false, "Walls", "walls"),
                    def(26, ThingCategory.DOOR, "Door", 1, false, true, "item", "mapItem", false, true, false, "Walls", "walls"),
                    def(27, ThingCategory.WINDOW, "Window", 1, false, true, "item", "mapItem", false, true, false, "Walls", "walls"),
                    def(28, ThingCategory.DECORATION, "Decoration", 1, false, true, "item", "mapItem", false, true, false, "", "item"),
                    def(29, ThingCategory.CONTAINER, "Container", 1, false, true, "item", "mapItem", false, true, false, "", "item"),
                    def(30, ThingCategory.FOOD, "Food", 1, false, true, "item", "mapItem", false, true, false, "", "item"),
                    def(31, ThingCategory.POTION, "Potion", 1, false, true, "item", "mapItem", false, true, false, "", "item"),
                    def(32, ThingCategory.HELD, "Held", 1, false, true, "item", "mapItem", false, true, false, "", "item"),
                    def(33, ThingCategory.EFFECT_POKEBALL, "Pokéball FX", 1, false, false, "effect", "browseOnly", false, false, false, "", "visualEffect"),
                    def(34, ThingCategory.MISSILE_MOVE, "Move", 1, false, false, "missile", "browseOnly", false, false, false, "", "missile"),
                    def(35, ThingCategory.MISSILE_POKEBALL, "Pokeball", 1, false, false, "missile", "browseOnly", false, false, false, "", "missile"),
                    def(36, ThingCategory.POKEMON_SHINY, "Shiny", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Pokémon", "pokemonOutfits"),
                    def(37, ThingCategory.POKEMON_MEGA, "Mega", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Pokémon", "pokemonOutfits"),
                    def(38, ThingCategory.POKEMON_ALOLAN, "Alolan", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Pokémon", "pokemonOutfits"),
                    def(39, ThingCategory.POKEMON_GALARIAN, "Galarian", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Pokémon", "pokemonOutfits"),
                    def(40, ThingCategory.POKEMON_HISUIAN, "Hisuian", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Pokémon", "pokemonOutfits"),
                    def(41, ThingCategory.POKEMON_PALDEAN, "Paldean", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Pokémon", "pokemonOutfits"),
                    def(42, ThingCategory.POKEMON_ORIGINAL, "Original", 1, true, false, "creatureLook", "creaturePokemon", true, false, false, "Pokémon", "pokemonOutfits"),
                    def(43, ThingCategory.POKEMON_ADDON_SHINY, "Shiny", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(44, ThingCategory.POKEMON_ADDON_MEGA, "Mega", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(45, ThingCategory.POKEMON_ADDON_ALOLAN, "Alolan", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(46, ThingCategory.POKEMON_ADDON_GALARIAN, "Galarian", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(47, ThingCategory.POKEMON_ADDON_HISUIAN, "Hisuian", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(48, ThingCategory.POKEMON_ADDON_PALDEAN, "Paldean", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(49, ThingCategory.POKEMON_ADDON_ORIGINAL, "Original", 1, true, false, "creatureLook", "browseOnly", true, false, false, "Addons", "pokemonAddons"),
                    def(50, ThingCategory.POKEMON_MOVEMENT, "Movement", 1, true, false, "creatureLook", "browseOnly", true, false, false, "", "pokemonFamily"),
                    def(51, ThingCategory.POKEMON_ICON_ALIVE_SHINY, "Shiny", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(52, ThingCategory.POKEMON_ICON_ALIVE_MEGA, "Mega", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(53, ThingCategory.POKEMON_ICON_ALIVE_ALOLAN, "Alolan", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(54, ThingCategory.POKEMON_ICON_ALIVE_GALARIAN, "Galarian", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(55, ThingCategory.POKEMON_ICON_ALIVE_HISUIAN, "Hisuian", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(56, ThingCategory.POKEMON_ICON_ALIVE_PALDEAN, "Paldean", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(57, ThingCategory.POKEMON_ICON_ALIVE_ORIGINAL, "Original", 1, false, true, "item", "mapItem", false, true, false, "Alive", "pokemonIconsAlive"),
                    def(58, ThingCategory.POKEMON_ICON_FAINTED_SHINY, "Shiny", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(59, ThingCategory.POKEMON_ICON_FAINTED_MEGA, "Mega", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(60, ThingCategory.POKEMON_ICON_FAINTED_ALOLAN, "Alolan", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(61, ThingCategory.POKEMON_ICON_FAINTED_GALARIAN, "Galarian", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(62, ThingCategory.POKEMON_ICON_FAINTED_HISUIAN, "Hisuian", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(63, ThingCategory.POKEMON_ICON_FAINTED_PALDEAN, "Paldean", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted"),
                    def(64, ThingCategory.POKEMON_ICON_FAINTED_ORIGINAL, "Original", 1, false, true, "item", "mapItem", false, true, false, "Fainted", "pokemonIconsFainted")
                ]);
            }
            return _pokemyth333;
        }

        private static function pokemythGroups():Vector.<CategoryDefinition>
        {
            if (!_pokemythGroups)
            {
                _pokemythGroups = Vector.<CategoryDefinition>([
                    group("corpses", "Corpses", "item"),
                    group("pokemonIcons", "Pokémon Icons", "item"),
                    group("pokemonIconsAlive", "Alive", "pokemonIcons"),
                    group("pokemonIconsFainted", "Fainted", "pokemonIcons"),
                    group("evoStones", "Evo. Stones", "item"),
                    group("nature", "Nature", "item"),
                    group("walls", "Walls", "item"),
                    group("pokemonFamily", "Pokémon", ""),
                    group("pokemonOutfits", "Pokémon", "pokemonFamily"),
                    group("pokemonAddons", "Addons", "pokemonFamily")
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
            item.addChild(groupWithLeaves("corpses", [
                ThingCategory.CORPSE_BASE, ThingCategory.CORPSE_SHINY,
                ThingCategory.CORPSE_ALOLAN, ThingCategory.CORPSE_GALARIAN,
                ThingCategory.CORPSE_HISUIAN, ThingCategory.CORPSE_PALDEAN,
                ThingCategory.CORPSE_ORIGINAL
            ]));
            item.addChild(leaf(ThingCategory.POKEBALL));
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
            item.addChild(icons);
            item.addChild(groupWithLeaves("evoStones", [
                ThingCategory.EVOLVE_STONE, ThingCategory.EVOLVE_STONE_SHINY, ThingCategory.MEGA_STONE
            ]));
            item.addChild(groupWithLeaves("nature", [
                ThingCategory.NATURE_VEGETATION, ThingCategory.NATURE_WATER, ThingCategory.NATURE_TERRAIN
            ]));
            item.addChild(groupWithLeaves("walls", [
                ThingCategory.FLOOR, ThingCategory.WALL, ThingCategory.DOOR, ThingCategory.WINDOW
            ]));
            item.addChild(leaf(ThingCategory.DECORATION));
            item.addChild(leaf(ThingCategory.CONTAINER));
            item.addChild(leaf(ThingCategory.FOOD));
            item.addChild(leaf(ThingCategory.POTION));
            item.addChild(leaf(ThingCategory.HELD));

            var outfit:CategoryNode = rootLeaf(ThingCategory.OUTFIT);
            outfit.addChild(leaf(ThingCategory.NPC));

            var pokemon:CategoryNode = rootGroup(ThingCategory.POKEMON_FAMILY);
            pokemon.addChild(groupWithLeaves("pokemonOutfits", [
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
            pokemon.addChild(leaf(ThingCategory.POKEMON_MOVEMENT));
            pokemon.addChild(leaf(ThingCategory.POKEMON_ABILITY));

            var effect:CategoryNode = rootLeaf(ThingCategory.VISUAL_EFFECT);
            effect.addChild(leaf(ThingCategory.EFFECT_POKEBALL));

            var missile:CategoryNode = rootLeaf(ThingCategory.MISSILE);
            missile.addChild(leaf(ThingCategory.MISSILE_MOVE));
            missile.addChild(leaf(ThingCategory.MISSILE_POKEBALL));

            _pokemythTree = Vector.<CategoryNode>([item, outfit, pokemon, effect, missile]);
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
                    return ThingCategory.POKEMON_ABILITY;
                case "pokemonfamily":
                case "pokemon_family":
                    return ThingCategory.POKEMON_FAMILY;
                case "pokemonoutfits":
                case "pokemon_outfits":
                    return ThingCategory.POKEMON_OUTFITS;
                case "pokemonaddons":
                case "pokemon_addons":
                    return ThingCategory.POKEMON_ADDONS;
                case "pokemonmovement":
                case "pokemon_movement":
                    return ThingCategory.POKEMON_MOVEMENT;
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
                    return ThingCategory.HELD;
                case "effectpokeball":
                case "effect_pokeball":
                    return ThingCategory.EFFECT_POKEBALL;
                case "missilemove":
                case "missile_move":
                    return ThingCategory.MISSILE_MOVE;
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
                    return "evoStones";
                case "nature":
                    return "nature";
                case "walls":
                    return "walls";
            }
            return value;
        }
    }
}
