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
        public static function dropdownData(countOf:Function, rootKey:String = null, profile:String = null, query:String = null):Array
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

            appendDropdownChildren(items, root, countOf, 0);
            return filterDropdown(items, query);
        }

        private static function filterDropdown(items:Array, query:String):Array
        {
            if (!query || query.length == 0)
                return items;
            var q:String = query.toLowerCase();
            var out:Array = [];
            for (var i:int = 0; i < items.length; i++)
            {
                var rowObj:Object = items[i];
                var label:String = rowObj && rowObj.label ? String(rowObj.label).toLowerCase() : "";
                var data:String = rowObj && rowObj.data ? String(rowObj.data).toLowerCase() : "";
                if (label.indexOf(q) >= 0 || data.indexOf(q) >= 0)
                    out.push(rowObj);
            }
            return out.length > 0 ? out : items;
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

            appendMoveChildren(items, root);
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

            appendDatCategoryChildren(items, root, 0);
            return items;
        }

        private static function moveLeafLabel(key:String, def:CategoryDefinition, grouped:Boolean):String
        {
            if (grouped)
                return dropdownLeafLabel(key, def, true);
            if (key == ThingCategory.ITEM)
                return locale("itemShort") || "Uncategorized";
            if (key == ThingCategory.OUTFIT)
                return locale("outfitShort") || "Trainers";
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

        private static function appendDropdownChildren(items:Array, parent:CategoryNode, countOf:Function, depth:uint):void
        {
            if (!parent || !parent.children)
                return;
            var prefix:String = nestPrefix(depth);
            for (var i:uint = 0; i < parent.children.length; i++)
            {
                var child:CategoryNode = parent.children[i];
                if (child.isGroup)
                {
                    items.push(header(prefix + groupLocale(child.key), sumCounts(countOf, datChildKeys(child))));
                    appendDropdownChildren(items, child, countOf, depth + 1);
                }
                else if (child.isDatSection)
                {
                    var grouped:Boolean = parent.isGroup && !parent.showInSidebar;
                    items.push(row(
                        prefix + (grouped ? LEAF_INDENT : "") + dropdownLeafLabel(child.key, child.definition, grouped),
                        child.key,
                        true,
                        uint(countOf(child.key))));
                }
            }
        }

        private static function appendMoveChildren(items:Array, parent:CategoryNode):void
        {
            if (!parent || !parent.children)
                return;
            for (var i:uint = 0; i < parent.children.length; i++)
            {
                var child:CategoryNode = parent.children[i];
                if (child.isGroup)
                {
                    var kids:Array = [];
                    appendMoveChildren(kids, child);
                    items.push({label: groupLocale(child.key), children: kids});
                }
                else if (child.isDatSection)
                {
                    items.push({
                        label: moveLeafLabel(child.key, child.definition, parent.isGroup && !parent.showInSidebar),
                        data: child.key
                    });
                }
            }
        }

        private static function appendDatCategoryChildren(items:Array, parent:CategoryNode, depth:uint):void
        {
            if (!parent || !parent.children)
                return;
            var prefix:String = nestPrefix(depth);
            for (var i:uint = 0; i < parent.children.length; i++)
            {
                var child:CategoryNode = parent.children[i];
                if (child.isGroup)
                {
                    items.push({label: prefix + groupLocale(child.key), data: null, enabled: false});
                    appendDatCategoryChildren(items, child, depth + 1);
                }
                else if (child.isDatSection)
                {
                    items.push({
                        label: prefix + LEAF_INDENT + dropdownLeafLabel(child.key, child.definition, true),
                        data: child.key,
                        enabled: true
                    });
                }
            }
        }

        private static function nestPrefix(depth:uint):String
        {
            var prefix:String = "";
            for (var i:uint = 0; i < depth; i++)
                prefix += "  ";
            return prefix;
        }

        private static function datChildKeys(group:CategoryNode):Array
        {
            var keys:Array = [];
            collectDatChildKeys(group, keys);
            return keys;
        }

        private static function collectDatChildKeys(node:CategoryNode, keys:Array):void
        {
            if (!node || !node.children)
                return;
            for (var i:uint = 0; i < node.children.length; i++)
            {
                var child:CategoryNode = node.children[i];
                if (child.isDatSection)
                    keys.push(child.key);
                if (child.isGroup)
                    collectDatChildKeys(child, keys);
            }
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
