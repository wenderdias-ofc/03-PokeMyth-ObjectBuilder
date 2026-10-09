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
    import flash.display.BitmapData;
    import flash.geom.Matrix;
    import flash.events.Event;
    import flash.ui.ContextMenu;
    import flash.events.MouseEvent;

    import mx.events.FlexEvent;
    import mx.graphics.BitmapFillMode;
    import mx.graphics.BitmapScaleMode;
    import mx.graphics.SolidColor;
    import mx.graphics.SolidColorStroke;

    import spark.components.Label;
    import spark.components.supportClasses.ItemRenderer;
    import spark.primitives.BitmapImage;
    import spark.primitives.Rect;

    import nail.logging.Log;

    import otlib.components.ListBase;
    import otlib.components.ThingList;
    import otlib.core.otlib_internal;
    import otlib.things.ThingType;
    import otlib.utils.BitmapUtils;
    import otlib.utils.LayoutFaultLog;
    import otlib.utils.ThingListItem;

    use namespace otlib_internal;

    [ResourceBundle("strings")]
    public class ThingGridRenderer extends ItemRenderer
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        private var _imageDisplay:BitmapImage;
        private var _scaledThumb:BitmapData;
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
            applyIconLayout();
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
            if (_imageDisplay && _imageDisplay.source is BitmapData)
                fitThumbnail(BitmapData(_imageDisplay.source));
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

        /**
         * Grid cell image: use cropped full sprite, size via BitmapImage LETTERBOX.
         * Avoid getGridThumbnail (BitmapData.draw) so Size/Columns changes stay cheap.
         */
        private function setImageSource(item:ThingListItem):void
        {
            if (!_imageDisplay || !item)
                return;
            try
            {
                if (!item.croppedBitmap)
                {
                    var full:BitmapData = item.getBitmap();
                    if (full)
                    {
                        var cropped:BitmapData = BitmapUtils.cropToTransparency(full);
                        if (cropped && cropped != full)
                            item.croppedBitmap = cropped;
                    }
                }
                var src:BitmapData = item.croppedBitmap;
                if (!src)
                    src = item.getBitmap();
                fitThumbnail(src);
            }
            catch (error:Error)
            {
                Log.error(error.message, error.getStackTrace(), error.errorID);
            }
        }

        /**
         * 1:1 when the sprite fits. Never give BitmapImage a side below 2:
         * smooth resample does new BitmapData(0, height) and Error #2015 kills LayoutManager.
         */
        private function fitThumbnail(src:BitmapData):void
        {
            if (!_imageDisplay)
                return;
            _imageDisplay.smooth = false;
            _imageDisplay.fillMode = BitmapFillMode.CLIP;
            if (!src || src.width < 1 || src.height < 1)
            {
                _imageDisplay.source = null;
                _imageDisplay.width = 2;
                _imageDisplay.height = 2;
                return;
            }
            var box:int = _iconSize < 2 ? 2 : int(_iconSize);
            var bw:int = src.width;
            var bh:int = src.height;
            var tw:int = Math.max(2, bw);
            var th:int = Math.max(2, bh);
            var display:BitmapData = src;
            if (bw > box || bh > box || bw < 2 || bh < 2)
            {
                var scale:Number = 1;
                if (bw > box || bh > box)
                    scale = Math.min(box / bw, box / bh);
                tw = Math.max(2, int(Math.round(bw * scale)));
                th = Math.max(2, int(Math.round(bh * scale)));
                if (_scaledThumb)
                    _scaledThumb.dispose();
                _scaledThumb = new BitmapData(tw, th, true, 0);
                var matrix:Matrix = new Matrix();
                matrix.scale(tw / bw, th / bh);
                _scaledThumb.draw(src, matrix, null, null, null, false);
                display = _scaledThumb;
            }
            else if (_scaledThumb)
            {
                _scaledThumb.dispose();
                _scaledThumb = null;
            }
            _imageDisplay.source = display;
            _imageDisplay.width = tw;
            _imageDisplay.height = th;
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
            _fill.left = 1;
            _fill.right = 1;
            _fill.top = 1;
            _fill.bottom = 1;
            _fill.fill = new SolidColor(COLOR_NORMAL);
            addElement(_fill);

            _border = new Rect();
            _border.left = 0;
            _border.right = 1;
            _border.top = 0;
            _border.bottom = 0;
            _border.stroke = new SolidColorStroke(COLOR_BORDER, 0.1);
            addElement(_border);

            _imageBackground = new Rect();
            _imageBackground.horizontalCenter = 0;
            _imageBackground.top = 3;
            _imageBackground.fill = new SolidColor(COLOR_IMAGE_BG, 0);
            _imageBackground.stroke = new SolidColorStroke(COLOR_BORDER);
            addElement(_imageBackground);

            _imageDisplay = new BitmapImage();
            _imageDisplay.horizontalCenter = 0;
            _imageDisplay.top = 4;
            _imageDisplay.fillMode = BitmapFillMode.CLIP;
            _imageDisplay.scaleMode = BitmapScaleMode.LETTERBOX;
            _imageDisplay.smooth = false;
            _imageDisplay.width = 2;
            _imageDisplay.height = 2;
            addElement(_imageDisplay);

            applyIconLayout();

            _idLabel = new Label();
            _idLabel.horizontalCenter = 0;
            _idLabel.bottom = 2;
            _idLabel.maxWidth = _iconSize + OUTER_WIDTH_PADDING - 2;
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
                stroke.color = selected ? 0xF5C518 : COLOR_BORDER;
                stroke.weight = 1;
            }
        }

        override public function set data(value:Object):void
        {
            super.data = value;

            var list:ThingList = owner as ThingList;
            var generation:uint = list ? list.thumbnailGeneration : 0;
            syncIconSizeFromOwner();

            if (!_imageDisplay || !_idLabel)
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
                    _idLabel.setStyle("color", item.otbOutOfSync ? 0xFF6666 : 0xCCCCCC);
                }
                else if (item.otbLoaded)
                {
                    _idLabel.setStyle("color", 0xFFAA00);
                }
                else
                {
                    _idLabel.setStyle("color", 0xCCCCCC);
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
                _imageDisplay.source = null;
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
