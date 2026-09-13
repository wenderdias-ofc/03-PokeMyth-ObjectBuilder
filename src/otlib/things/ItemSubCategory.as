/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Spark DropDownList rows for a CategoryNode subtree (PokeMyth 333).
*  Disabled group headers + short leaf labels. Do not use a custom Spark List.
*/

package otlib.things
{
    import mx.resources.ResourceManager;

    public final class ItemSubCategory
    {
        /** Open-list height for the subcategory DropDownList. */
        public static const DROPDOWN_MAX_HEIGHT:Number = 520;

        /** ASCII prefix for grouped leaves. Shown in the list and the closed button. */
        private static const LEAF_INDENT:String = "- ";

        public function ItemSubCategory()
        {
        }

        /**
         * Dropdown rows for the selected sidebar root's CategoryNode subtree.
         * countOf(key:String):uint
         *
         * Grouped leaves use short names (Base, not Corpses / Base) under a
         * disabled group header. moveMenuData() is a CategoryNode tree for the
         * current sidebar root.
         */
        public static function dropdownData(countOf:Function, rootKey:String = null, profile:String = null):Array
        {
            if (!profile || profile.length == 0)
                profile = DatProfile.POKEMYTH_333;
            if (!rootKey || rootKey.length == 0)
                rootKey = ThingCategory.ITEM;

            var root:CategoryNode = CategoryRegistry.nodeByKey(profile, CategoryRegistry.sidebarRootKey(profile, rootKey));
            if (!root)
                return [row(locale("items"), ThingCategory.ITEM, true, uint(countOf(ThingCategory.ITEM)))];

            var items:Array = [];
            if (root.isDatSection)
            {
                items.push(row(
                    dropdownLeafLabel(root.key, root.definition, false),
                    root.key,
                    true,
                    uint(countOf(root.key))));
            }

            if (!root.children)
                return items;

            for (var i:uint = 0; i < root.children.length; i++)
            {
                var child:CategoryNode = root.children[i];
                if (child.isGroup)
                {
                    var groupKeys:Array = datChildKeys(child);
                    items.push(header(groupLocale(child.key), sumCounts(countOf, groupKeys)));
                    for (var j:uint = 0; j < child.children.length; j++)
                    {
                        var leaf:CategoryNode = child.children[j];
                        if (!leaf.isDatSection)
                            continue;
                        items.push(row(
                            LEAF_INDENT + dropdownLeafLabel(leaf.key, leaf.definition, true),
                            leaf.key,
                            true,
                            uint(countOf(leaf.key))));
                    }
                }
                else if (child.isDatSection)
                {
                    items.push(row(
                        dropdownLeafLabel(child.key, child.definition, false),
                        child.key,
                        true,
                        uint(countOf(child.key))));
                }
            }

            return items;
        }

        /**
         * NativeMenu tree for Move to Subcategory, scoped to the current sidebar root.
         * Group nodes use children[]; leaves have data = category key.
         */
        public static function moveMenuData(rootKey:String = null, profile:String = null):Array
        {
            if (!profile || profile.length == 0)
                profile = DatProfile.POKEMYTH_333;
            if (!rootKey || rootKey.length == 0)
                rootKey = ThingCategory.ITEM;

            var root:CategoryNode = CategoryRegistry.nodeByKey(profile, CategoryRegistry.sidebarRootKey(profile, rootKey));
            if (!root)
                return [{label: ThingCategory.breadcrumb(ThingCategory.ITEM), data: ThingCategory.ITEM}];

            var items:Array = [];
            if (root.isDatSection)
                items.push({label: moveLeafLabel(root.key, root.definition, false), data: root.key});

            if (!root.children)
                return items;

            for (var i:uint = 0; i < root.children.length; i++)
            {
                var child:CategoryNode = root.children[i];
                if (child.isGroup)
                {
                    var kids:Array = [];
                    for (var j:uint = 0; j < child.children.length; j++)
                    {
                        var leaf:CategoryNode = child.children[j];
                        if (!leaf.isDatSection)
                            continue;
                        kids.push({
                            label: moveLeafLabel(leaf.key, leaf.definition, true),
                            data: leaf.key
                        });
                    }
                    items.push({label: groupLocale(child.key), children: kids});
                }
                else if (child.isDatSection)
                {
                    items.push({
                        label: moveLeafLabel(child.key, child.definition, false),
                        data: child.key
                    });
                }
            }
            return items;
        }

        /**
         * Spark DropDownList rows for Item Editor datCategory (Items tree, no counts).
         */
        public static function datCategoryData(profile:String = null):Array
        {
            if (!profile || profile.length == 0)
                profile = DatProfile.POKEMYTH_333;

            var root:CategoryNode = CategoryRegistry.nodeByKey(profile, ThingCategory.ITEM);
            if (!root)
                return [{label: ThingCategory.breadcrumb(ThingCategory.ITEM), data: ThingCategory.ITEM, enabled: true}];

            var items:Array = [];
            if (root.isDatSection)
            {
                items.push({
                    label: dropdownLeafLabel(root.key, root.definition, false),
                    data: root.key,
                    enabled: true
                });
            }

            if (!root.children)
                return items;

            for (var i:uint = 0; i < root.children.length; i++)
            {
                var child:CategoryNode = root.children[i];
                if (child.isGroup)
                {
                    items.push({label: groupLocale(child.key), data: null, enabled: false});
                    for (var j:uint = 0; j < child.children.length; j++)
                    {
                        var leaf:CategoryNode = child.children[j];
                        if (!leaf.isDatSection)
                            continue;
                        items.push({
                            label: LEAF_INDENT + dropdownLeafLabel(leaf.key, leaf.definition, true),
                            data: leaf.key,
                            enabled: true
                        });
                    }
                }
                else if (child.isDatSection)
                {
                    items.push({
                        label: dropdownLeafLabel(child.key, child.definition, false),
                        data: child.key,
                        enabled: true
                    });
                }
            }
            return items;
        }

        private static function moveLeafLabel(key:String, def:CategoryDefinition, grouped:Boolean):String
        {
            if (grouped)
                return dropdownLeafLabel(key, def, true);
            if (key == ThingCategory.ITEM)
                return locale("itemShort") || "All";
            if (key == ThingCategory.OUTFIT)
                return locale("outfitShort") || "Skins";
            return dropdownLeafLabel(key, def, false);
        }

        /**
         * Raise the Spark DropDownList popup so subcategory rows can show.
         * Uses the skin's dropDown List only — no custom popup or renderer.
         */
        public static function applyOpenListHeight(dropDownList:*):void
        {
            if (!dropDownList || !dropDownList.dropDown)
                return;
            dropDownList.dropDown.maxHeight = DROPDOWN_MAX_HEIGHT;
            dropDownList.dropDown.invalidateSize();
        }

        private static function datChildKeys(group:CategoryNode):Array
        {
            var keys:Array = [];
            if (!group || !group.children)
                return keys;
            for (var i:uint = 0; i < group.children.length; i++)
            {
                if (group.children[i].isDatSection)
                    keys.push(group.children[i].key);
            }
            return keys;
        }

        private static function dropdownLeafLabel(key:String, def:CategoryDefinition, grouped:Boolean):String
        {
            var shortLabel:String = localeOrNull(key + "Short");
            if (shortLabel)
                return shortLabel;

            if (grouped)
            {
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

        private static function groupLocale(groupKey:String):String
        {
            if (!groupKey)
                return "";
            var key:String = "itemFamilyGroup" + groupKey.charAt(0).toUpperCase() + groupKey.substring(1);
            var tr:String = ResourceManager.getInstance().getString("strings", key);
            if (tr && tr != key)
                return tr;

            var spaced:String = "itemFamilyGroup" + groupKey.replace(/ /g, "");
            tr = ResourceManager.getInstance().getString("strings", spaced);
            return tr ? tr : groupKey;
        }
    }
}
