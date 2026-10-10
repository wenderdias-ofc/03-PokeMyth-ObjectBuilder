package ob.skins
{

import flash.display.DisplayObject;
import flash.events.MouseEvent;

import spark.components.Label;
import spark.components.supportClasses.ItemRenderer;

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
        mouseChildren = false;
        minWidth = 1;
        minHeight = 1;
        addEventListener(MouseEvent.ROLL_OVER, hoverOn);
        addEventListener(MouseEvent.ROLL_OUT, hoverOff);
        addEventListener(MouseEvent.MOUSE_DOWN, mouseDownCapture, true);
    }

    override public function set data(value:Object):void
    {
        super.data = value;
        _row = value as AssetLibraryRow;
        if (!_chevron)
            return;
        applyRow();
    }

    override protected function createChildren():void
    {
        super.createChildren();
        _chevron = faLabel(true);
        _icon = faLabel(false);
        _nameLabel = new Label();
        _nameLabel.setStyle("fontFamily", Theme.FONT_FAMILY);
        _nameLabel.setStyle("fontSize", 12);
        _nameLabel.setStyle("color", Theme.TEXT_PRIMARY);
        _nameLabel.mouseEnabled = false;
        _nameLabel.mouseChildren = false;
        addElement(_nameLabel);
        _countLabel = new Label();
        _countLabel.setStyle("fontFamily", Theme.FONT_FAMILY);
        _countLabel.setStyle("fontSize", 11);
        _countLabel.setStyle("color", Theme.TEXT_SECONDARY);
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

        graphics.beginFill(Theme.FIELD, 1);
        graphics.drawRect(0, 0, w, h);
        graphics.endFill();

        var selectedRow:Boolean = isSelectedRow();
        if (selectedRow)
        {
            graphics.beginFill(Theme.SELECTION, 1);
            graphics.drawRect(0, 0, w, h);
            graphics.endFill();
        }
        else if (_hover > 0)
        {
            graphics.beginFill(Theme.HOVER, 0.9 * _hover);
            graphics.drawRect(0, 0, w, h);
            graphics.endFill();
        }
        if (selectedRow)
        {
            graphics.lineStyle(1, Theme.ACCENT, 1, true);
            graphics.drawRect(0.5, 0.5, Math.max(1, w - 1), Math.max(1, h - 1));
        }

        var depth:int = _row ? _row.depth : 0;
        var x:Number = 4 + depth * 14;
        if (x < 0)
            x = 0;
        layoutLabel(_chevron, x, 0, 16, h);
        x += 16;
        layoutLabel(_icon, x, 0, 16, h);
        x += 18;
        var countW:Number = 36;
        if (_countLabel)
            countW = Math.max(28, _countLabel.getExplicitOrMeasuredWidth());
        var nameW:Number = w - x - countW - 6;
        if (nameW < 1)
            nameW = 1;
        layoutLabel(_nameLabel, x, 0, nameW, h);
        layoutLabel(_countLabel, w - countW - 4, 0, countW, h);
    }

    private function faLabel(tips:Boolean):Label
    {
        var label:Label = new Label();
        label.setStyle("fontFamily", Theme.FONT_AWESOME);
        label.setStyle("fontSize", 12);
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
        label.move(x, Math.max(0, (h - 16) * 0.5));
        label.setActualSize(w, 16);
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
        _icon.text = FAIcons.glyph(_row.iconName);
        _icon.setStyle("color", _row.group ? Theme.TEXT_SECONDARY : Theme.ACCENT);
        _nameLabel.text = _row.label;
        _nameLabel.setStyle("color", _row.selectable ? Theme.TEXT_PRIMARY : Theme.TEXT_SECONDARY);
        _countLabel.text = String(_row.count);
        toolTip = _row.tooltip;
        invalidateDisplayList();
    }

    private function isSelectedRow():Boolean
    {
        var tree:AssetLibraryTree = libraryTree();
        return tree != null && _row != null && _row.selectable && ! _row.familyRoot
            && tree.selectedCategory == _row.key;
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

    private function mouseDownCapture(event:MouseEvent):void
    {
        var key:String = _row ? _row.key : "";
        var kind:String = rowKind();
        Log.info("Tree row mouseDown key=" + key + " kind=" + kind + " x=" + mouseX);
        if (!_row)
        {
            Log.info("Tree row mouseDown dropped reason=no-row");
            return;
        }
        event.stopImmediatePropagation();
        var tree:AssetLibraryTree = libraryTree();
        if (!tree)
        {
            Log.info("Tree row mouseDown key=" + key + " dropped reason=no-list");
            return;
        }
        var chevron:Boolean = _row.expandable && mouseX <= chevronRight();
        Log.info("Tree row mouseDown key=" + key + " kind=" + kind
            + " list=found chevron=" + chevron);
        tree.notifyClick(_row, chevron);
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

    private function chevronRight():Number
    {
        var depth:int = _row ? _row.depth : 0;
        return 4 + depth * 14 + 16;
    }
}
}
