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
    private var _highlightKey:String = ThingCategory.ITEM;
    private var _ignoreListChange:Boolean = false;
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
        if (_ignoreListChange)
        {
            _ignoreListChange = false;
            Log.info("Tree list change ignored reason=chevron");
            return;
        }
        if (!row)
            return;
        notifyClick(row, false);
    }

    public function get highlightKey():String
    {
        return _highlightKey ? _highlightKey : _selectedKey;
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
        var nextQuery:String = query ? query : "";
        var queryChanged:Boolean = nextQuery != (_query ? _query : "");
        _query = nextQuery;
        noteSelection(selectedKey);
        if (queryChanged || !(dataProvider is ArrayList))
            rebuild(false);
        else
            syncInPlace();
    }

    /** Highlight a DAT section without telling the host. */
    public function showCategory(key:String):void
    {
        if (!key || key.length == 0)
            key = ThingCategory.ITEM;
        noteSelection(key);
        if (!(dataProvider is ArrayList) || normalizedQuery().length > 0)
            rebuild(false);
        else
            syncInPlace();
    }

    /**
     * Group and root: toggle and select. Leaf: select only.
     * The chevron is the same toggle.
     */
    public function notifyClick(row:AssetLibraryRow, chevron:Boolean, reveal:Boolean = false):void
    {
        if (!row)
            return;
        var kind:String = row.familyRoot ? "family" : (row.selectable ? "leaf" : "group");
        if (row.expandable && !reveal)
            _expanded[row.key] = !row.expanded;
        var pick:String = ThingCategory.resolveDatSection(row.key) || row.key;
        Log.info("Tree selection key=" + row.key + " kind=" + kind
            + " pick=" + pick + (chevron ? " via=chevron" : ""));
        var previousHighlight:String = highlightKey;
        var previousPick:String = _selectedKey;
        _highlightKey = row.key;
        _selectedKey = pick;
        if (reveal)
            _revealKey = row.key;
        if (!(dataProvider is ArrayList))
            rebuild(false);
        else
            syncInPlace();
        if (pick != previousPick)
            dispatchEvent(new Event("categoryPicked"));
        else if (previousHighlight != row.key)
            Log.info("Tree selection key=" + pick + " kept reason=same-section");
    }

    public function holdListChange():void
    {
        _ignoreListChange = true;
        callLater(clearListHold);
    }

    private function clearListHold():void
    {
        _ignoreListChange = false;
    }

    /** Keep the clicked row when the host echoes the same DAT section. */
    private function noteSelection(key:String):void
    {
        if (!key || key.length == 0)
            return;
        var incoming:String = ThingCategory.resolveDatSection(key) || key;
        var current:String = ThingCategory.resolveDatSection(_selectedKey) || _selectedKey;
        if (incoming == current)
            return;
        _selectedKey = incoming;
        _highlightKey = key;
        expandTo(key);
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
        var index:int = indexOfKey(highlightKey);
        if (index < 0)
            index = selectedIndex;
        var i:int = index;
        while (true)
        {
            i += delta;
            if (i < 0 || i >= dp.length)
                return;
            var row:AssetLibraryRow = dp.getItemAt(i) as AssetLibraryRow;
            if (row)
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
                appendNode(rows, roots[i], 0, q, highlightKey);
        }
        _syncing = true;
        dataProvider = new ArrayList(rows);
        var index:int = indexOfKey(highlightKey);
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
        var index:int = indexOfKey(highlightKey);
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

    /** Insert or remove child rows. Does not replace dataProvider. */
    private function syncInPlace():void
    {
        var dp:ArrayList = dataProvider as ArrayList;
        if (!dp)
        {
            rebuild(false);
            return;
        }
        _syncing = true;
        var i:int = 0;
        while (i < dp.length)
        {
            var row:AssetLibraryRow = dp.getItemAt(i) as AssetLibraryRow;
            if (!row)
            {
                i++;
                continue;
            }
            var want:Boolean = wantsOpen(row);
            var node:CategoryNode = CategoryRegistry.nodeByKey(DatProfile.POKEMYTH_333, row.key);
            var next:AssetLibraryRow = (i + 1 < dp.length) ? dp.getItemAt(i + 1) as AssetLibraryRow : null;
            var hasChild:Boolean = next != null && next.depth > row.depth;
            if (want && row.expandable && !hasChild)
            {
                paintRow(dp, row, node, false);
                i += insertChildRows(dp, i, row) + 1;
                continue;
            }
            if (!want && hasChild)
                removeDescendants(dp, i, row.depth);
            paintRow(dp, row, node, false);
            i++;
        }
        var index:int = indexOfKey(highlightKey);
        if (selectedIndex != index)
            selectedIndex = index;
        if (_revealKey && index >= 0)
            ensureIndexIsVisible(index);
        _revealKey = null;
        _syncing = false;
    }

    private function wantsOpen(row:AssetLibraryRow):Boolean
    {
        if (!row || !row.expandable)
            return false;
        if (normalizedQuery().length > 0)
            return true;
        if (_expanded[row.key] !== undefined)
            return _expanded[row.key] == true;
        return row.key == ThingCategory.ITEM;
    }

    private function insertChildRows(dp:ArrayList, index:int, row:AssetLibraryRow):int
    {
        var node:CategoryNode = CategoryRegistry.nodeByKey(DatProfile.POKEMYTH_333, row.key);
        if (!node || !node.children)
            return 0;
        var childRows:Array = [];
        var q:String = normalizedQuery();
        for (var i:uint = 0; i < node.children.length; i++)
            appendNode(childRows, node.children[i], row.depth + 1, q, highlightKey);
        for (var c:int = 0; c < childRows.length; c++)
            dp.addItemAt(childRows[c], index + 1 + c);
        return childRows.length;
    }

    private function removeDescendants(dp:ArrayList, index:int, depth:int):void
    {
        var at:int = index + 1;
        while (at < dp.length)
        {
            var child:AssetLibraryRow = dp.getItemAt(at) as AssetLibraryRow;
            if (!child || child.depth <= depth)
                break;
            dp.removeItemAt(at);
        }
    }

    private function paintRow(dp:ArrayList, row:AssetLibraryRow, node:CategoryNode, force:Boolean):void
    {
        var open:Boolean = wantsOpen(row);
        var ancestor:Boolean = false;
        var icon:String = row.iconName;
        var count:uint = row.count;
        if (node)
        {
            ancestor = highlightKey && row.key != highlightKey && nodeContains(node, highlightKey);
            icon = iconFor(node, open);
            count = countFor(node);
        }
        var changed:Boolean = force || row.expanded != open || row.ancestor != ancestor
            || row.iconName != icon || row.count != count;
        row.expanded = open;
        row.ancestor = ancestor;
        row.iconName = icon;
        row.count = count;
        if (changed)
            dp.itemUpdated(row);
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

    private function countFor(node:CategoryNode):uint
    {
        if (!node)
            return 0;
        var childCount:uint = 0;
        if (node.children)
        {
            for (var i:uint = 0; i < node.children.length; i++)
                childCount += countFor(node.children[i]);
        }
        var own:uint = 0;
        if (node.isDatSection && _countOf != null)
            own = uint(_countOf(node.key));
        return node.isGroup ? childCount : own;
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
        var open:Boolean = expanded || (node.key == highlightKey);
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
