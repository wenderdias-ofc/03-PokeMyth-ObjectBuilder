/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Native ITEMS subcategory tree (PokeMyth 333 registry).
*  Labels come from CategoryRegistry + locale (strings.properties).
*  Each selectable row is a first-class DAT section with its own client ID space.
*/

package otlib.things
{
    import mx.resources.ResourceManager;

    public final class ItemSubCategory
    {
        public static const KIND_HEADER:String = "header";
        public static const KIND_LEAF:String = "leaf";
        public static const KIND_SEPARATOR:String = "separator";

        public function ItemSubCategory()
        {
        }

        /**
         * Picker rows: first-class leaves (including Items) plus disabled group headers.
         * countOf(key:String):uint — pass null to omit counts (OTB editor, etc.).
         */
        public static function dropdownData(countOf:Function):Array
        {
            var items:Array = [];
            items.push(leafRow(ThingCategory.ITEM, locale("items"), "", countOf));

            var leaves:Vector.<String> = CategoryRegistry.itemFamilyLeafKeys(DatProfile.POKEMYTH_333);
            var lastGroup:String = "";
            for (var i:uint = 0; i < leaves.length; i++)
            {
                var key:String = leaves[i];
                var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, key);
                if (!def)
                    continue;

                var group:String = def.uiGroup ? def.uiGroup : "";
                var groupLabel:String = group.length > 0 ? groupLocale(group) : "";
                if (group.length > 0 && group != lastGroup)
                {
                    items.push(headerRow(groupLabel, keysInGroup(leaves, group), countOf));
                    lastGroup = group;
                }
                else if (group.length == 0 && lastGroup.length > 0)
                {
                    items.push(separatorRow());
                    lastGroup = "";
                }

                items.push(leafRow(key, shortName(key), groupLabel, countOf));
            }

            return items;
        }

        /**
         * Context-menu rows: disabled group headers + short first-class leaf names.
         */
        public static function moveMenuData():Array
        {
            var items:Array = [];
            items.push({
                kind: KIND_LEAF,
                enabled: true,
                label: locale("items"),
                data: ThingCategory.ITEM
            });

            var leaves:Vector.<String> = CategoryRegistry.itemFamilyLeafKeys(DatProfile.POKEMYTH_333);
            var lastGroup:String = "";
            for (var i:uint = 0; i < leaves.length; i++)
            {
                var key:String = leaves[i];
                var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, key);
                if (!def)
                    continue;

                var group:String = def.uiGroup ? def.uiGroup : "";
                if (group.length > 0 && group != lastGroup)
                {
                    items.push({
                        kind: KIND_HEADER,
                        enabled: false,
                        label: groupLocale(group),
                        data: null
                    });
                    lastGroup = group;
                }
                else if (group.length == 0 && lastGroup.length > 0)
                {
                    items.push(separatorRow());
                    lastGroup = "";
                }

                items.push({
                    kind: KIND_LEAF,
                    enabled: true,
                    label: shortName(key),
                    data: key
                });
            }
            return items;
        }

        /**
         * UI label for any category key.
         * Item-family leaves use "Group · Leaf" when qualified (own DAT section).
         */
        public static function displayLabel(key:String, qualified:Boolean = true):String
        {
            if (!key || key.length == 0)
                return "";

            var title:String;
            if (key == ThingCategory.ITEM)
                title = locale("item");
            else
                title = shortName(key);

            if (!qualified)
                return title;

            var group:String = groupNameForKey(key);
            if (group && group.length > 0)
                return group + " · " + title;
            return title;
        }

        public static function shortName(key:String, fallback:String = null):String
        {
            var tr:String = locale(key);
            if (tr && tr != key)
                return tr;

            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, key);
            if (def && def.name)
                return def.name;
            return fallback ? fallback : key;
        }

        public static function groupNameForKey(key:String):String
        {
            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, key);
            if (!def || !def.uiGroup || def.uiGroup.length == 0)
                return "";
            return groupLocale(def.uiGroup);
        }

        private static function leafRow(key:String, title:String, group:String, countOf:Function):Object
        {
            var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, key);
            var firstId:uint = def ? def.firstClientId : ThingCategory.getMinId(key);
            var sectionId:int = def ? int(def.id) : -1;
            var hasCount:Boolean = countOf != null;
            var count:uint = hasCount ? uint(countOf(key)) : 0;
            var grouped:Boolean = group && group.length > 0;
            var qualified:String = grouped ? (group + " · " + title) : title;
            var idHint:String = localeArgs("itemFamilyIdsFrom", [firstId]);
            var sectionHint:String = sectionId >= 0 ? localeArgs("itemFamilySection", [sectionId]) : "";
            var closed:String = qualified;
            if (hasCount)
                closed += "   " + String(count);
            if (idHint && idHint.length > 0)
                closed += "   " + idHint;

            return {
                kind: KIND_LEAF,
                enabled: true,
                data: key,
                title: title,
                group: grouped ? group : "",
                grouped: grouped,
                label: qualified,
                closedLabel: closed,
                count: count,
                hasCount: hasCount,
                firstId: firstId,
                sectionId: sectionId,
                idHint: idHint,
                sectionHint: sectionHint
            };
        }

        private static function headerRow(label:String, keys:Array, countOf:Function):Object
        {
            var hasCount:Boolean = countOf != null;
            return {
                kind: KIND_HEADER,
                enabled: false,
                data: null,
                title: label,
                group: label,
                grouped: false,
                label: label,
                closedLabel: label,
                count: hasCount ? sumCounts(countOf, keys) : 0,
                hasCount: hasCount,
                firstId: 0,
                sectionId: -1,
                idHint: "",
                sectionHint: ""
            };
        }

        private static function separatorRow():Object
        {
            return {
                kind: KIND_SEPARATOR,
                enabled: false,
                data: null,
                title: "",
                group: "",
                grouped: false,
                label: "",
                closedLabel: "",
                count: 0,
                hasCount: false,
                firstId: 0,
                sectionId: -1,
                idHint: "",
                sectionHint: ""
            };
        }

        private static function keysInGroup(leaves:Vector.<String>, group:String):Array
        {
            var keys:Array = [];
            for (var i:uint = 0; i < leaves.length; i++)
            {
                var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, leaves[i]);
                if (def && def.uiGroup == group)
                    keys.push(leaves[i]);
            }
            return keys;
        }

        private static function sumCounts(countOf:Function, keys:Array):uint
        {
            var total:uint = 0;
            for (var i:int = 0; i < keys.length; i++)
                total += uint(countOf(String(keys[i])));
            return total;
        }

        private static function locale(key:String):String
        {
            var tr:String = ResourceManager.getInstance().getString("strings", key);
            return tr ? tr : key;
        }

        private static function localeArgs(key:String, args:Array):String
        {
            var tr:String = ResourceManager.getInstance().getString("strings", key, args);
            return tr ? tr : key;
        }

        private static function groupLocale(uiGroup:String):String
        {
            var key:String = "itemFamilyGroup" + uiGroup.replace(/ /g, "");
            var tr:String = ResourceManager.getInstance().getString("strings", key);
            return tr ? tr : uiGroup;
        }
    }
}
