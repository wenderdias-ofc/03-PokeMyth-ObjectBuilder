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
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    import flash.display.PixelSnapping;
    import flash.geom.Matrix;
    import flash.events.Event;
    import flash.ui.ContextMenu;
    import flash.events.MouseEvent;

    import mx.events.FlexEvent;
    import mx.graphics.SolidColor;
    import mx.graphics.SolidColorStroke;

    import spark.components.Label;
    import spark.components.supportClasses.ItemRenderer;
    import spark.core.SpriteVisualElement;
    import spark.primitives.Rect;

    import nail.logging.Log;

    import ob.theme.Theme;

    import otlib.components.ListBase;
    import otlib.components.ThingList;
    import otlib.core.otlib_internal;
    import otlib.things.ThingType;
    import otlib.utils.LayoutFaultLog;
    import otlib.utils.ThingListItem;

    use namespace otlib_internal;

    [ResourceBundle("strings")]
    public class ThingGridRenderer extends ItemRenderer
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        private var _thumbHost:SpriteVisualElement;
        private var _thumb:Bitmap;
        private var _ownedThumb:BitmapData;
        private var _sourceThumb:BitmapData;
        private var _idLabel:Label;
        private var _hovered:Boolean = false;
        private var _iconSize:uint = DEFAULT_ICON_SIZE;

        // Background elements
        private var _fill:Rect;
        private var _border:Rect;
        private var _imageBackground:Rect;

        // Colors
        private static const COLOR_NORMAL:uint = 0x1E1E22;
        private static const COLOR_HOVERED:uint = 0x232328;
        private static const COLOR_SELECTED:uint = 0x3A3214;
        private static const COLOR_BORDER:uint = 0x2A2A2F;
        private static const COLOR_IMAGE_BG:uint = 0x1E1E22;

        // Layout: outer cell padding around icon (4px sides, 3px top + 12px label-area below)
        public static const OUTER_WIDTH_PADDING:uint = 10;
        public static const OUTER_HEIGHT_PADDING:uint = 17;
        public static const IMAGE_BG_PADDING:uint = 2;
        public static const MIN_ICON_SIZE:uint = 16;
        public static const DEFAULT_ICON_SIZE:uint = 54;

        /** Fallback when owner is not a ThingList (single-list legacy path). */
        public static var sharedIconSize:uint = DEFAULT_ICON_SIZE;

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ThingGridRenderer()
        {
            super();
            this.autoDrawBackground = false;
            this.clipAndEnableScrolling = false;
            this.setStyle("fontSize", 9);
            applyCellSize();
        }

        public function get iconSize():uint
        {
            return _iconSize;
        }

        public function set iconSize(value:uint):void
        {
            if (value < MIN_ICON_SIZE) value = MIN_ICON_SIZE;
            if (_iconSize == value)
                return;
            _iconSize = value;
            // Geometry only — never re-scale BitmapData here (was freezing UI on Size thrash).
            applyCellSize();
            paintThumb(_sourceThumb);
            invalidateSize();
            invalidateDisplayList();
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        private function applyCellSize():void
        {
            var w:Number = _iconSize + OUTER_WIDTH_PADDING;
            var h:Number = _iconSize + OUTER_HEIGHT_PADDING;
            this.width = w;
            this.height = h;
        }

        private function applyIconLayout():void
        {
            if (_imageBackground)
            {
                _imageBackground.width = _iconSize + IMAGE_BG_PADDING;
                _imageBackground.height = _iconSize + IMAGE_BG_PADDING;
            }
            paintThumb(_sourceThumb);
            if (_idLabel)
                _idLabel.maxWidth = _iconSize + OUTER_WIDTH_PADDING - 2;
        }

        /** Prefer owning ThingList size so Dual Ref/Dest do not fight via static. */
        private function syncIconSizeFromOwner():void
        {
            var list:ThingList = owner as ThingList;
            var size:uint;
            if (list && list.iconSize >= MIN_ICON_SIZE)
                size = list.iconSize;
            else if (sharedIconSize >= MIN_ICON_SIZE)
                size = sharedIconSize;
            else
                size = DEFAULT_ICON_SIZE;

            if (_iconSize != size)
                iconSize = size;
        }

        private function setImageSource(item:ThingListItem):void
        {
            if (!_thumb || !item)
                return;
            var src:BitmapData = item.getBitmap();
            _sourceThumb = usableBitmap(src) ? src : null;
            paintThumb(_sourceThumb);
        }

        /** True when the bitmap can be read. Disposed BitmapData throws #2015 on width. */
        private function usableBitmap(bmp:BitmapData):Boolean
        {
            if (!bmp)
                return false;
            try
            {
                return bmp.width >= 1 && bmp.height >= 1;
            }
            catch (error:Error)
            {
                return false;
            }
            return false;
        }

        /**
         * Plain Bitmap, 1:1 when the sprite fits, scaled down only when larger.
         * The owned scale buffer is detached from the Bitmap before it is disposed.
         */
        private function paintThumb(src:BitmapData):void
        {
            if (!_thumb)
                return;
            if (!usableBitmap(src))
            {
                detachOwned();
                _thumb.bitmapData = null;
                return;
            }
            var box:int = _iconSize < 2 ? 2 : int(_iconSize);
            var bw:int = src.width;
            var bh:int = src.height;
            var next:BitmapData = src;
            var owned:BitmapData = null;
            if (bw > box || bh > box || bw < 2 || bh < 2)
            {
                var scale:Number = 1;
                if (bw > box || bh > box)
                    scale = Math.min(box / bw, box / bh);
                var tw:int = Math.max(2, int(Math.round(bw * scale)));
                var th:int = Math.max(2, int(Math.round(bh * scale)));
                owned = new BitmapData(tw, th, true, 0);
                var matrix:Matrix = new Matrix();
                matrix.scale(tw / Math.max(1, bw), th / Math.max(1, bh));
                owned.draw(src, matrix, null, null, null, false);
                next = owned;
            }
            var previous:BitmapData = _thumb.bitmapData;
            _thumb.bitmapData = next;
            _thumb.smoothing = false;
            if (previous && previous != next && previous == _ownedThumb)
            {
                _ownedThumb = null;
                previous.dispose();
            }
            _ownedThumb = owned;
            _thumb.x = 0;
            _thumb.y = 0;
            if (_thumbHost)
            {
                var cellW:Number = _iconSize + OUTER_WIDTH_PADDING;
                _thumbHost.width = next.width;
                _thumbHost.height = next.height;
                _thumbHost.x = Math.round((cellW - next.width) / 2);
                _thumbHost.y = 4;
            }
        }

        private function detachOwned():void
        {
            if (_thumb && _thumb.bitmapData == _ownedThumb)
                _thumb.bitmapData = null;
            if (_ownedThumb)
            {
                _ownedThumb.dispose();
                _ownedThumb = null;
            }
        }

        override protected function measure():void
        {
            var w:Number = _iconSize + OUTER_WIDTH_PADDING;
            var h:Number = _iconSize + OUTER_HEIGHT_PADDING;
            measuredWidth = measuredMinWidth = w;
            measuredHeight = measuredMinHeight = h;
        }

        override protected function createChildren():void
        {
            super.createChildren();

            _fill = new Rect();
            _fill.left = 2;
            _fill.right = 2;
            _fill.top = 2;
            _fill.bottom = 2;
            _fill.fill = new SolidColor(COLOR_NORMAL);
            addElement(_fill);

            _border = new Rect();
            _border.left = 1;
            _border.right = 1;
            _border.top = 1;
            _border.bottom = 1;
            _border.stroke = new SolidColorStroke(COLOR_BORDER, 1, 1);
            addElement(_border);

            _imageBackground = new Rect();
            _imageBackground.horizontalCenter = 0;
            _imageBackground.top = 3;
            _imageBackground.fill = new SolidColor(COLOR_IMAGE_BG, 0);
            _imageBackground.stroke = new SolidColorStroke(COLOR_BORDER);
            addElement(_imageBackground);

            _thumb = new Bitmap(null, PixelSnapping.NEVER, false);
            _thumb.smoothing = false;
            _thumbHost = new SpriteVisualElement();
            _thumbHost.mouseEnabled = false;
            _thumbHost.mouseChildren = false;
            _thumbHost.addChild(_thumb);
            addElement(_thumbHost);

            applyIconLayout();

            _idLabel = new Label();
            _idLabel.horizontalCenter = 0;
            _idLabel.bottom = 1;
            _idLabel.maxWidth = _iconSize + OUTER_WIDTH_PADDING - 2;
            _idLabel.setStyle("fontFamily", Theme.FONT_FAMILY);
            _idLabel.setStyle("fontSize", 11);
            _idLabel.setStyle("color", Theme.TEXT_SECONDARY);
            _idLabel.setStyle("textAlign", "center");
            _idLabel.mouseChildren = false;
            _idLabel.mouseEnabled = false;
            addElement(_idLabel);

            this.addEventListener(FlexEvent.CREATION_COMPLETE, creationCompleteHandler);
        }

        protected function creationCompleteHandler(event:FlexEvent):void
        {
            this.removeEventListener(FlexEvent.CREATION_COMPLETE, creationCompleteHandler);

            if (owner is ListBase && ListBase(owner).contextMenuEnabled)
            {
                var cm:ContextMenu = ThingRendererBase.createContextMenu();
                cm.addEventListener(Event.SELECT, contextMenuSelectHandler);
                cm.addEventListener(Event.DISPLAYING, contextMenuDisplayingHandler);
                this.contextMenu = cm;
            }
            this.addEventListener(MouseEvent.ROLL_OVER, rollOverHandler);
            this.addEventListener(MouseEvent.ROLL_OUT, rollOutHandler);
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

        override public function validateDisplayList():void
        {
            try
            {
                super.validateDisplayList();
            }
            catch (error:Error)
            {
                LayoutFaultLog.once("ThingGridRenderer", error);
            }
        }

        override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            try
            {
                super.updateDisplayList(unscaledWidth, unscaledHeight);
            }
            catch (error:Error)
            {
                LayoutFaultLog.once("ThingGridRenderer", error);
                return;
            }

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
                stroke.color = selected ? Theme.ACCENT : COLOR_BORDER;
                stroke.weight = selected ? 2 : 1;
                stroke.alpha = selected ? 1 : 0.45;
            }
        }

        override public function set data(value:Object):void
        {
            super.data = value;

            var list:ThingList = owner as ThingList;
            var generation:uint = list ? list.thumbnailGeneration : 0;
            syncIconSizeFromOwner();

            if (!_thumb || !_idLabel)
                return;

            var item:ThingListItem = value as ThingListItem;
            if (item)
            {
                var thing:ThingType = item.thing;

                _idLabel.text = thing.id.toString();
                _idLabel.maxWidth = _iconSize + OUTER_WIDTH_PADDING - 2;
                if (item.hasOtbEntry && item.serverId > 0)
                {
                    _idLabel.text = thing.id + " [" + item.serverId + "]";
                    _idLabel.setStyle("color", item.otbOutOfSync ? 0xFF6666 : Theme.TEXT_SECONDARY);
                }
                else if (item.otbLoaded)
                {
                    _idLabel.setStyle("color", 0xFFAA00);
                }
                else
                {
                    _idLabel.setStyle("color", Theme.TEXT_SECONDARY);
                }

                try
                {
                    if (list && list.thumbnailGeneration != generation)
                        return;
                    setImageSource(item);
                }
                catch (error:Error)
                {
                    Log.error(error.message, error.getStackTrace(), error.errorID);
                }
            }
            else
            {
                _idLabel.text = "";
                _sourceThumb = null;
                paintThumb(null);
            }
        }

        protected function contextMenuDisplayingHandler(event:Event):void
        {
            var menu:ContextMenu = ContextMenu(event.target);
            var item:ThingListItem = this.data as ThingListItem;
            ThingRendererBase.handleContextMenuDisplaying(owner, this.itemIndex, menu, item);
        }

        protected function contextMenuSelectHandler(event:Event):void
        {
            ThingRendererBase.handleContextMenuSelect(owner, this.itemIndex, event);
        }
    }
}
