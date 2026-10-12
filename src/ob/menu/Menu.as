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

package ob.menu
{
    import flash.display.InteractiveObject;
    import flash.display.NativeMenu;
    import flash.display.Stage;
    import flash.display.NativeMenuItem;
    import flash.events.KeyboardEvent;
    import flash.text.TextField;
    import flash.text.TextFieldType;
    import flash.ui.Keyboard;

    import spark.components.RichEditableText;

    import mx.controls.FlexNativeMenu;
    import mx.core.FlexGlobals;
    import mx.events.FlexEvent;
    import mx.events.FlexNativeMenuEvent;

    import nail.events.MenuEvent;
    import nail.menu.MenuItem;
    import nail.utils.Descriptor;
    import nail.utils.isNullOrEmpty;

    import ob.core.IObjectBuilder;
    import ob.ui.Motion;

    import otlib.resources.Resources;

    [Event(name="selected", type="nail.events.MenuEvent")]

    [ExcludeClass]
    public class Menu extends FlexNativeMenu
    {
        private var m_application:IObjectBuilder;
        private var m_root:MenuItem;

        /**
         * AIR NativeWindow.menu is only supported when NativeWindow.supportsMenu is true.
         * With systemChrome "none" that is false on Windows, and assigning nativeWindow.menu
         * throws IllegalOperationError or is ignored, so NativeMenu keyEquivalents never run.
         * FlexNativeMenu still builds the item tree when dataProvider is set, but this class
         * dispatches the same MenuEvent from a capture-phase KEY_DOWN handler.
         */

        public function activateItem(data:String):void
        {
            if (!data)
                return;
            dispatchEvent(new MenuEvent(MenuEvent.SELECTED, data));
        }

        public function get rootMenu():NativeMenu
        {
            return nativeMenu;
        }

        public function get rootItem():MenuItem
        {
            return m_root;
        }

        public function refreshState():void
        {
            showMenuItem(null);
        }

        public static function shortcutText(item:MenuItem):String
        {
            if (!item || isNullOrEmpty(item.keyEquivalent))
                return "";
            var parts:Array = [];
            if (item.controlKey)
                parts.push("Ctrl");
            if (item.altKey)
                parts.push("Alt");
            if (item.shiftKey)
                parts.push("Shift");
            var key:String = item.keyEquivalent;
            parts.push(key.length == 1 ? key.toUpperCase() : key);
            return parts.join("+");
        }

        public function Menu()
        {
            m_application = FlexGlobals.topLevelApplication as IObjectBuilder;
            m_application.addEventListener(FlexEvent.APPLICATION_COMPLETE, applicationCompleteHandler);

            super();

            this.labelField = "@label";
            this.keyEquivalentField = "@keyEquivalent";
            this.showRoot = false;

            this.addEventListener(FlexNativeMenuEvent.ITEM_CLICK, itemClickHandler);
            this.addEventListener(FlexNativeMenuEvent.MENU_SHOW, showMenuItem);
        }

        private function create():void
        {
            var menu:MenuItem = new MenuItem();
            var separator:MenuItem = new MenuItem();

            var fileMenu:MenuItem = new MenuItem();
            fileMenu.label = Resources.getString("menu.file");
            menu.addMenuItem(fileMenu);

            var fileNewMenu:MenuItem = new MenuItem();
            fileNewMenu.label = Resources.getString("menu.new");
            fileNewMenu.data = FILE_NEW;
            fileNewMenu.keyEquivalent = "N";
            fileNewMenu.controlKey = true;
            fileMenu.addMenuItem(fileNewMenu);

            var fileOpenMenu:MenuItem = new MenuItem();
            fileOpenMenu.label = Resources.getString("menu.open");
            fileOpenMenu.data = FILE_OPEN;
            fileOpenMenu.keyEquivalent = "O";
            fileOpenMenu.controlKey = true;
            fileMenu.addMenuItem(fileOpenMenu);

            var fileCompileMenu:MenuItem = new MenuItem();
            fileCompileMenu.label = Resources.getString("menu.compile");
            fileCompileMenu.data = FILE_COMPILE;
            fileCompileMenu.keyEquivalent = "S";
            fileCompileMenu.controlKey = true;
            fileMenu.addMenuItem(fileCompileMenu);

            var fileCompileAsMenu:MenuItem = new MenuItem();
            fileCompileAsMenu.label = Resources.getString("menu.compileAs");
            fileCompileAsMenu.data = FILE_COMPILE_AS;
            fileCompileAsMenu.keyEquivalent = "S";
            fileCompileAsMenu.controlKey = true;
            fileCompileAsMenu.shiftKey = true;
            fileMenu.addMenuItem(fileCompileAsMenu);

            fileMenu.addMenuItem(separator);

            var fileCloseMenu:MenuItem = new MenuItem();
            fileCloseMenu.label = Resources.getString("menu.close");
            fileCloseMenu.data = FILE_CLOSE;
            fileCloseMenu.keyEquivalent = "W";
            fileCloseMenu.controlKey = true;
            fileMenu.addMenuItem(fileCloseMenu);

            var fileCloseRefMenu:MenuItem = new MenuItem();
            fileCloseRefMenu.label = Resources.getString("menu.closeReference");
            fileCloseRefMenu.data = FILE_CLOSE_REFERENCE;
            fileMenu.addMenuItem(fileCloseRefMenu);

            var fileSaveRefMenu:MenuItem = new MenuItem();
            fileSaveRefMenu.label = Resources.getString("menu.saveReference");
            fileSaveRefMenu.data = FILE_SAVE_REFERENCE;
            fileMenu.addMenuItem(fileSaveRefMenu);

            fileMenu.addMenuItem(separator);

            var filePreferencesMenu:MenuItem = new MenuItem();
            filePreferencesMenu.label = Resources.getString("menu.preferences");
            filePreferencesMenu.data = FILE_PREFERENCES;
            filePreferencesMenu.keyEquivalent = "P";
            filePreferencesMenu.controlKey = true;
            fileMenu.addMenuItem(filePreferencesMenu);

            fileMenu.addMenuItem(separator);

            var fileExitMenu:MenuItem = new MenuItem();
            fileExitMenu.label = Resources.getString("menu.exit");
            fileExitMenu.data = FILE_EXIT;
            fileExitMenu.keyEquivalent = "Q";
            fileExitMenu.controlKey = true;
            fileMenu.addMenuItem(fileExitMenu);

            var viewMenu:MenuItem = new MenuItem();
            viewMenu.label = Resources.getString("menu.view");
            menu.addMenuItem(viewMenu);

            var viewShowPreviewMenu:MenuItem = new MenuItem();
            viewShowPreviewMenu.label = Resources.getString("menu.showPreviewPanel");
            viewShowPreviewMenu.data = VIEW_SHOW_PREVIEW;
            viewShowPreviewMenu.keyEquivalent = "F2";
            viewShowPreviewMenu.isCheck = true;
            viewShowPreviewMenu.toggled = m_application.showPreviewPanel;
            viewMenu.addMenuItem(viewShowPreviewMenu);

            var viewShowObjectsMenu:MenuItem = new MenuItem();
            viewShowObjectsMenu.label = Resources.getString("menu.showObjectsPanel");
            viewShowObjectsMenu.data = VIEW_SHOW_OBJECTS;
            viewShowObjectsMenu.keyEquivalent = "F3";
            viewShowObjectsMenu.isCheck = true;
            viewShowObjectsMenu.toggled = m_application.showThingsPanel;
            viewMenu.addMenuItem(viewShowObjectsMenu);

            var viewShowSpritesMenu:MenuItem = new MenuItem();
            viewShowSpritesMenu.label = Resources.getString("menu.showSpritesPanel");
            viewShowSpritesMenu.data = VIEW_SHOW_SPRITES;
            viewShowSpritesMenu.keyEquivalent = "F4";
            viewShowSpritesMenu.isCheck = true;
            viewShowSpritesMenu.toggled = m_application.showSpritesPanel;
            viewMenu.addMenuItem(viewShowSpritesMenu);

            var viewShowObjectsGrid:MenuItem = new MenuItem();
            viewShowObjectsGrid.label = Resources.getString("menu.showObjectsGrid");
            viewShowObjectsGrid.data = VIEW_SHOW_OBJECTS_GRID;
            viewShowObjectsGrid.keyEquivalent = "F5";
            viewShowObjectsGrid.isCheck = true;
            viewShowObjectsGrid.toggled = m_application.showObjectsGrid;
            viewMenu.addMenuItem(viewShowObjectsGrid);

            var toolsMenu:MenuItem = new MenuItem();
            toolsMenu.label = Resources.getString("menu.tools");
            menu.addMenuItem(toolsMenu);

            var toolsFindMenu:MenuItem = new MenuItem();
            toolsFindMenu.label = Resources.getString("find");
            toolsFindMenu.data = TOOLS_FIND;
            toolsFindMenu.keyEquivalent = "F";
            toolsFindMenu.controlKey = true;
            toolsMenu.addMenuItem(toolsFindMenu);

            var toolsObjectViewer:MenuItem = new MenuItem();
            toolsObjectViewer.label = Resources.getString("objectViewer");
            toolsObjectViewer.data = TOOLS_OBJECT_VIEWER;
            toolsMenu.addMenuItem(toolsObjectViewer);

            var toolsSlicer:MenuItem = new MenuItem();
            toolsSlicer.label = Resources.getString("slicer");
            toolsSlicer.data = TOOLS_SLICER;
            toolsMenu.addMenuItem(toolsSlicer);

            var toolsSpritesOptimizer:MenuItem = new MenuItem();
            toolsSpritesOptimizer.label = Resources.getString("spritesOptimizer");
            toolsSpritesOptimizer.data = TOOLS_SPRITES_OPTIMIZER;
            toolsMenu.addMenuItem(toolsSpritesOptimizer);

            var toolsFindDuplicates:MenuItem = new MenuItem();
            toolsFindDuplicates.label = Resources.getString("findDuplicatesMenu");
            toolsFindDuplicates.data = TOOLS_FIND_DUPLICATES;
            toolsMenu.addMenuItem(toolsFindDuplicates);

            toolsMenu.addMenuItem(separator);

            var toolsQuickSave:MenuItem = new MenuItem();
            toolsQuickSave.label = Resources.getString("menu.quickSave");
            toolsQuickSave.data = TOOLS_QUICK_SAVE;
            toolsQuickSave.keyEquivalent = "F6";
            toolsMenu.addMenuItem(toolsQuickSave);

            var windowMenu:MenuItem = new MenuItem();
            windowMenu.label = Resources.getString("menu.window");
            menu.addMenuItem(windowMenu);

            var windowLogWindowMenu:MenuItem = new MenuItem();
            windowLogWindowMenu.label = Resources.getString("menu.logWindow");
            windowLogWindowMenu.data = WINDOW_LOG;
            windowLogWindowMenu.keyEquivalent = "L";
            windowLogWindowMenu.controlKey = true;
            windowMenu.addMenuItem(windowLogWindowMenu);

            var windowFileInfo:MenuItem = new MenuItem();
            windowFileInfo.label = "File Info";
            windowFileInfo.data = WINDOW_FILE_INFO;
            windowMenu.addMenuItem(windowFileInfo);

            addPanelItem(windowMenu, "Library", WINDOW_SHOW_LIBRARY);
            addPanelItem(windowMenu, Resources.getString("preview"), WINDOW_SHOW_PREVIEW);
            addPanelItem(windowMenu, Resources.getString("objects"), WINDOW_SHOW_OBJECTS);
            addPanelItem(windowMenu, "Editor", WINDOW_SHOW_EDITOR);
            addPanelItem(windowMenu, Resources.getString("sprites"), WINDOW_SHOW_SPRITES);
            addPanelItem(windowMenu, "Log", WINDOW_SHOW_LOG);
            addPanelItem(windowMenu, "Reference Library", WINDOW_SHOW_REF_LIBRARY);
            addPanelItem(windowMenu, "Reference Preview", WINDOW_SHOW_REF_PREVIEW);
            addPanelItem(windowMenu, "Reference Objects", WINDOW_SHOW_REF_OBJECTS);
            addPanelItem(windowMenu, "Destination Library", WINDOW_SHOW_DEST_LIBRARY);
            addPanelItem(windowMenu, "Destination Preview", WINDOW_SHOW_DEST_PREVIEW);
            addPanelItem(windowMenu, "Destination Objects", WINDOW_SHOW_DEST_OBJECTS);
            addPanelItem(windowMenu, "Animations", WINDOW_ANIMATIONS);

            var windowResetLayout:MenuItem = new MenuItem();
            windowResetLayout.label = "Reset Layout";
            windowResetLayout.data = WINDOW_RESET_LAYOUT;
            windowMenu.addMenuItem(windowResetLayout);

            var windowVersionsMenu:MenuItem = new MenuItem();
            windowVersionsMenu.label = Resources.getString("menu.versions");
            windowVersionsMenu.data = WINDOW_VERSIONS;
            windowMenu.addMenuItem(windowVersionsMenu);

            var helpMenu:MenuItem = new MenuItem();
            helpMenu.label = Resources.getString("menu.help");
            menu.addMenuItem(helpMenu);

            var aboutMenu:MenuItem = new MenuItem();
            aboutMenu.label = Resources.getString("menu.about") + " " + Descriptor.getName();
            aboutMenu.data = HELP_ABOUT;
            helpMenu.addMenuItem(aboutMenu);

            m_root = menu;
            // Do not assign dataProvider. FlexNativeMenu would set nativeWindow.menu, and
            // NativeWindow.supportsMenu is only an OS-level flag. On Windows a window with
            // systemChrome "none" still throws IllegalOperationError when menu is assigned.
            // Shortcuts are dispatched from keyDownHandler.
        }

        private function addPanelItem(parent:MenuItem, label:String, data:String):void
        {
            var item:MenuItem = new MenuItem();
            item.label = label;
            item.data = data;
            item.isCheck = true;
            parent.addMenuItem(item);
        }

        private function findMenuItemByData(data:String):NativeMenuItem
        {
            return findMenuItemInMenu(nativeMenu, data);
        }

        private function findMenuItemInMenu(menu:NativeMenu, data:String):NativeMenuItem
        {
            if (!menu)
                return null;

            for each (var item:NativeMenuItem in menu.items)
            {
                if (item.data && String(item.data.@data) == data)
                    return item;

                if (item.submenu)
                {
                    var found:NativeMenuItem = findMenuItemInMenu(item.submenu, data);
                    if (found)
                        return found;
                }
            }
            return null;
        }

        private function setMenuEnabled(data:String, enabled:Boolean):void
        {
            visitItems(m_root, function(item:MenuItem):void
            {
                if (item.data == data)
                    item.enabled = enabled;
            });
            var nativeItem:NativeMenuItem = findMenuItemByData(data);
            if (nativeItem)
                nativeItem.enabled = enabled;
        }

        private function setMenuChecked(data:String, checked:Boolean):void
        {
            visitItems(m_root, function(item:MenuItem):void
            {
                if (item.data == data)
                    item.toggled = checked;
            });
            var nativeItem:NativeMenuItem = findMenuItemByData(data);
            if (nativeItem)
                nativeItem.checked = checked;
        }

        private function visitItems(item:MenuItem, visitor:Function):void
        {
            if (!item)
                return;
            visitor(item);
            if (!item.items)
                return;
            for each (var child:MenuItem in item.items)
                visitItems(child, visitor);
        }

        protected function applicationCompleteHandler(event:FlexEvent):void
        {
            m_application.removeEventListener(FlexEvent.APPLICATION_COMPLETE, applicationCompleteHandler);
            var stage:Stage = m_application.systemManager ? m_application.systemManager.stage : null;
            if (stage)
                stage.addEventListener(KeyboardEvent.KEY_DOWN, keyDownHandler, true, 0, true);
            create();
        }

        protected function itemClickHandler(event:FlexNativeMenuEvent):void
        {
            event.stopImmediatePropagation();

            var focus:InteractiveObject = m_application.systemManager.stage.focus;
            if (focus is TextField && TextField(focus).type == TextFieldType.INPUT)
                return;
            if (focus is RichEditableText && RichEditableText(focus).editable)
                return;

            var data:String = String(event.item.@data);
            dispatchEvent(new MenuEvent(MenuEvent.SELECTED, data));
        }

        protected function showMenuItem(event:FlexNativeMenuEvent):void
        {
            setMenuEnabled(FILE_COMPILE, m_application.clientChanged && !m_application.clientIsTemporary);
            setMenuEnabled(FILE_COMPILE_AS, m_application.clientLoaded);
            setMenuEnabled(FILE_CLOSE, m_application.clientLoaded);
            setMenuEnabled(FILE_CLOSE_REFERENCE, m_application.dualMode);
            setMenuEnabled(TOOLS_FIND, m_application.clientLoaded);
            setMenuEnabled(TOOLS_SPRITES_OPTIMIZER, m_application.clientLoaded);
            setMenuEnabled(TOOLS_QUICK_SAVE, m_application.clientLoaded);

            setMenuChecked(VIEW_SHOW_PREVIEW, m_application.showPreviewPanel);
            setMenuChecked(VIEW_SHOW_OBJECTS, m_application.showThingsPanel);
            setMenuChecked(VIEW_SHOW_SPRITES, m_application.showSpritesPanel);
            setMenuChecked(VIEW_SHOW_OBJECTS_GRID, m_application.showObjectsGrid);
            setMenuChecked(WINDOW_SHOW_LIBRARY, m_application.showLibraryPanel);
            setMenuChecked(WINDOW_SHOW_PREVIEW, m_application.showPreviewPanel);
            setMenuChecked(WINDOW_SHOW_OBJECTS, m_application.showThingsPanel);
            setMenuChecked(WINDOW_SHOW_EDITOR, m_application.showEditorPanel);
            setMenuChecked(WINDOW_SHOW_SPRITES, m_application.showSpritesPanel);
            setMenuChecked(WINDOW_SHOW_LOG, m_application.showLogPanel);
            setMenuChecked(WINDOW_SHOW_REF_LIBRARY, m_application.dualPanelOpen("refLibrary"));
            setMenuChecked(WINDOW_SHOW_REF_PREVIEW, m_application.dualPanelOpen("refPreview"));
            setMenuChecked(WINDOW_SHOW_REF_OBJECTS, m_application.dualPanelOpen("refObjects"));
            setMenuChecked(WINDOW_SHOW_DEST_LIBRARY, m_application.dualPanelOpen("destLibrary"));
            setMenuChecked(WINDOW_SHOW_DEST_PREVIEW, m_application.dualPanelOpen("destPreview"));
            setMenuChecked(WINDOW_SHOW_DEST_OBJECTS, m_application.dualPanelOpen("destObjects"));
            setMenuChecked(WINDOW_ANIMATIONS, m_application.animationsEnabled);
            Motion.skip("native menu items");
        }

        protected function keyDownHandler(event:KeyboardEvent):void
        {
            var textFocus:Boolean = isTextInputFocus();
            refreshState();

            var match:MenuItem = findShortcut(m_root, event);
            if (match)
            {
                var equivalent:String = match.keyEquivalent ? match.keyEquivalent.toUpperCase() : "";
                var functionKey:Boolean = equivalent.length > 1 && equivalent.charAt(0) == "F";
                if (functionKey && textFocus)
                    return;
                if (!match.enabled)
                    return;
                event.preventDefault();
                event.stopImmediatePropagation();
                dispatchEvent(new MenuEvent(MenuEvent.SELECTED, match.data));
                return;
            }

            var command:Boolean = event.ctrlKey || event.commandKey;
            if (!textFocus && command && !event.shiftKey && !event.altKey && event.keyCode == Keyboard.Z)
            {
                event.preventDefault();
                event.stopImmediatePropagation();
                dispatchEvent(new MenuEvent(MenuEvent.SELECTED, EDIT_UNDO_SWAP));
            }
        }

        private function isTextInputFocus():Boolean
        {
            var focus:InteractiveObject = m_application.systemManager.stage.focus;
            if (focus is TextField && TextField(focus).type == TextFieldType.INPUT)
                return true;
            if (focus is RichEditableText && RichEditableText(focus).editable)
                return true;
            return false;
        }

        private function findShortcut(item:MenuItem, event:KeyboardEvent):MenuItem
        {
            if (!item)
                return null;
            if (shortcutMatches(item, event))
                return item;
            if (!item.items)
                return null;
            for each (var child:MenuItem in item.items)
            {
                var found:MenuItem = findShortcut(child, event);
                if (found)
                    return found;
            }
            return null;
        }

        private function shortcutMatches(item:MenuItem, event:KeyboardEvent):Boolean
        {
            if (!item.keyEquivalent || item.isSeparator)
                return false;
            var command:Boolean = event.ctrlKey || event.commandKey;
            if (item.controlKey != command)
                return false;
            if (item.shiftKey != event.shiftKey)
                return false;
            if (item.altKey != event.altKey)
                return false;
            var equivalent:String = item.keyEquivalent.toUpperCase();
            if (equivalent.length > 1)
                return event.keyCode == uint(Keyboard[equivalent]);
            return event.keyCode == equivalent.charCodeAt(0);
        }

        public static const FILE_NEW:String = "fileNew";
        public static const FILE_OPEN:String = "fileOpen";
        public static const FILE_COMPILE:String = "fileCompile";
        public static const FILE_COMPILE_AS:String = "fileCompileAs";
        public static const FILE_CLOSE:String = "fileClose";
        public static const FILE_CLOSE_REFERENCE:String = "fileCloseReference";
        public static const FILE_SAVE_REFERENCE:String = "fileSaveReference";
        public static const FILE_PREFERENCES:String = "filePreferences";
        public static const FILE_EXIT:String = "fileExit";
        public static const VIEW_SHOW_PREVIEW:String = "viewShowPreview";
        public static const VIEW_SHOW_OBJECTS:String = "viewShowObjects";
        public static const VIEW_SHOW_SPRITES:String = "viewShowSprites";
        public static const VIEW_SHOW_OBJECTS_GRID:String = "viewShowObjectsGrid";
        public static const TOOLS_FIND:String = "toolsFind";
        public static const TOOLS_OBJECT_VIEWER:String = "toolsObjectViewer";
        public static const TOOLS_SLICER:String = "toolsSlicer";
        public static const TOOLS_SPRITES_OPTIMIZER:String = "toolsSpritesOptimizer";
        public static const TOOLS_FIND_DUPLICATES:String = "toolsFindDuplicates";
        public static const TOOLS_QUICK_SAVE:String = "toolsQuickSave";
        public static const EDIT_UNDO_SWAP:String = "editUndoSwap";
        public static const WINDOW_LOG:String = "windowLog";
        public static const WINDOW_FILE_INFO:String = "windowFileInfo";
        public static const WINDOW_SHOW_LIBRARY:String = "windowShowLibrary";
        public static const WINDOW_SHOW_PREVIEW:String = "windowShowPreview";
        public static const WINDOW_SHOW_OBJECTS:String = "windowShowObjects";
        public static const WINDOW_SHOW_EDITOR:String = "windowShowEditor";
        public static const WINDOW_SHOW_SPRITES:String = "windowShowSprites";
        public static const WINDOW_SHOW_LOG:String = "windowShowLog";
        public static const WINDOW_SHOW_REF_LIBRARY:String = "windowShowRefLibrary";
        public static const WINDOW_SHOW_REF_PREVIEW:String = "windowShowRefPreview";
        public static const WINDOW_SHOW_REF_OBJECTS:String = "windowShowRefObjects";
        public static const WINDOW_SHOW_DEST_LIBRARY:String = "windowShowDestLibrary";
        public static const WINDOW_SHOW_DEST_PREVIEW:String = "windowShowDestPreview";
        public static const WINDOW_SHOW_DEST_OBJECTS:String = "windowShowDestObjects";
        public static const WINDOW_RESET_LAYOUT:String = "windowResetLayout";
        public static const WINDOW_ANIMATIONS:String = "windowAnimations";
        public static const WINDOW_VERSIONS:String = "windowVersions";
        public static const HELP_ABOUT:String = "helpAbout";
    }
}
