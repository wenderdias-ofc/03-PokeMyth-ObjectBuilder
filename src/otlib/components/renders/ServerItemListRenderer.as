/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.components.renders
{
    import flash.events.MouseEvent;

    import mx.graphics.BitmapFillMode;
    import mx.graphics.SolidColor;
    import mx.graphics.SolidColorStroke;

    import spark.components.Label;
    import spark.components.supportClasses.ItemRenderer;
    import spark.primitives.BitmapImage;
    import spark.primitives.Ellipse;
    import spark.primitives.Rect;

    import ob.theme.Theme;

    import nail.logging.Log;
    import nail.utils.isNullOrEmpty;

    import otlib.components.ListBase;
    import otlib.utils.ServerItemListItem;

    [ResourceBundle("strings")]
    public class ServerItemListRenderer extends ItemRenderer
    {
        private var _imageDisplay:BitmapImage;
        private var _labelDisplay:Label;
        private var _clientIdLabel:Label;
        private var _hovered:Boolean = false;
        private var _dirtyDot:Ellipse;

        private var _fill:Rect;
        private var _border:Rect;
        private var _imageBackground:Rect;

        private static const COLOR_NORMAL:uint = 0x1E1E22;
        private static const COLOR_HOVERED:uint = 0x232328;
        private static const COLOR_SELECTED:uint = 0x3A3214;
        private static const COLOR_BORDER:uint = 0x2A2A2F;
        private static const COLOR_IMAGE_BG:uint = 0x1E1E22;

        public function ServerItemListRenderer()
        {
            width = 100;
            height = 36;

            _fill = new Rect();
            _fill.left = 0;
            _fill.right = 0;
            _fill.top = 0;
            _fill.bottom = 0;
            _fill.fill = new SolidColor(COLOR_NORMAL);
            addElement(_fill);

            _border = new Rect();
            _border.left = 0;
            _border.right = 0;
            _border.top = 0;
            _border.bottom = 0;
            _border.stroke = new SolidColorStroke(COLOR_BORDER, 1);
            addElement(_border);

            _imageBackground = new Rect();
            _imageBackground.left = 4;
            _imageBackground.top = 4;
            _imageBackground.width = 32;
            _imageBackground.height = 32;
            _imageBackground.fill = new SolidColor(COLOR_IMAGE_BG, 0);
            addElement(_imageBackground);

            _imageDisplay = new BitmapImage();
            _imageDisplay.left = 4;
            _imageDisplay.top = 4;
            _imageDisplay.width = 32;
            _imageDisplay.height = 32;
            _imageDisplay.smooth = false;
            _imageDisplay.fillMode = BitmapFillMode.CLIP;
            addElement(_imageDisplay);

            _labelDisplay = new Label();
            _labelDisplay.left = 42;
            _labelDisplay.right = 16;
            _labelDisplay.top = 6;
            _labelDisplay.mouseChildren = false;
            _labelDisplay.mouseEnabled = false;
            addElement(_labelDisplay);

            _clientIdLabel = new Label();
            _clientIdLabel.left = 42;
            _clientIdLabel.right = 16;

            _dirtyDot = new Ellipse();
            _dirtyDot.width = 8;
            _dirtyDot.height = 8;
            _dirtyDot.right = 6;
            _dirtyDot.verticalCenter = 0;
            _dirtyDot.fill = new SolidColor(Theme.ACCENT);
            _dirtyDot.visible = false;
            addElement(_dirtyDot);
            _clientIdLabel.bottom = 6;
            _clientIdLabel.setStyle("fontSize", 9);
            _clientIdLabel.setStyle("color", 0xAAAAAA);
            _clientIdLabel.mouseChildren = false;
            _clientIdLabel.mouseEnabled = false;
            addElement(_clientIdLabel);

            this.addEventListener(MouseEvent.ROLL_OVER, rollOverHandler);
            this.addEventListener(MouseEvent.ROLL_OUT, rollOutHandler);
            // Do not assign contextMenu here — empty ContextMenu blocks the List's menu.
            // Right-click uses InteractiveObject inheritance up to serverItemList.contextMenu.
            this.addEventListener(MouseEvent.RIGHT_MOUSE_DOWN, rightMouseDownHandler);
        }

        protected function rightMouseDownHandler(event:MouseEvent):void
        {
            if (!(owner is ListBase) || itemIndex < 0)
                return;

            var list:ListBase = ListBase(owner);
            var indices:Vector.<int> = list.selectedIndices;
            if (!indices || indices.indexOf(itemIndex) == -1)
                list.selectedIndex = itemIndex;
        }

        protected function rollOverHandler(event:MouseEvent):void
        {
            _hovered = true;
            invalidateDisplayList();
        }

        protected function rollOutHandler(event:MouseEvent):void
        {
            _hovered = false;
            invalidateDisplayList();
        }

        override public function set selected(value:Boolean):void
        {
            super.selected = value;
            invalidateDisplayList();
        }

        override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            super.updateDisplayList(unscaledWidth, unscaledHeight);

            var color:uint = COLOR_NORMAL;
            if (selected)
                color = COLOR_SELECTED;
            else if (_hovered)
                color = COLOR_HOVERED;

            if (_fill && _fill.fill is SolidColor)
            {
                SolidColor(_fill.fill).color = color;
                SolidColor(_fill.fill).alpha = color == COLOR_NORMAL ? 0 : 1;
            }
            if (_border && _border.stroke is SolidColorStroke)
            {
                var stroke:SolidColorStroke = SolidColorStroke(_border.stroke);
                stroke.color = selected ? 0xF5C518 : COLOR_BORDER;
                stroke.weight = 1;
            }
        }

        override public function set data(value:Object):void
        {
            super.data = value;
            _hovered = false;

            var item:ServerItemListItem = value as ServerItemListItem;
            if (!item)
                return;

            var displayText:String = item.serverId.toString();
            if (!isNullOrEmpty(item.name))
                displayText = item.serverId + " - " + item.name;
            _labelDisplay.text = displayText;
            _labelDisplay.setStyle("color", item.outOfSync ? 0xFF6666 : 0xFFFFFF);

            _clientIdLabel.text = resourceManager.getString("strings", "clientId") + ": " + item.clientId;
            _clientIdLabel.setStyle("color", item.outOfSync ? 0xFF6666 : 0xAAAAAA);
            if (_dirtyDot)
                _dirtyDot.visible = item.dirty;

            try
            {
                _imageDisplay.source = item.getBitmap();
            }
            catch (error:Error)
            {
                Log.error(error.message, error.getStackTrace(), error.errorID);
            }
        }
    }
}
