package ob.skins
{

import flash.display.DisplayObject;
import flash.events.MouseEvent;
import mx.graphics.SolidColor;

import spark.components.Label;
import spark.components.supportClasses.ItemRenderer;
import spark.primitives.Rect;

import nail.logging.Log;

import ob.components.AssetLibraryRow;
import ob.components.AssetLibraryTree;
import ob.theme.FAIcons;
import ob.theme.Theme;
import ob.ui.Motion;

/**
 * Library tree row: chevron, icon, label, count.
 * Hover fades. Selection is a gold border. Size is fixed.
 */
public class AssetLibraryTreeItemRenderer extends ItemRenderer
{
    private static var _created:int = 0;

    private var _hit:Rect;
    private var _chevron:Label;
    private var _icon:Label;
    private var _nameLabel:Label;
    private var _countLabel:Label;
    private var _hover:Number = 0;
    private var _row:AssetLibraryRow;

    public function AssetLibraryTreeItemRenderer()
    {
        super();
        autoDrawBackground = false;
        mouseEnabled = true;
        mouseChildren = true;
        minWidth = 1;
        height = 28;
        minHeight = 28;
        maxHeight = 28;
        _created++;
        Log.info("Tree renderer created n=" + _created);
        addEventListener(MouseEvent.ROLL_OVER, hoverOn);
        addEventListener(MouseEvent.ROLL_OUT, hoverOff);
    }

    override public function set data(value:Object):void
    {
        super.data = value;
        _row = value as AssetLibraryRow;
        Log.info("Tree renderer data key=" + (_row ? _row.key : "") + " kind=" + rowKind());
        if (!_chevron)
            return;
        applyRow();
        invalidateDisplayList();
    }

    override protected function createChildren():void
    {
        super.createChildren();
        _hit = new Rect();
        _hit.percentWidth = 100;
        _hit.percentHeight = 100;
        _hit.minWidth = 1;
        _hit.minHeight = 1;
        _hit.fill = new SolidColor(Theme.FIELD);
        addElement(_hit);
        _chevron = faLabel(true);
        _chevron.addEventListener(MouseEvent.MOUSE_DOWN, chevronDown);
        _icon = faLabel(false);
        _nameLabel = new Label();
        _nameLabel.setStyle("fontFamily", Theme.FONT_FAMILY);
        _nameLabel.setStyle("fontSize", 12);
        _nameLabel.setStyle("color", Theme.TEXT_PRIMARY);
        _nameLabel.setStyle("verticalAlign", "middle");
        _nameLabel.setStyle("paddingTop", 0);
        _nameLabel.setStyle("paddingBottom", 0);
        _nameLabel.maxDisplayedLines = 1;
        _nameLabel.mouseEnabled = false;
        _nameLabel.mouseChildren = false;
        addElement(_nameLabel);
        _countLabel = new Label();
        _countLabel.setStyle("fontFamily", Theme.FONT_FAMILY);
        _countLabel.setStyle("fontSize", 11);
        _countLabel.setStyle("color", Theme.TEXT_SECONDARY);
        _countLabel.setStyle("textAlign", "right");
        _countLabel.setStyle("verticalAlign", "middle");
        _countLabel.setStyle("paddingTop", 0);
        _countLabel.setStyle("paddingBottom", 0);
        _countLabel.maxDisplayedLines = 1;
        _countLabel.mouseEnabled = false;
        _countLabel.mouseChildren = false;
        addElement(_countLabel);
        applyRow();
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        super.updateDisplayList(unscaledWidth, unscaledHeight);
        graphics.clear();
        var w:Number = unscaledWidth;
        var h:Number = unscaledHeight;
        if (!(w >= 1) || !(h >= 1))
            return;

        if (_hit && _hit.fill is SolidColor)
            SolidColor(_hit.fill).color = Theme.FIELD;

        var selectedRow:Boolean = isSelectedRow();
        var ancestor:Boolean = _row && _row.ancestor && !selectedRow;
        if (selectedRow)
        {
            graphics.beginFill(Theme.ACCENT, 0.18);
            graphics.drawRect(0, 0, w, h);
            graphics.endFill();
            graphics.beginFill(Theme.ACCENT, 1);
            graphics.drawRect(0, 0, 3, h);
            graphics.endFill();
        }
        else if (_hover > 0)
        {
            graphics.beginFill(Theme.HOVER, 0.9 * _hover);
            graphics.drawRect(0, 0, w, h);
            graphics.endFill();
        }
        var mark:int = libraryTree() ? libraryTree().dropMark(_row) : 0;
        if (mark == 1)
        {
            graphics.beginFill(Theme.ACCENT, 0.28);
            graphics.drawRect(0, 0, w, h);
            graphics.endFill();
            graphics.lineStyle(2, Theme.ACCENT, 1);
            graphics.drawRect(1, 1, Math.max(0, w - 2), Math.max(0, h - 2));
        }
        else if (mark == 2)
        {
            graphics.lineStyle(2, 0xE23B3B, 1);
            graphics.drawRect(1, 1, Math.max(0, w - 2), Math.max(0, h - 2));
        }
        var depth:int = _row ? _row.depth : 0;
        if (ancestor && depth > 0)
        {
            graphics.beginFill(Theme.ACCENT, 1);
            graphics.drawCircle(Math.max(3, 4 + depth * 14 - 6), h * 0.5, 2);
            graphics.endFill();
        }

        var x:Number = 4 + depth * 14;
        if (x < 0)
            x = 0;
        var line:Number = lineHeight(_icon, h);
        var y:Number = (h - line) * 0.5;
        if (y < 0)
            y = 0;
        layoutLabel(_chevron, x, y, 16, line);
        x += 16;
        layoutLabel(_icon, x, y, 18, line);
        x += 18;
        var countW:Number = 48;
        var countX:Number = w - 4 - countW;
        if (countX < 0)
            countX = 0;
        var nameW:Number = countX - x - 6;
        if (nameW < 1)
            nameW = 1;
        layoutLabel(_nameLabel, x, y, nameW, line);
        layoutLabel(_countLabel, countX, y, countW, line);
    }

    /** Shared line box so name, count, chevron and icon share one vertical center. */
    private function lineHeight(sample:Label, rowHeight:Number):Number
    {
        var measured:Number = sample ? sample.measuredHeight : 0;
        if (!(measured >= 1) || measured > rowHeight)
            measured = rowHeight;
        return measured;
    }

    private function faLabel(tips:Boolean):Label
    {
        var label:Label = new Label();
        label.setStyle("fontFamily", Theme.FONT_AWESOME);
        label.setStyle("fontSize", 14);
        label.setStyle("verticalAlign", "middle");
        label.setStyle("paddingTop", 0);
        label.setStyle("paddingBottom", 0);
        label.maxDisplayedLines = 1;
        label.setStyle("color", Theme.TEXT_SECONDARY);
        label.mouseEnabled = tips;
        label.mouseChildren = false;
        addElement(label);
        return label;
    }

    private function layoutLabel(label:Label, x:Number, y:Number, w:Number, h:Number):void
    {
        if (!label)
            return;
        if (!(w >= 1))
            w = 1;
        if (!(h >= 1))
            h = 1;
        if (!(x >= 0))
            x = 0;
        // explicit width, not setActualSize: Label composes from explicitWidth.
        // setActualSize leaves explicitWidth NaN, so the next measure collapses to "...".
        label.x = x;
        label.y = y;
        if (label.width != w)
            label.width = w;
        if (label.height != h)
            label.height = h;
    }

    private function applyRow():void
    {
        if (!_chevron)
            return;
        if (!_row)
        {
            _chevron.text = "";
            _icon.text = "";
            _nameLabel.text = "";
            _countLabel.text = "";
            toolTip = null;
            return;
        }
        if (_row.expandable)
        {
            _chevron.text = FAIcons.glyph(_row.expanded ? "chevron-down" : "chevron-right");
            _chevron.toolTip = _row.expanded ? "Collapse" : "Expand";
        }
        else
        {
            _chevron.text = "";
            _chevron.toolTip = null;
        }
        var selectedRow:Boolean = isSelectedRow();
        var tint:uint = selectedRow ? Theme.ACCENT : Theme.TEXT_SECONDARY;
        _icon.text = FAIcons.glyph(_row.iconName);
        _icon.setStyle("color", tint);
        _nameLabel.text = _row.label;
        if (selectedRow)
            _nameLabel.setStyle("color", Theme.ACCENT);
        else if (_row.ancestor)
            _nameLabel.setStyle("color", Theme.TEXT_PRIMARY);
        else
            _nameLabel.setStyle("color", _row.selectable ? Theme.TEXT_PRIMARY : Theme.TEXT_SECONDARY);
        _countLabel.text = String(_row.count);
        _countLabel.setStyle("color", tint);
        toolTip = _row.tooltip;
        invalidateDisplayList();
    }

    private function isSelectedRow():Boolean
    {
        var tree:AssetLibraryTree = libraryTree();
        return tree != null && _row != null && tree.highlightKey == _row.key;
    }

    private function hoverOn(event:MouseEvent):void
    {
        fade(1);
    }

    private function hoverOff(event:MouseEvent):void
    {
        fade(0);
    }

    private function fade(to:Number):void
    {
        var from:Number = _hover;
        Motion.play(Motion.HOVER_MS, function(t:Number):void
        {
            _hover = from + (to - from) * t;
            if (stage)
                invalidateDisplayList();
        });
    }

    private function chevronDown(event:MouseEvent):void
    {
        var key:String = _row ? _row.key : "";
        Log.info("Tree chevron mouseDown key=" + key + " kind=" + rowKind()
            + " target=" + (event.target ? event.target : ""));
        event.stopImmediatePropagation();
        var tree:AssetLibraryTree = libraryTree();
        if (tree)
            tree.holdListChange();
        if (!tree || !_row)
        {
            Log.info("Tree chevron mouseDown key=" + key + " dropped reason=no-list");
            return;
        }
        tree.notifyClick(_row, true);
    }

    private function rowKind():String
    {
        if (!_row)
            return "empty";
        if (_row.familyRoot)
            return "family";
        if (_row.selectable)
            return "leaf";
        return "group";
    }

    private function libraryTree():AssetLibraryTree
    {
        var node:DisplayObject = this;
        while (node)
        {
            if (node is AssetLibraryTree)
                return node as AssetLibraryTree;
            node = node.parent;
        }
        return null;
    }

}
}
