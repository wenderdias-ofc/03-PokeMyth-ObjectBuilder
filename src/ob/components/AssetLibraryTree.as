package ob.components
{

import flash.events.Event;
import flash.events.KeyboardEvent;
import flash.ui.Keyboard;
import flash.utils.Dictionary;

import mx.events.FlexEvent;

import mx.collections.ArrayList;
import mx.core.ClassFactory;

import spark.components.List;
import spark.layouts.VerticalLayout;
import spark.events.RendererExistenceEvent;

import nail.logging.Log;

import ob.theme.Theme;
import ob.skins.AssetLibraryTreeItemRenderer;
import otlib.things.CategoryNode;
import otlib.things.CategoryRegistry;
import otlib.things.DatProfile;
import otlib.things.ThingCategory;

/**
 * Whole-library category tree. Sidebar roots are the top nodes.
 * Group rows expand and do not select. DAT sections select.
 * Rebuilds do not dispatch categoryPicked.
 */
[Event(name="categoryPicked", type="flash.events.Event")]
public class AssetLibraryTree extends List
{
    private var _countOf:Function;
    private var _query:String = "";
    private var _selectedKey:String = ThingCategory.ITEM;
    private var _expanded:Dictionary = new Dictionary();
    private var _syncing:Boolean = false;
    private var _scrollY:Number = 0;
    private var _scrollPending:Boolean = false;
    private var _revealKey:String = null;

    public function AssetLibraryTree()
    {
        super();
        itemRenderer = new ClassFactory(AssetLibraryTreeItemRenderer);
        var rows:VerticalLayout = new VerticalLayout();
        rows.gap = 0;
        rows.rowHeight = 28;
        rows.variableRowHeight = false;
        // Default align is "left", which sizes each row to its measured width.
        // maxDisplayedLines measures the name as an ellipsis, so the row stayed ~70px.
        rows.horizontalAlign = "justify";
        layout = rows;
        minWidth = 1;
        minHeight = 1;
        dragEnabled = false;
        dragMoveEnabled = false;
        dropEnabled = false;
        allowMultipleSelection = false;
        requireSelection = false;
        setStyle("contentBackgroundColor", Theme.FIELD);
        setStyle("borderVisible", false);
        setStyle("fontFamily", Theme.FONT_FAMILY);
        setStyle("fontSize", 12);
        _expanded[ThingCategory.ITEM] = true;
        addEventListener(KeyboardEvent.KEY_DOWN, onTreeKeyDown);
        addEventListener(Event.CHANGE, listChange);
        addEventListener(RendererExistenceEvent.RENDERER_ADD, rendererAdded);
        Log.info("Tree list created");
    }

    private function rendererAdded(event:RendererExistenceEvent):void
    {
        var row:AssetLibraryRow = event.data as AssetLibraryRow;
        Log.info("Tree rendererAdd key=" + (row ? row.key : ""));
    }

    private function listChange(event:Event):void
    {
        if (_syncing)
        {
            Log.info("Tree list change ignored reason=sync");
            return;
        }
        var row:AssetLibraryRow = selectedItem as AssetLibraryRow;
        Log.info("Tree list change key=" + (row ? row.key : "")
            + " index=" + selectedIndex
            + " kind=" + (row ? (row.familyRoot ? "family" : (row.selectable ? "leaf" : "group")) : "empty"));
        if (!row)
            return;
        notifyClick(row, false);
    }

    public function get selectedCategory():String
    {
        return _selectedKey;
    }

    /**
     * Rebuild labels and counts. Highlights selectedKey. Does not request a list.
     */
    public function refresh(countOf:Function, selectedKey:String, query:String):void
    {
        _countOf = countOf;
        if (selectedKey && selectedKey.length > 0)
            _selectedKey = selectedKey;
        _query = query ? query : "";
        expandTo(_selectedKey);
        rebuild(false);
    }

    /** Highlight a DAT section without telling the host. */
    public function showCategory(key:String):void
    {
        if (!key || key.length == 0)
            key = ThingCategory.ITEM;
        _selectedKey = key;
        expandTo(key);
        rebuild(false);
    }

    /** Chevron toggles. A DAT-section row notifies the host once. */
    public function notifyClick(row:AssetLibraryRow, chevron:Boolean, reveal:Boolean = false):void
    {
        if (!row)
            return;
        var kind:String = row.familyRoot ? "family" : (row.selectable ? "leaf" : "group");
        if (chevron)
        {
            if (row.expandable)
            {
                _expanded[row.key] = !row.expanded;
                rebuild(false);
            }
            Log.info("Tree selection key=" + row.key + " kind=" + kind + " dropped reason=chevron");
            return;
        }
        if (!row.selectable)
        {
            if (row.expandable)
            {
                _expanded[row.key] = !row.expanded;
                rebuild(false);
            }
            Log.info("Tree selection key=" + row.key + " kind=group dropped reason=group");
            return;
        }
        var pick:String = row.key;
        if (row.familyRoot)
            pick = ThingCategory.resolveDatSection(row.key) || row.key;
        Log.info("Tree selection key=" + row.key + " kind=" + kind + " pick=" + pick);
        if (pick == _selectedKey)
        {
            Log.info("Tree selection key=" + pick + " dropped reason=same");
            return;
        }
        var opened:String = expansionSignature();
        _selectedKey = pick;
        expandTo(pick);
        if (reveal)
            _revealKey = pick;
        if (opened != expansionSignature())
            rebuild(false);
        else
            restyleRows();
        dispatchEvent(new Event("categoryPicked"));
    }

    private function onTreeKeyDown(event:KeyboardEvent):void
    {
        var row:AssetLibraryRow = rowAt(selectedIndex);
        if (event.keyCode == Keyboard.DOWN)
        {
            moveSelectable(1);
            event.stopPropagation();
        }
        else if (event.keyCode == Keyboard.UP)
        {
            moveSelectable(-1);
            event.stopPropagation();
        }
        else if (event.keyCode == Keyboard.RIGHT)
        {
            if (row && row.expandable && !row.expanded)
                notifyClick(row, true);
            event.stopPropagation();
        }
        else if (event.keyCode == Keyboard.LEFT)
        {
            if (row && row.expandable && row.expanded)
                notifyClick(row, true);
            event.stopPropagation();
        }
        else if (event.keyCode == Keyboard.ENTER || event.keyCode == Keyboard.SPACE)
        {
            if (row)
                notifyClick(row, row.expandable && !row.selectable);
            event.stopPropagation();
        }
    }

    private function moveSelectable(delta:int):void
    {
        var dp:ArrayList = dataProvider as ArrayList;
        if (!dp || dp.length == 0)
            return;
        var index:int = indexOfKey(_selectedKey);
        if (index < 0)
            index = selectedIndex;
        var i:int = index;
        while (true)
        {
            i += delta;
            if (i < 0 || i >= dp.length)
                return;
            var row:AssetLibraryRow = dp.getItemAt(i) as AssetLibraryRow;
            if (row && row.selectable)
            {
                notifyClick(row, false, true);
                return;
            }
        }
    }

    private function rowAt(index:int):AssetLibraryRow
    {
        var dp:ArrayList = dataProvider as ArrayList;
        if (!dp || index < 0 || index >= dp.length)
            return null;
        return dp.getItemAt(index) as AssetLibraryRow;
    }

    private function indexOfKey(key:String):int
    {
        var dp:ArrayList = dataProvider as ArrayList;
        if (!dp)
            return -1;
        for (var i:int = 0; i < dp.length; i++)
        {
            var row:AssetLibraryRow = dp.getItemAt(i) as AssetLibraryRow;
            if (row && row.key == key)
                return i;
        }
        return -1;
    }

    private function rebuild(dispatch:Boolean):void
    {
        if (!_scrollPending)
        {
            _scrollY = readScroll();
            _scrollPending = true;
            addEventListener(FlexEvent.UPDATE_COMPLETE, restoreScrollOnce);
        }
        var rows:Array = [];
        var roots:Vector.<CategoryNode> = CategoryRegistry.tree(DatProfile.POKEMYTH_333);
        var q:String = normalizedQuery();
        for (var i:uint = 0; i < roots.length; i++)
        {
            if (roots[i] && roots[i].showInSidebar)
                appendNode(rows, roots[i], 0, q, _selectedKey);
        }
        _syncing = true;
        dataProvider = new ArrayList(rows);
        var index:int = indexOfKey(_selectedKey);
        selectedIndex = index;
        writeScroll(_scrollY);
        _syncing = false;
        if (dispatch)
            dispatchEvent(new Event("categoryPicked"));
    }

    private function restoreScrollOnce(event:Event):void
    {
        removeEventListener(FlexEvent.UPDATE_COMPLETE, restoreScrollOnce);
        callLater(applyScrollLater);
    }

    private function applyScrollLater():void
    {
        if (dataGroup)
            dataGroup.validateNow();
        _scrollPending = false;
        _syncing = true;
        writeScroll(_scrollY);
        var index:int = indexOfKey(_selectedKey);
        if (selectedIndex != index)
            selectedIndex = index;
        if (_revealKey && index >= 0)
            ensureIndexIsVisible(index);
        _revealKey = null;
        _syncing = false;
    }

    private function readScroll():Number
    {
        if (!dataGroup)
            return 0;
        var y:Number = dataGroup.verticalScrollPosition;
        if (isNaN(y) || y < 0)
            return 0;
        return y;
    }

    private function writeScroll(y:Number):void
    {
        if (!dataGroup)
            return;
        if (isNaN(y) || y < 0)
            y = 0;
        dataGroup.verticalScrollPosition = y;
    }

    /** Selection color and folder icon. The flattened rows stay put. */
    private function restyleRows():void
    {
        var dp:ArrayList = dataProvider as ArrayList;
        if (!dp)
        {
            rebuild(false);
            return;
        }
        for (var i:int = 0; i < dp.length; i++)
        {
            var row:AssetLibraryRow = dp.getItemAt(i) as AssetLibraryRow;
            if (!row)
                continue;
            var node:CategoryNode = CategoryRegistry.nodeByKey(DatProfile.POKEMYTH_333, row.key);
            row.ancestor = _selectedKey && row.key != _selectedKey && nodeContains(node, _selectedKey);
            if (node)
                row.iconName = iconFor(node, row.expanded);
            dp.itemUpdated(row);
        }
        _syncing = true;
        var index:int = indexOfKey(_selectedKey);
        if (selectedIndex != index)
            selectedIndex = index;
        if (_revealKey && index >= 0)
            ensureIndexIsVisible(index);
        _revealKey = null;
        _syncing = false;
    }

    private function expansionSignature():String
    {
        var parts:Array = [];
        for (var key:String in _expanded)
        {
            if (_expanded[key] == true)
                parts.push(key);
        }
        parts.sort();
        return parts.join("|");
    }

    private function appendNode(rows:Array, node:CategoryNode, depth:int, query:String, selectedKey:String):uint
    {
        if (!node)
            return 0;
        var childRows:Array = [];
        var childCount:uint = 0;
        if (node.children)
        {
            for (var i:uint = 0; i < node.children.length; i++)
                childCount += appendNode(childRows, node.children[i], depth + 1, query, selectedKey);
        }
        var own:uint = 0;
        if (node.isDatSection && _countOf != null)
            own = uint(_countOf(node.key));
        var shown:uint = node.isGroup ? childCount : own;
        var label:String = rowLabel(node);
        var matched:Boolean = query.length == 0 || containsText(label, query) || containsText(node.key, query);
        if (query.length > 0 && !matched && childRows.length == 0)
            return 0;

        var expandable:Boolean = node.children && node.children.length > 0;
        var expanded:Boolean = false;
        if (expandable)
        {
            if (query.length > 0)
                expanded = true;
            else if (_expanded[node.key] !== undefined)
                expanded = _expanded[node.key] == true;
            else
                expanded = node.key == ThingCategory.ITEM;
        }
        var row:AssetLibraryRow = new AssetLibraryRow();
        row.key = node.key;
        row.label = label;
        row.tooltip = node.isDatSection ? ThingCategory.breadcrumb(node.key) : label;
        row.count = shown;
        row.depth = depth;
        row.expandable = expandable;
        row.expanded = expanded;
        row.selectable = node.isDatSection || node.showInSidebar;
        row.familyRoot = node.showInSidebar && !node.isDatSection;
        row.group = node.isGroup;
        row.ancestor = selectedKey && node.key != selectedKey && nodeContains(node, selectedKey);
        row.iconName = iconFor(node, expanded);
        rows.push(row);
        if (expanded)
        {
            for (var c:int = 0; c < childRows.length; c++)
                rows.push(childRows[c]);
        }
        return shown;
    }

    private function rowLabel(node:CategoryNode):String
    {
        if (node.showInSidebar)
            return ThingCategory.sidebarLabel(node.key);
        if (node.isGroup)
            return groupLabel(node.key);
        var crumb:String = ThingCategory.breadcrumb(node.key);
        if (!crumb)
            return node.key;
        var sep:int = crumb.lastIndexOf(" / ");
        if (sep >= 0 && sep + 3 < crumb.length)
            return crumb.substring(sep + 3);
        return crumb;
    }

    private function groupLabel(groupKey:String):String
    {
        var locKey:String = "itemFamilyGroup" + groupKey.charAt(0).toUpperCase() + groupKey.substring(1);
        var text:String = null;
        if (resourceManager)
            text = resourceManager.getString("strings", locKey);
        if (text && text != locKey)
            return text;
        var node:CategoryNode = CategoryRegistry.nodeByKey(DatProfile.POKEMYTH_333, groupKey);
        if (node && node.definition && node.definition.name)
            return node.definition.name;
        return groupKey;
    }

    private function iconFor(node:CategoryNode, expanded:Boolean):String
    {
        var branch:Boolean = node.showInSidebar || node.isGroup
            || (node.children != null && node.children.length > 0);
        if (!branch)
            return "file";
        var open:Boolean = expanded || (node.key == _selectedKey);
        return open ? "folder-open" : "folder";
    }

    private function nodeContains(node:CategoryNode, key:String):Boolean
    {
        if (!node || !node.children)
            return false;
        for (var i:uint = 0; i < node.children.length; i++)
        {
            var child:CategoryNode = node.children[i];
            if (child.key == key || nodeContains(child, key))
                return true;
        }
        return false;
    }

    private function expandTo(key:String):void
    {
        if (!key)
            return;
        var node:CategoryNode = CategoryRegistry.nodeByKey(DatProfile.POKEMYTH_333, key);
        while (node && node.parentKey && node.parentKey.length > 0)
        {
            _expanded[node.parentKey] = true;
            node = CategoryRegistry.nodeByKey(DatProfile.POKEMYTH_333, node.parentKey);
        }
    }

    private function normalizedQuery():String
    {
        if (!_query)
            return "";
        var q:String = _query.replace(/^\s+|\s+$/g, "").toLowerCase();
        if (q.length == 0)
            return "";
        if (q.charAt(0) == "#")
            return "";
        var numeric:String = q.replace(/[^0-9]/g, "");
        if (numeric.length > 0 && q == numeric)
            return "";
        return q;
    }

    private function containsText(value:String, query:String):Boolean
    {
        if (!value || !query)
            return false;
        return value.toLowerCase().indexOf(query) >= 0;
    }
}
}
