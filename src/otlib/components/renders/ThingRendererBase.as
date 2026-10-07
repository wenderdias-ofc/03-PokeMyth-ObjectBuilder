/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Permission is hereby granted, free of charge, to any person obtaining a copy
*  of this software and associated documentation files (the "Software"), to deal
*  in the Software without restriction, including without limitation the rights
*  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
*  copies of the Software, and to permit persons to whom the Software is
*  furnished to do so, subject to the following conditions:
*
*  The above copyright notice and this permission notice shall be included in
*  all copies or substantial portions of the Software.
*
*  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
*  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
*  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
*  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
*  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
*  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
*  THE SOFTWARE.
*/

package otlib.components.renders
{
    import flash.display.NativeMenu;
    import flash.display.NativeMenuItem;
    import flash.events.ContextMenuEvent;
    import flash.events.Event;
    import flash.ui.ContextMenu;
    import flash.ui.ContextMenuItem;

    import mx.resources.IResourceManager;
    import mx.resources.ResourceManager;

    import otlib.components.ThingList;
    import otlib.core.otlib_internal;
    import otlib.events.ThingListEvent;
    import otlib.utils.ThingListItem;

    use namespace otlib_internal;

    /**
     * Shared utility class for ThingListRenderer and ThingGridRenderer.
     * Contains common context menu creation and handling logic.
     */
    public class ThingRendererBase
    {
        /**
         * Creates the shared context menu for thing renderers.
         */
        public static function createContextMenu():ContextMenu
        {
            var resource:IResourceManager = ResourceManager.getInstance();

            var replaceMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "replace"));
            replaceMenu.data = ThingListEvent.REPLACE;

            var exportMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "export"));
            exportMenu.data = ThingListEvent.EXPORT;

            var editMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "edit"));
            editMenu.data = ThingListEvent.EDIT;

            var duplicateMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "duplicate"));
            duplicateMenu.data = ThingListEvent.DUPLICATE;

            var bulkEditMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "bulkEdit"));
            bulkEditMenu.data = ThingListEvent.BULK_EDIT;

            var selectCategoryMenu:ContextMenuItem = new ContextMenuItem(
                    captionOr(resource, "selectWholeCategory", "Select whole category"), true);
            selectCategoryMenu.data = ThingListEvent.SELECT_WHOLE_CATEGORY;

            var centerBatchMenu:ContextMenuItem = new ContextMenuItem(
                    captionOr(resource, "pixelAlignCenterBatch", "Center | (batch)"));
            centerBatchMenu.data = ThingListEvent.PIXEL_ALIGN_CENTER;

            var floorBatchMenu:ContextMenuItem = new ContextMenuItem(
                    captionOr(resource, "pixelAlignFloorBatch", "Floor (batch)"));
            floorBatchMenu.data = ThingListEvent.PIXEL_ALIGN_FLOOR;

            var bothBatchMenu:ContextMenuItem = new ContextMenuItem(
                    captionOr(resource, "pixelAlignBothBatch", "Center + Floor (batch)"));
            bothBatchMenu.data = ThingListEvent.PIXEL_ALIGN_BOTH;

            var changeCategoryMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "changeCategory"));
            changeCategoryMenu.data = ThingListEvent.CHANGE_CATEGORY;

            var copyObjectMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "copyObject"));
            copyObjectMenu.data = ThingListEvent.COPY_OBJECT;

            var pasteObjectMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "pasteObject"));
            pasteObjectMenu.data = ThingListEvent.PASTE_OBJECT;

            var copyPatternsMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "copyPatterns"));
            copyPatternsMenu.data = ThingListEvent.COPY_PATTERNS;

            var pastePatternsMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "pastePatterns"));
            pastePatternsMenu.data = ThingListEvent.PASTE_PATTERNS;

            var copyPropertiesMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "copyProperties"));
            copyPropertiesMenu.data = ThingListEvent.COPY_PROPERTIES;

            var pastePropertiesMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "pasteProperties"));
            pastePropertiesMenu.data = ThingListEvent.PASTE_PROPERTIES;

            var copyAttributesMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "copyAttributes"));
            copyAttributesMenu.data = ThingListEvent.COPY_ATTRIBUTES;

            var pasteAttributesMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "pasteAttributes"));
            pasteAttributesMenu.data = ThingListEvent.PASTE_ATTRIBUTES;

            var removeMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "remove"));
            removeMenu.data = ThingListEvent.REMOVE;

            var migrateReplaceMenu:ContextMenuItem = new ContextMenuItem(
                    resource.getString("strings", "migrateReplace"), true);
            migrateReplaceMenu.data = ThingListEvent.MIGRATE_REPLACE;

            var migrateNewMenu:ContextMenuItem = new ContextMenuItem(
                    resource.getString("strings", "migrateNew"));
            migrateNewMenu.data = ThingListEvent.MIGRATE_NEW;

            var detectMigratedMenu:ContextMenuItem = new ContextMenuItem(
                    resource.getString("strings", "detectMigrated"), true);
            detectMigratedMenu.data = ThingListEvent.DETECT_MIGRATED;

            var unmarkMigratedMenu:ContextMenuItem = new ContextMenuItem(
                    resource.getString("strings", "unmarkMigrated"));
            unmarkMigratedMenu.data = ThingListEvent.UNMARK_MIGRATED;

            var clearMigratedMenu:ContextMenuItem = new ContextMenuItem(
                    resource.getString("strings", "clearAllMigrated"));
            clearMigratedMenu.data = ThingListEvent.CLEAR_MIGRATED;

            var copyIdMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "copyClientId", ["-"]), true);
            copyIdMenu.data = ThingListEvent.COPY_CLIENT_ID;

            var copyServerIdMenu:ContextMenuItem = new ContextMenuItem(resource.getString("strings", "copyServerId", ["-"]));
            copyServerIdMenu.data = ThingListEvent.COPY_SERVER_ID;

            var moveToSubcategoryMenu:ContextMenuItem = new ContextMenuItem(
                    resource.getString("strings", "moveToSubcategory"));
            moveToSubcategoryMenu.data = ThingListEvent.MOVE_TO_SUBCATEGORY;
            moveToSubcategoryMenu.submenu = new NativeMenu();

            var menu:ContextMenu = new ContextMenu();
            menu.customItems = [
                    replaceMenu, exportMenu, editMenu, duplicateMenu, bulkEditMenu,
                    selectCategoryMenu, centerBatchMenu, floorBatchMenu, bothBatchMenu,
                    changeCategoryMenu,
                    copyObjectMenu, pasteObjectMenu,
                    copyPatternsMenu, pastePatternsMenu,
                    copyPropertiesMenu, pastePropertiesMenu,
                    copyAttributesMenu, pasteAttributesMenu,
                    removeMenu, migrateReplaceMenu, migrateNewMenu, detectMigratedMenu, unmarkMigratedMenu, clearMigratedMenu, copyIdMenu, copyServerIdMenu,
                    moveToSubcategoryMenu
                ];

            return menu;
        }

        public static function findMenuItemByData(menu:ContextMenu, data:String):NativeMenuItem
        {
            if (!menu)
                return null;

            for each (var item:* in menu.customItems)
            {
                var menuItem:NativeMenuItem = item as NativeMenuItem;
                if (menuItem && String(menuItem.data) == data)
                    return menuItem;
            }
            return null;
        }

        public static function setMenuItemCaption(menu:ContextMenu, data:String, caption:String):void
        {
            var item:ContextMenuItem = findMenuItemByData(menu, data) as ContextMenuItem;
            if (item && caption)
                item.caption = caption;
        }

        private static function captionOr(resource:IResourceManager, key:String, fallback:String):String
        {
            var caption:String = resource.getString("strings", key);
            return caption ? caption : fallback;
        }

        public static function setMenuItemEnabled(menu:ContextMenu, data:String, enabled:Boolean):void
        {
            var item:NativeMenuItem = findMenuItemByData(menu, data);
            if (item)
                item.enabled = enabled;
        }

        /**
         * AIR NativeMenuItem has no <code>visible</code>. Add/remove Trocar com ID…
         * from customItems so Classic DAT never shows the action.
         */
        public static function setSwapWithIdPresent(menu:ContextMenu, present:Boolean):void
        {
            if (!menu)
                return;

            var existing:NativeMenuItem = findMenuItemByData(menu, ThingListEvent.SWAP_WITH_ID);
            if (present)
            {
                if (existing)
                    return;

                var resource:IResourceManager = ResourceManager.getInstance();
                var caption:String = resource.getString("strings", "swapWithId");
                if (!caption)
                    caption = "Trocar com ID...";
                var swapWithIdMenu:ContextMenuItem = new ContextMenuItem(caption);
                swapWithIdMenu.data = ThingListEvent.SWAP_WITH_ID;

                var added:Array = [];
                for each (var keep:* in menu.customItems)
                    added.push(keep);
                added.push(swapWithIdMenu);
                menu.customItems = added;
            }
            else if (existing)
            {
                var filtered:Array = [];
                for each (var entry:* in menu.customItems)
                {
                    var menuItem:NativeMenuItem = entry as NativeMenuItem;
                    if (menuItem && String(menuItem.data) == ThingListEvent.SWAP_WITH_ID)
                        continue;
                    filtered.push(entry);
                }
                menu.customItems = filtered;
            }
        }

        /**
         * Updates the Copy Client ID and Copy Server ID menu item labels with actual IDs.
         */
        public static function updateContextMenuLabels(menu:ContextMenu, item:ThingListItem):void
        {
            if (!item || !item.thing)
                return;

            var resource:IResourceManager = ResourceManager.getInstance();

            var copyClientIdItem:ContextMenuItem = findMenuItemByData(menu, ThingListEvent.COPY_CLIENT_ID) as ContextMenuItem;
            if (copyClientIdItem)
                copyClientIdItem.caption = resource.getString("strings", "copyClientId", [item.thing.id]);

            var copyServerIdItem:ContextMenuItem = findMenuItemByData(menu, ThingListEvent.COPY_SERVER_ID) as ContextMenuItem;
            if (copyServerIdItem)
                copyServerIdItem.caption = resource.getString("strings", "copyServerId", [item.serverId > 0 ? item.serverId : "-"]);
        }

        /**
         * Handles context menu selection and forwards to ThingList owner.
         */
        public static function handleContextMenuSelect(owner:Object, itemIndex:int, event:Event):void
        {
            if (owner is ThingList)
            {
                var type:String = NativeMenuItem(event.target).data as String;
                ThingList(owner).onContextMenuSelect(itemIndex, type);
            }
        }

        /**
         * Handles context menu displaying and forwards to ThingList owner.
         */
        public static function handleContextMenuDisplaying(owner:Object, itemIndex:int, menu:ContextMenu, item:ThingListItem):void
        {
            updateContextMenuLabels(menu, item);

            if (owner is ThingList)
            {
                ThingList(owner).onContextMenuDisplaying(itemIndex, menu);
            }
        }
    }
}
