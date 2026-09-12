/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Native ITEMS subcategory tree (PokeMyth 333 registry).
*  Labels come from CategoryRegistry + locale (strings.properties).
*/

package otlib.things
{
    import mx.resources.ResourceManager;

    public final class ItemSubCategory
    {
        /** Open-list height for the ITEMS subcategory DropDownList (all rows visible). */
        public static const DROPDOWN_MAX_HEIGHT:Number = 320;

        /** ASCII prefix for grouped leaves. Shown in the list and the closed button. */
        private static const LEAF_INDENT:String = "- ";

        public function ItemSubCategory()
        {
        }

        /**
         * Dropdown rows: selectable leaves/Items plus disabled group headers.
         * countOf(key:String):uint
         *
         * Grouped leaves use short names (Base, not Corpses / Base) under a
         * disabled group header. moveMenuData() keeps the full locale names.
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

                var grouped:Boolean = group.length > 0;
                var leafLabel:String = dropdownLeafLabel(key, def, grouped);
                if (grouped)
                    leafLabel = LEAF_INDENT + leafLabel;
                items.push(row(leafLabel, key, true, uint(countOf(key))));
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

        /**
         * Raise the Spark DropDownList popup so every subcategory row can show.
         * Uses the skin's dropDown List only — no custom popup or renderer.
         */
        public static function applyOpenListHeight(dropDownList:*):void
        {
            if (!dropDownList || !dropDownList.dropDown)
                return;
            dropDownList.dropDown.maxHeight = DROPDOWN_MAX_HEIGHT;
            dropDownList.dropDown.invalidateSize();
        }

        private static function dropdownLeafLabel(key:String, def:CategoryDefinition, grouped:Boolean):String
        {
            if (grouped)
            {
                var shortLabel:String = localeOrNull(key + "Short");
                if (shortLabel)
                    return shortLabel;

                var full:String = localeOrNull(key);
                if (full)
                {
                    var sep:int = full.lastIndexOf(" / ");
                    if (sep >= 0)
                    {
                        var derived:String = full.substring(sep + 3);
                        if (derived.length > 0)
                            return derived;
                    }
                }

                if (def && def.name)
                    return def.name;
            }

            var label:String = locale(key);
            if (!label || label == key)
                label = def && def.name ? def.name : key;
            return label;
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

        private static function localeOrNull(key:String):String
        {
            var tr:String = ResourceManager.getInstance().getString("strings", key);
            if (!tr || tr == key)
                return null;
            return tr;
        }

        private static function groupLocale(uiGroup:String):String
        {
            var key:String = "itemFamilyGroup" + uiGroup.replace(/ /g, "");
            var tr:String = ResourceManager.getInstance().getString("strings", key);
            return tr ? tr : uiGroup;
        }
    }
}
