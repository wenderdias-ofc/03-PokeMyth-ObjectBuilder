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

    import ob.core.IObjectBuilder;

    import otlib.resources.Resources;

    [Event(name="selected", type="nail.events.MenuEvent")]

    [ExcludeClass]
    public class Menu extends FlexNativeMenu
    {
        private var m_application:IObjectBuilder;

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
            viewShowPreviewMenu.toggled = m_application.showPreviewPanel;
            viewMenu.addMenuItem(viewShowPreviewMenu);

            var viewShowObjectsMenu:MenuItem = new MenuItem();
            viewShowObjectsMenu.label = Resources.getString("menu.showObjectsPanel");
            viewShowObjectsMenu.data = VIEW_SHOW_OBJECTS;
            viewShowObjectsMenu.keyEquivalent = "F3";
            viewShowObjectsMenu.toggled = m_application.showThingsPanel;
            viewMenu.addMenuItem(viewShowObjectsMenu);

            var viewShowSpritesMenu:MenuItem = new MenuItem();
            viewShowSpritesMenu.label = Resources.getString("menu.showSpritesPanel");
            viewShowSpritesMenu.data = VIEW_SHOW_SPRITES;
            viewShowSpritesMenu.keyEquivalent = "F4";
            viewShowSpritesMenu.toggled = m_application.showSpritesPanel;
            viewMenu.addMenuItem(viewShowSpritesMenu);

            var viewShowObjectsGrid:MenuItem = new MenuItem();
            viewShowObjectsGrid.label = Resources.getString("menu.showObjectsGrid");
            viewShowObjectsGrid.data = VIEW_SHOW_OBJECTS_GRID;
            viewShowObjectsGrid.keyEquivalent = "F5";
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

            this.dataProvider = menu.serialize();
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
            var item:NativeMenuItem = findMenuItemByData(data);
            if (item)
                item.enabled = enabled;
        }

        private function setMenuChecked(data:String, checked:Boolean):void
        {
            var item:NativeMenuItem = findMenuItemByData(data);
            if (item)
                item.checked = checked;
        }

        protected function applicationCompleteHandler(event:FlexEvent):void
        {
            m_application.removeEventListener(FlexEvent.APPLICATION_COMPLETE, applicationCompleteHandler);
            m_application.systemManager.stage.addEventListener(KeyboardEvent.KEY_DOWN, keyDownHandler);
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
        }

        protected function keyDownHandler(event:KeyboardEvent):void
        {
            var focus:InteractiveObject = m_application.systemManager.stage.focus;
            if (focus is TextField && TextField(focus).type == TextFieldType.INPUT)
                return;
            if (focus is RichEditableText && RichEditableText(focus).editable)
                return;

            var ev:MenuEvent;
            var code:uint = event.keyCode;

            if (event.ctrlKey && !event.shiftKey)
            {
                switch (code)
                {
                    case Keyboard.F:
                        ev = new MenuEvent(MenuEvent.SELECTED, TOOLS_FIND);
                        break;
                    case Keyboard.Z:
                        ev = new MenuEvent(MenuEvent.SELECTED, EDIT_UNDO_SWAP);
                        break;
                }
            }
            else if (!event.ctrlKey && !event.shiftKey)
            {
                switch (code)
                {
                    case Keyboard.F2:
                        ev = new MenuEvent(MenuEvent.SELECTED, VIEW_SHOW_PREVIEW);
                        break;
                    case Keyboard.F3:
                        ev = new MenuEvent(MenuEvent.SELECTED, VIEW_SHOW_OBJECTS);
                        break;
                    case Keyboard.F4:
                        ev = new MenuEvent(MenuEvent.SELECTED, VIEW_SHOW_SPRITES);
                        break;
                    case Keyboard.F5:
                        ev = new MenuEvent(MenuEvent.SELECTED, VIEW_SHOW_OBJECTS_GRID);
                        break;
                    case Keyboard.F6:
                        ev = new MenuEvent(MenuEvent.SELECTED, TOOLS_QUICK_SAVE);
                        break;
                }
            }

            if (ev)
                dispatchEvent(ev);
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
        public static const WINDOW_VERSIONS:String = "windowVersions";
        public static const HELP_ABOUT:String = "helpAbout";
    }
}
