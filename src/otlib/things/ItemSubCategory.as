/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Fixed ITEMS subcategory tree for the ObjectBuilder dropdown.
*  Labels come from CategoryRegistry + locale (strings.properties).
*/

package otlib.things
{
    import mx.resources.ResourceManager;

    public final class ItemSubCategory
    {
        public function ItemSubCategory()
        {
        }

        /**
         * Dropdown rows: selectable leaves/Items plus disabled group headers.
         * countOf(key:String):uint
         */
        public static function dropdownData(countOf:Function):Array
        {
            var items:Array = [];
            items.push(row(locale("items"), ThingCategory.ITEM, true, uint(countOf(ThingCategory.ITEM))));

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
                    var groupKeys:Array = keysInGroup(leaves, group);
                    items.push(header(groupLocale(group), sumCounts(countOf, groupKeys)));
                    lastGroup = group;
                }

                var leafLabel:String = locale(key);
                if (!leafLabel || leafLabel == key)
                    leafLabel = def.name;
                var indent:String = group.length > 0 ? "  " : "";
                items.push(row(indent + leafLabel, key, true, uint(countOf(key))));
            }

            return items;
        }

        public static function moveMenuData():Array
        {
            var items:Array = [{label: locale("items"), data: ThingCategory.ITEM}];
            var leaves:Vector.<String> = CategoryRegistry.itemFamilyLeafKeys(DatProfile.POKEMYTH_333);
            for (var i:uint = 0; i < leaves.length; i++)
            {
                var key:String = leaves[i];
                var label:String = locale(key);
                if (!label || label == key)
                {
                    var def:CategoryDefinition = CategoryRegistry.getByKey(DatProfile.POKEMYTH_333, key);
                    label = def ? def.name : key;
                }
                items.push({label: label, data: key});
            }
            return items;
        }

        public static function editorFilterData():Array
        {
            var items:Array = [{label: locale("subCategoryAll"), data: ""}];
            var rows:Array = dropdownData(function(key:String):uint { return 0; });
            for (var i:int = 0; i < rows.length; i++)
            {
                if (rows[i].enabled)
                    items.push({label: String(rows[i].label).replace(/^\s+/, ""), data: rows[i].data});
            }
            return items;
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

        private static function row(label:String, data:String, enabled:Boolean, count:uint):Object
        {
            return {label: label + " (" + count + ")", data: data, enabled: enabled};
        }

        private static function header(label:String, count:uint):Object
        {
            return {label: label + " (" + count + ")", data: null, enabled: false};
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

        private static function groupLocale(uiGroup:String):String
        {
            var key:String = "itemFamilyGroup" + uiGroup.replace(/ /g, "");
            var tr:String = ResourceManager.getInstance().getString("strings", key);
            return tr ? tr : uiGroup;
        }
    }
}
