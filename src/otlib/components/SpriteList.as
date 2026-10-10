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

package otlib.components
{
    import flash.events.Event;
    import flash.events.KeyboardEvent;
    import flash.ui.ContextMenu;
    import flash.ui.Keyboard;

    import mx.core.ClassFactory;

    import spark.layouts.TileLayout;
    import spark.layouts.VerticalLayout;
    import spark.layouts.HorizontalAlign;
    import spark.layouts.VerticalAlign;

    import otlib.components.renders.SpriteGridRenderer;
    import otlib.components.renders.SpriteListRenderer;
    import otlib.core.otlib_internal;
    import otlib.events.SpriteListEvent;
    import otlib.sprites.SpriteData;

    [Event(name="copy", type="flash.events.Event")]
    [Event(name="paste", type="flash.events.Event")]
    [Event(name="fill", type="otlib.events.SpriteListEvent")]
    [Event(name="replace", type="otlib.events.SpriteListEvent")]
    [Event(name="export", type="otlib.events.SpriteListEvent")]
    [Event(name="exportAll", type="otlib.events.SpriteListEvent")]
    [Event(name="remove", type="otlib.events.SpriteListEvent")]
    [Event(name="gridMetricsChanged", type="flash.events.Event")]

    public class SpriteList extends ListBase
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        public static const EVENT_GRID_METRICS_CHANGED:String = "gridMetricsChanged";

        private static const GRID_GAP:Number = 1;
        private static const MIN_GRID_COLUMNS:uint = 2;
        private static const MAX_GRID_COLUMNS:uint = 48;
        private static const MAX_ICON_SIZE:uint = 128;
        private static const MAX_VIEWPORT_PAGE:uint = 500;
        private static const SCROLLBAR_RESERVE:Number = 14;
        public static const LIST_ROW_HEIGHT:uint = 41;

        private var _iconSize:uint = SpriteGridRenderer.DEFAULT_ICON_SIZE;
        private var _gridColumns:uint = 5;
        private var _gridRows:uint = 1;
        private var _appliedGridColumns:uint = 0;
        private var _appliedGridRows:uint = 0;
        private var _appliedIconSize:uint = 0;
        private var _appliedAvailableWidth:Number = -1;
        private var _appliedAvailableHeight:Number = -1;
        private var _suppressMetricsEvent:Boolean = false;

        // --------------------------------------
        // Getters / Setters
        // --------------------------------------

        public function get gridColumns():uint
        {
            return _gridColumns;
        }

        public function get gridRows():uint
        {
            return _gridRows < 1 ? 1 : _gridRows;
        }

        public function get viewportPageSize():uint
        {
            var n:uint = gridColumns * gridRows;
            if (n < 1)
                n = 1;
            if (n > MAX_VIEWPORT_PAGE)
                n = MAX_VIEWPORT_PAGE;
            return n;
        }

        /** While true, a viewport change does not dispatch gridMetricsChanged. */
        public function set suppressMetrics(value:Boolean):void
        {
            _suppressMetricsEvent = value;
        }

        public function get listViewportRowCount():uint
        {
            var h:Number = getGridAvailableHeight();
            var rows:int = int(Math.floor(h / LIST_ROW_HEIGHT));
            if (rows < 1)
                rows = 1;
            if (rows > MAX_VIEWPORT_PAGE)
                rows = MAX_VIEWPORT_PAGE;
            return uint(rows);
        }

        // --------------------------------------
        // Getters / Setters
        // --------------------------------------

        public function get iconSize():uint
        {
            return _iconSize;
        }

        public function set iconSize(value:uint):void
        {
            if (value < SpriteGridRenderer.MIN_ICON_SIZE) value = SpriteGridRenderer.MIN_ICON_SIZE;
            _iconSize = value;

            // Pooled renderers (off-screen, recycled) read this on next set data()
            SpriteGridRenderer.sharedIconSize = value;

            if (this.itemRenderer is ClassFactory)
            {
                var factory:ClassFactory = ClassFactory(this.itemRenderer);
                if (!factory.properties) factory.properties = {};
                factory.properties.iconSize = value;
            }

            if (this.dataGroup)
            {
                if (this.dataGroup.layout is TileLayout)
                {
                    var tl:TileLayout = TileLayout(this.dataGroup.layout);
                    tl.columnWidth = value + SpriteGridRenderer.OUTER_WIDTH_PADDING;
                    tl.rowHeight = value + SpriteGridRenderer.OUTER_HEIGHT_PADDING;
                }

                var n:int = this.dataGroup.numElements;
                for (var i:int = 0; i < n; i++)
                {
                    var r:Object = this.dataGroup.getElementAt(i);
                    if (r && "iconSize" in r)
                        r.iconSize = value;
                }
                this.dataGroup.invalidateDisplayList();
            }
        }

        override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            super.updateDisplayList(unscaledWidth, unscaledHeight);
            if (isGridMode())
                applyGridLayout(false);
        }

        private function isGridMode():Boolean
        {
            if (this.dataGroup && this.dataGroup.layout is TileLayout)
                return true;
            if (this.itemRenderer is ClassFactory)
                return ClassFactory(this.itemRenderer).generator == SpriteGridRenderer;
            return false;
        }

        private function applyGridLayout(force:Boolean):void
        {
            if (!this.dataGroup)
                return;

            var tl:TileLayout;
            if (this.dataGroup.layout is TileLayout)
            {
                tl = TileLayout(this.dataGroup.layout);
            }
            else
            {
                tl = new TileLayout();
                tl.useVirtualLayout = true;
                this.dataGroup.layout = tl;
                force = true;
            }

            tl.horizontalAlign = HorizontalAlign.LEFT;
            tl.verticalAlign = VerticalAlign.TOP;
            tl.horizontalGap = GRID_GAP;
            tl.verticalGap = GRID_GAP;

            var availableW:Number = getGridAvailableWidth();
            var availableH:Number = getGridAvailableHeight();
            if (!force && availableW > 0
                && Math.abs(availableW - _appliedAvailableWidth) < 1.0
                && Math.abs(availableH - _appliedAvailableHeight) < 1.0
                && _appliedGridColumns == _gridColumns
                && _appliedGridRows == _gridRows
                && _appliedIconSize == _iconSize)
            {
                return;
            }

            var prevCols:uint = _gridColumns;
            var prevRows:uint = _gridRows;
            var prevSize:uint = _iconSize;

            var preferred:uint = SpriteGridRenderer.DEFAULT_ICON_SIZE;
            var cols:uint = MIN_GRID_COLUMNS;
            var size:uint = preferred;

            if (availableW > 1)
            {
                cols = maxColumnsForSize(preferred, availableW);
                if (cols < MIN_GRID_COLUMNS)
                {
                    cols = MIN_GRID_COLUMNS;
                    size = clampIconSizeToWidth(cols, preferred, availableW);
                }
                else
                {
                    if (cols > MAX_GRID_COLUMNS)
                        cols = MAX_GRID_COLUMNS;
                    size = fillIconSizeForColumns(cols, availableW);
                }
            }

            var cellW:Number = size + SpriteGridRenderer.OUTER_WIDTH_PADDING;
            var cellH:Number = size + SpriteGridRenderer.OUTER_HEIGHT_PADDING;
            var rows:uint = 1;
            if (availableH > 1)
            {
                var computedRows:int = int(Math.floor((availableH + GRID_GAP) / (cellH + GRID_GAP)));
                if (computedRows < 1)
                    computedRows = 1;
                rows = uint(computedRows);
            }
            if (cols * rows > MAX_VIEWPORT_PAGE)
                rows = uint(Math.max(1, int(MAX_VIEWPORT_PAGE / cols)));

            var usedH:Number = rows * cellH + (rows > 0 ? (rows - 1) * GRID_GAP : 0);
            var rowH:Number = cellH;
            if (availableH > usedH && rows > 0)
                rowH = cellH + (availableH - usedH) / rows;

            _gridColumns = cols;
            _gridRows = rows;
            _iconSize = size;

            var alreadyApplied:Boolean = (cols == _appliedGridColumns
                && rows == _appliedGridRows
                && size == _appliedIconSize
                && Math.abs(availableW - _appliedAvailableWidth) < 1.0
                && Math.abs(tl.columnWidth - cellW) < 0.5
                && Math.abs(tl.rowHeight - rowH) < 0.5);
            if (alreadyApplied)
                return;

            var sizeChanged:Boolean = (size != _appliedIconSize);
            var metricsChanged:Boolean = (cols != prevCols || rows != prevRows || size != prevSize);
            _appliedGridColumns = cols;
            _appliedGridRows = rows;
            _appliedIconSize = size;
            _appliedAvailableWidth = availableW;
            _appliedAvailableHeight = availableH;

            tl.requestedColumnCount = cols;
            tl.columnWidth = cellW;
            tl.rowHeight = rowH;

            SpriteGridRenderer.sharedIconSize = size;
            if (this.itemRenderer is ClassFactory)
            {
                var factory:ClassFactory = ClassFactory(this.itemRenderer);
                if (!factory.properties) factory.properties = {};
                factory.properties.iconSize = size;
            }

            if (sizeChanged)
            {
                var n:int = this.dataGroup.numElements;
                for (var i:int = 0; i < n; i++)
                {
                    var r:Object = this.dataGroup.getElementAt(i);
                    if (r && "iconSize" in r && r.iconSize != size)
                        r.iconSize = size;
                }
            }

            this.dataGroup.invalidateSize();
            this.dataGroup.invalidateDisplayList();

            if (metricsChanged && !_suppressMetricsEvent)
                dispatchEvent(new Event(EVENT_GRID_METRICS_CHANGED));
        }

        private function getGridAvailableWidth():Number
        {
            var w:Number = 0;
            if (this.dataGroup && this.dataGroup.width > 1)
                w = this.dataGroup.width;
            else if (unscaledWidth > 1)
                w = unscaledWidth;
            if (w > 16)
                w -= SCROLLBAR_RESERVE;
            return Math.max(0, w);
        }

        private function getGridAvailableHeight():Number
        {
            var h:Number = 0;
            if (this.dataGroup && this.dataGroup.height > 1)
                h = this.dataGroup.height;
            else if (unscaledHeight > 1)
                h = unscaledHeight;
            return Math.max(0, h);
        }

        private function neededWidth(cols:uint, iconSize:uint):Number
        {
            if (cols == 0)
                return 0;
            var cellW:Number = iconSize + SpriteGridRenderer.OUTER_WIDTH_PADDING;
            return cols * cellW + (cols - 1) * GRID_GAP;
        }

        private function fillIconSizeForColumns(cols:uint, available:Number):uint
        {
            if (cols < 1) cols = 1;
            if (available <= 0)
                return SpriteGridRenderer.MIN_ICON_SIZE;
            var cellTotal:Number = (available - (cols - 1) * GRID_GAP) / cols;
            var size:int = int(Math.floor(cellTotal - SpriteGridRenderer.OUTER_WIDTH_PADDING));
            if (size < SpriteGridRenderer.MIN_ICON_SIZE)
                size = SpriteGridRenderer.MIN_ICON_SIZE;
            if (size > MAX_ICON_SIZE)
                size = MAX_ICON_SIZE;
            while (size > SpriteGridRenderer.MIN_ICON_SIZE && neededWidth(cols, uint(size)) > available)
                size--;
            if (size < SpriteGridRenderer.MIN_ICON_SIZE)
                size = SpriteGridRenderer.MIN_ICON_SIZE;
            return uint(size);
        }

        private function maxColumnsForSize(iconSize:uint, available:Number):uint
        {
            if (available <= 0)
                return MIN_GRID_COLUMNS;
            var cellW:Number = iconSize + SpriteGridRenderer.OUTER_WIDTH_PADDING;
            var cols:int = int(Math.floor((available + GRID_GAP) / (cellW + GRID_GAP)));
            if (cols < 1)
                cols = 1;
            while (cols > 1 && neededWidth(uint(cols), iconSize) > available)
                cols--;
            if (cols < MIN_GRID_COLUMNS && neededWidth(MIN_GRID_COLUMNS, iconSize) <= available)
                cols = MIN_GRID_COLUMNS;
            if (cols > MAX_GRID_COLUMNS)
                cols = MAX_GRID_COLUMNS;
            return uint(cols);
        }

        private function clampIconSizeToWidth(cols:uint, iconSize:uint, available:Number):uint
        {
            if (cols < 1) cols = 1;
            var size:uint = iconSize;
            while (size > SpriteGridRenderer.MIN_ICON_SIZE && neededWidth(cols, size) > available)
                size--;
            if (size < SpriteGridRenderer.MIN_ICON_SIZE)
                size = SpriteGridRenderer.MIN_ICON_SIZE;
            return size;
        }

        public function get selectedSprite():SpriteData
        {
            if (selectedItem)
                return selectedItem as SpriteData;
            return null;
        }

        public function set selectedSprite(value:SpriteData):void
        {
            selectedIndex = getIndexOf(value);
        }

        public function get selectedSprites():Vector.<SpriteData>
        {
            var result:Vector.<SpriteData> = new Vector.<SpriteData>();

            if (selectedIndices)
            {
                var length:uint = selectedIndices.length;
                for (var i:uint = 0; i < length; i++)
                {
                    result[i] = dataProvider.getItemAt(selectedIndices[i]) as SpriteData;
                }
            }
            return result;
        }

        public function set selectedSprites(value:Vector.<SpriteData>):void
        {
            if (value)
            {
                var list:Vector.<Object> = new Vector.<Object>();
                var length:uint = value.length;
                for (var i:uint = 0; i < length; i++)
                {
                    list[i] = value[i];
                }
                selectedItems = list;
            }
        }

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function SpriteList()
        {
            itemRenderer = new ClassFactory(SpriteListRenderer);
            var vertLayout:VerticalLayout = new VerticalLayout();
            vertLayout.gap = 0;
            vertLayout.horizontalAlign = HorizontalAlign.JUSTIFY;
            vertLayout.useVirtualLayout = true;
            this.layout = vertLayout;
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        // --------------------------------------
        // Internal
        // --------------------------------------

        otlib_internal function onContextMenuSelect(index:int, type:String):void
        {
            if (index != -1 && dataProvider)
            {
                // Export All doesn't require a sprite selection
                if (type == SpriteListEvent.EXPORT_ALL)
                {
                    dispatchEvent(new SpriteListEvent(SpriteListEvent.EXPORT_ALL));
                    return;
                }

                var spriteData:SpriteData = dataProvider.getItemAt(index) as SpriteData;
                var event:Event;
                if (spriteData)
                {
                    switch (type)
                    {
                        case Event.COPY:
                            event = new Event(Event.COPY);
                            break;
                        case Event.PASTE:
                            event = new Event(Event.PASTE);
                            break;
                        case SpriteListEvent.FILL:
                            event = new SpriteListEvent(SpriteListEvent.FILL);
                            break;
                        case SpriteListEvent.REPLACE:
                            event = new SpriteListEvent(SpriteListEvent.REPLACE);
                            break;
                        case SpriteListEvent.EXPORT:
                            event = new SpriteListEvent(SpriteListEvent.EXPORT);
                            break;
                        case SpriteListEvent.REMOVE:
                            event = new SpriteListEvent(SpriteListEvent.REMOVE);
                            break;
                    }

                    if (event)
                        dispatchEvent(event);
                }
            }
        }

        otlib_internal function onContextMenuDisplaying(index:int, menu:ContextMenu):void
        {
            if (multipleSelected)
            {
                menu.items[0].enabled = false; // Copy
                menu.items[1].enabled = false; // Paste
            }
            else
            {
                setSelectedIndex(index, true);
            }

            if (hasEventListener(SpriteListEvent.DISPLAYING_CONTEXT_MENU))
            {
                dispatchEvent(new SpriteListEvent(SpriteListEvent.DISPLAYING_CONTEXT_MENU));
            }
        }

        // --------------------------------------
        // Event Handlers
        // --------------------------------------

        override protected function keyDownHandler(event:KeyboardEvent):void
        {
            super.keyDownHandler(event);

            switch (event.keyCode)
            {
                case Keyboard.INSERT:
                    dispatchEvent(new SpriteListEvent(SpriteListEvent.FILL));
                    break;
                case Keyboard.C:
                    if (event.ctrlKey)
                        dispatchEvent(new Event(Event.COPY));
                    break;
                case Keyboard.V:
                    if (event.ctrlKey)
                        dispatchEvent(new Event(Event.PASTE));
                    break;
                case Keyboard.DELETE:
                    dispatchEvent(new SpriteListEvent(SpriteListEvent.REMOVE));
                    break;
            }
        }
    }
}
