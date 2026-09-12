/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Hierarchical item-family picker row: group headers vs first-class DAT leaves.
*/

package otlib.components.renders
{
    import flash.events.MouseEvent;

    import mx.graphics.SolidColor;
    import mx.graphics.SolidColorStroke;

    import spark.components.Group;
    import spark.components.Label;
    import spark.components.supportClasses.ItemRenderer;
    import spark.primitives.Rect;

    import otlib.things.ItemSubCategory;

    [ResourceBundle("strings")]
    public class ItemFamilyPickerRenderer extends ItemRenderer
    {
        public static const HEIGHT_HEADER:Number = 18;
        public static const HEIGHT_LEAF:Number = 22;
        public static const HEIGHT_SEPARATOR:Number = 6;

        private static const COLOR_HEADER_BG:uint = 0x383838;
        private static const COLOR_LEAF_BG:uint = 0x4A4A4A;
        private static const COLOR_SEPARATOR_BG:uint = 0x3F3F3F;
        private static const COLOR_HOVER:uint = 0x2A5A78;
        private static const COLOR_SELECTED:uint = 0x156692;
        private static const COLOR_ACCENT:uint = 0x69BEEF;
        private static const COLOR_RULE:uint = 0x2A2A2A;
        private static const COLOR_HEADER_TEXT:uint = 0x9A9A9A;
        private static const COLOR_TITLE:uint = 0xE8E8E8;
        private static const COLOR_COUNT:uint = 0xB8B8B8;
        private static const COLOR_ID_HINT:uint = 0x7EC8E3;
        private static const COLOR_SECTION:uint = 0xC4A35A;
        private static const COLOR_BADGE_BG:uint = 0x2A2A2A;
        private static const COLOR_BADGE_BORDER:uint = 0x5A5A5A;

        private var _fill:Rect;
        private var _rule:Rect;
        private var _accent:Rect;
        private var _title:Label;
        private var _count:Label;
        private var _idBadge:Group;
        private var _idBadgeLabel:Label;
        private var _sectionBadge:Group;
        private var _sectionBadgeLabel:Label;
        private var _hovered:Boolean;
        private var _kind:String = ItemSubCategory.KIND_LEAF;

        public function ItemFamilyPickerRenderer()
        {
            super();
            autoDrawBackground = false;
            percentWidth = 100;
            height = HEIGHT_LEAF;
            minHeight = HEIGHT_LEAF;
            addEventListener(MouseEvent.ROLL_OVER, rollOverHandler);
            addEventListener(MouseEvent.ROLL_OUT, rollOutHandler);
        }

        override protected function createChildren():void
        {
            super.createChildren();

            _fill = new Rect();
            _fill.left = 0;
            _fill.right = 0;
            _fill.top = 0;
            _fill.bottom = 0;
            _fill.fill = new SolidColor(COLOR_LEAF_BG);
            addElement(_fill);

            _rule = new Rect();
            _rule.fill = new SolidColor(COLOR_RULE);
            addElement(_rule);

            _accent = new Rect();
            _accent.fill = new SolidColor(COLOR_ACCENT);
            addElement(_accent);

            _title = new Label();
            _title.maxDisplayedLines = 1;
            _title.mouseEnabled = false;
            _title.mouseChildren = false;
            addElement(_title);

            _count = new Label();
            _count.maxDisplayedLines = 1;
            _count.mouseEnabled = false;
            _count.mouseChildren = false;
            _count.setStyle("fontSize", 10);
            _count.setStyle("color", COLOR_COUNT);
            addElement(_count);

            _idBadge = makeBadge(COLOR_ID_HINT);
            _idBadgeLabel = _idBadge.getElementAt(1) as Label;
            addElement(_idBadge);

            _sectionBadge = makeBadge(COLOR_SECTION);
            _sectionBadgeLabel = _sectionBadge.getElementAt(1) as Label;
            addElement(_sectionBadge);

            applyData();
        }

        private function makeBadge(labelColor:uint):Group
        {
            var badge:Group = new Group();
            badge.mouseEnabled = false;
            badge.mouseChildren = false;

            var fill:Rect = new Rect();
            fill.left = 0;
            fill.right = 0;
            fill.top = 0;
            fill.bottom = 0;
            fill.fill = new SolidColor(COLOR_BADGE_BG);
            fill.stroke = new SolidColorStroke(COLOR_BADGE_BORDER, 1);
            badge.addElement(fill);

            var label:Label = new Label();
            label.left = 4;
            label.right = 4;
            label.verticalCenter = 0;
            label.maxDisplayedLines = 1;
            label.mouseEnabled = false;
            label.setStyle("fontSize", 9);
            label.setStyle("color", labelColor);
            badge.addElement(label);
            return badge;
        }

        override public function set data(value:Object):void
        {
            super.data = value;
            _kind = (value && value.kind) ? String(value.kind) : ItemSubCategory.KIND_LEAF;
            applyData();
            invalidateDisplayList();
        }

        override public function set selected(value:Boolean):void
        {
            super.selected = value;
            invalidateDisplayList();
        }

        private function applyData():void
        {
            var row:Object = data;
            var isHeader:Boolean = _kind == ItemSubCategory.KIND_HEADER;
            var isSeparator:Boolean = _kind == ItemSubCategory.KIND_SEPARATOR;
            var isLeaf:Boolean = !isHeader && !isSeparator;

            height = isSeparator ? HEIGHT_SEPARATOR : (isHeader ? HEIGHT_HEADER : HEIGHT_LEAF);
            minHeight = height;
            mouseEnabled = isLeaf;
            mouseChildren = false;
            buttonMode = isLeaf;

            if (!_title)
                return;

            if (isSeparator)
            {
                _title.text = "";
                _count.text = "";
                _idBadgeLabel.text = "";
                _sectionBadgeLabel.text = "";
                _title.visible = _count.visible = false;
                _idBadge.visible = _sectionBadge.visible = false;
                _accent.visible = false;
                _rule.visible = true;
                return;
            }

            _title.visible = true;
            _title.text = isHeader ? String(row.title ? row.title : row.label).toUpperCase() : String(row.title ? row.title : row.label);
            _title.setStyle("fontSize", isHeader ? 9 : 11);
            _title.setStyle("fontWeight", isHeader ? "bold" : "normal");
            _title.setStyle("color", isHeader ? COLOR_HEADER_TEXT : COLOR_TITLE);

            var hasCount:Boolean = row && row.hasCount;
            _count.visible = hasCount;
            _count.includeInLayout = hasCount;
            _count.text = hasCount ? String(row.count) : "";

            var idHint:String = row && row.idHint ? String(row.idHint) : "";
            _idBadge.visible = isLeaf && idHint.length > 0;
            _idBadgeLabel.text = idHint;

            var sectionHint:String = row && row.sectionHint ? String(row.sectionHint) : "";
            _sectionBadge.visible = isLeaf && sectionHint.length > 0;
            _sectionBadgeLabel.text = sectionHint;

            _accent.visible = isLeaf;
            _rule.visible = isHeader;
        }

        private function rollOverHandler(event:MouseEvent):void
        {
            _hovered = true;
            invalidateDisplayList();
        }

        private function rollOutHandler(event:MouseEvent):void
        {
            _hovered = false;
            invalidateDisplayList();
        }

        override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            super.updateDisplayList(unscaledWidth, unscaledHeight);
            if (!_fill)
                return;

            var isHeader:Boolean = _kind == ItemSubCategory.KIND_HEADER;
            var isSeparator:Boolean = _kind == ItemSubCategory.KIND_SEPARATOR;
            var isLeaf:Boolean = !isHeader && !isSeparator;

            var bg:uint = COLOR_LEAF_BG;
            if (isSeparator)
                bg = COLOR_SEPARATOR_BG;
            else if (isHeader)
                bg = COLOR_HEADER_BG;
            else if (selected)
                bg = COLOR_SELECTED;
            else if (_hovered)
                bg = COLOR_HOVER;
            SolidColor(_fill.fill).color = bg;

            var grouped:Boolean = data && data.grouped;
            var accentX:Number = grouped ? 10 : 2;
            _accent.x = accentX;
            _accent.y = 3;
            _accent.width = 3;
            _accent.height = Math.max(0, unscaledHeight - 6);
            _accent.visible = isLeaf;

            _rule.x = 0;
            _rule.y = 0;
            _rule.width = unscaledWidth;
            _rule.height = 1;
            _rule.visible = isHeader || isSeparator;

            if (isSeparator)
                return;

            var right:Number = unscaledWidth - 6;
            var badgeH:Number = 14;
            var badgeY:Number = Math.round((unscaledHeight - badgeH) / 2);

            if (_sectionBadge.visible)
            {
                _sectionBadgeLabel.validateNow();
                var sw:Number = Math.ceil(_sectionBadgeLabel.getPreferredBoundsWidth()) + 8;
                sw = Math.max(sw, 28);
                _sectionBadge.setLayoutBoundsSize(sw, badgeH);
                _sectionBadge.setLayoutBoundsPosition(right - sw, badgeY);
                right -= sw + 4;
            }

            if (_idBadge.visible)
            {
                _idBadgeLabel.validateNow();
                var iw:Number = Math.ceil(_idBadgeLabel.getPreferredBoundsWidth()) + 8;
                iw = Math.max(iw, 36);
                _idBadge.setLayoutBoundsSize(iw, badgeH);
                _idBadge.setLayoutBoundsPosition(right - iw, badgeY);
                right -= iw + 6;
            }

            if (_count.visible)
            {
                _count.validateNow();
                var cw:Number = Math.ceil(_count.getPreferredBoundsWidth());
                cw = Math.max(cw, 12);
                _count.setLayoutBoundsSize(cw, unscaledHeight);
                _count.setLayoutBoundsPosition(right - cw, 0);
                right -= cw + 8;
            }

            var titleX:Number = isLeaf ? (grouped ? 16 : 8) : 8;
            var titleW:Number = Math.max(0, right - titleX);
            _title.setLayoutBoundsSize(titleW, unscaledHeight);
            _title.setLayoutBoundsPosition(titleX, 0);
        }
    }
}
