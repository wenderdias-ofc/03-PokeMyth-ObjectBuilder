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
    import flash.desktop.Clipboard;
    import flash.desktop.ClipboardFormats;
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    import flash.display.DisplayObject;
    import flash.display.NativeMenu;
    import flash.display.NativeMenuItem;
    import flash.events.Event;
    import flash.events.KeyboardEvent;
    import flash.events.MouseEvent;
    import flash.geom.Matrix;
    import flash.geom.Point;
    import flash.ui.ContextMenu;
    import flash.ui.Keyboard;

    import mx.collections.IList;
    import mx.core.ClassFactory;
    import mx.core.DragSource;
    import mx.core.IUIComponent;
    import mx.managers.DragManager;
    import mx.resources.ResourceManager;

    import spark.components.Group;
    import spark.components.Label;
    import spark.components.IItemRenderer;
    import spark.core.SpriteVisualElement;
    import spark.layouts.TileLayout;
    import spark.layouts.VerticalLayout;
    import spark.layouts.HorizontalAlign;
    import spark.layouts.VerticalAlign;

    import otlib.components.renders.ThingListRenderer;
    import otlib.components.renders.ThingGridRenderer;
    import otlib.components.renders.ThingRendererBase;
    import otlib.core.otlib_internal;
    import otlib.events.ThingListEvent;
    import otlib.utils.LayoutFaultLog;
    import otlib.things.ThingCategory;
    import otlib.things.ThingType;
    import otlib.utils.ThingListItem;

    use namespace otlib_internal;

    [Event(name="replace", type="otlib.events.ThingListEvent")]
    [Event(name="export", type="otlib.events.ThingListEvent")]
    [Event(name="edit", type="otlib.events.ThingListEvent")]
    [Event(name="duplicate", type="otlib.events.ThingListEvent")]
    [Event(name="bulkEdit", type="otlib.events.ThingListEvent")]
    [Event(name="changeCategory", type="otlib.events.ThingListEvent")]
    [Event(name="copyObject", type="otlib.events.ThingListEvent")]
    [Event(name="pasteObject", type="otlib.events.ThingListEvent")]
    [Event(name="copyProperties", type="otlib.events.ThingListEvent")]
    [Event(name="pasteProperties", type="otlib.events.ThingListEvent")]
    [Event(name="copyPatterns", type="otlib.events.ThingListEvent")]
    [Event(name="pastePatterns", type="otlib.events.ThingListEvent")]
    [Event(name="copyAttributes", type="otlib.events.ThingListEvent")]
    [Event(name="pasteAttributes", type="otlib.events.ThingListEvent")]
    [Event(name="remove", type="otlib.events.ThingListEvent")]
    [Event(name="undoSwapWithId", type="otlib.events.ThingListEvent")]
    [Event(name="migrateReplace", type="otlib.events.ThingListEvent")]
    [Event(name="migrateNew", type="otlib.events.ThingListEvent")]
    [Event(name="detectMigrated", type="otlib.events.ThingListEvent")]
    [Event(name="unmarkMigrated", type="otlib.events.ThingListEvent")]
    [Event(name="clearMigrated", type="otlib.events.ThingListEvent")]
    [Event(name="displayingContextMenu", type="otlib.events.ThingListEvent")]
    [Event(name="moveToSubcategory", type="otlib.events.ThingListEvent")]
    [Event(name="swapWithId", type="otlib.events.ThingListEvent")]
    [Event(name="selectWholeCategory", type="otlib.events.ThingListEvent")]
    [Event(name="pixelAlignCenter", type="otlib.events.ThingListEvent")]
    [Event(name="pixelAlignFloor", type="otlib.events.ThingListEvent")]
    [Event(name="pixelAlignBoth", type="otlib.events.ThingListEvent")]
    [Event(name="gridMetricsChanged", type="flash.events.Event")]

    public class ThingList extends ListBase
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        private var _viewMode:String = VIEW_MODE_LIST;
        private var _gridColumns:uint = 4;
        private var _iconSize:uint = ThingGridRenderer.DEFAULT_ICON_SIZE;

        public static const VIEW_MODE_LIST:String = "list";
        public static const VIEW_MODE_GRID:String = "grid";

        /** Fill priority: columns drives size, or size drives columns. */
        public static const FILL_COLUMNS:String = "columns";
        public static const FILL_SIZE:String = "size";

        public static const EVENT_GRID_METRICS_CHANGED:String = "gridMetricsChanged";

        private static const GRID_GAP:Number = 1;
        private static const MIN_GRID_COLUMNS:uint = 2;
        private static const MAX_GRID_COLUMNS:uint = 48;
        private static const MAX_ICON_SIZE:uint = 128;
        private static const MAX_VIEWPORT_PAGE:uint = 500;
        private static const SCROLLBAR_RESERVE:Number = 14;
        public static const LIST_ROW_HEIGHT:uint = 41;

        private var _fillPriority:String = FILL_SIZE;
        private var _gridRows:uint = 1;
        private var _appliedGridColumns:uint = 0;
        private var _appliedGridRows:uint = 0;
        private var _appliedIconSize:uint = 0;
        private var _appliedAvailableWidth:Number = -1;
        private var _appliedAvailableHeight:Number = -1;
        private var _appliedRowHeight:Number = 0;
        private var _suppressMetricsEvent:Boolean = false;

        // Track if object/properties/patterns have been copied to clipboard
        public var hasClipboardObject:Boolean = false;
        public var hasClipboardProperties:Boolean = false;
        public var hasClipboardPatterns:Boolean = false;
        public var hasClipboardAttributes:Boolean = false;
        public var otbLoaded:Boolean = false;
        public static const DRAG_FORMAT:String = "ob.thingSelection";
        private static const DRAG_THRESHOLD:Number = 6;

        public var referenceMode:Boolean = false;
        /** List and grid drag their selection. Reference and Found stay off. */
        public var thingDragEnabled:Boolean = true;
        private var _dragAnchor:Point;
        private var _dragIds:Vector.<uint>;
        private var _dragFamily:String;
        public var pokeMythDatEnabled:Boolean = false;
        public var subCategoryProvider:Function;

        // Clipboard action setting (0=object, 1=patterns, 2=properties)
        public var clipboardAction:uint = 0;

        private var _wholeCategory:Boolean;
        private var _armWholeCategory:Boolean;

        public function get wholeCategory():Boolean
        {
            return _wholeCategory;
        }

        override public function set dataProvider(value:IList):void
        {
            _wholeCategory = false;
            super.dataProvider = value;
        }

        override public function set selectedIndices(value:Vector.<int>):void
        {
            if (!_armWholeCategory)
                _wholeCategory = false;
            super.selectedIndices = value;
        }

        public function selectEntireCategory():void
        {
            if (!dataProvider)
                return;
            var indices:Vector.<int> = new Vector.<int>();
            var length:int = dataProvider.length;
            for (var i:int = 0; i < length; i++)
                indices.push(i);
            _armWholeCategory = true;
            selectedIndices = indices;
            _armWholeCategory = false;
            _wholeCategory = true;
        }

        /** While true, a viewport change does not dispatch gridMetricsChanged. */
        public function set suppressMetrics(value:Boolean):void
        {
            _suppressMetricsEvent = value;
        }

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ThingList()
        {
            this.itemRenderer = new ClassFactory(ThingListRenderer);
            var vertLayout:VerticalLayout = new VerticalLayout();
            vertLayout.gap = 0;
            vertLayout.horizontalAlign = HorizontalAlign.JUSTIFY;
            vertLayout.useVirtualLayout = true;
            this.layout = vertLayout;
            addEventListener(MouseEvent.MOUSE_DOWN, dragMouseDown, true);
        }

        // --------------------------------------------------------------------------
        // VIEW MODE
        // --------------------------------------------------------------------------

        public function get viewMode():String
        {
            return _viewMode;
        }

        public function set viewMode(value:String):void
        {
            if (_viewMode != value && (value == VIEW_MODE_LIST || value == VIEW_MODE_GRID))
            {
                _viewMode = value;
                updateViewMode();
            }
        }

        /** Effective column count (always matches rendered grid). */
        public function get gridColumns():uint
        {
            return _gridColumns;
        }

        public function get gridRows():uint
        {
            return _gridRows < 1 ? 1 : _gridRows;
        }

        /** Visible cells that fill the current grid viewport (capped). */
        public function get viewportPageSize():uint
        {
            var n:uint = gridColumns * gridRows;
            if (n < 1)
                n = 1;
            if (n > MAX_VIEWPORT_PAGE)
                n = MAX_VIEWPORT_PAGE;
            return n;
        }

        /** How many list rows fit in the current height (Found / list fill). */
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

        /**
         * Request column count. Honors the user value; only shrinks size/cols if width is tight.
         */
        public function set gridColumns(value:uint):void
        {
            if (value < MIN_GRID_COLUMNS) value = MIN_GRID_COLUMNS;
            _fillPriority = FILL_COLUMNS;
            _gridColumns = value;
            if (_viewMode == VIEW_MODE_GRID)
                applyGridLayout(true, false);
        }

        /** Effective icon size (always matches rendered grid). */
        public function get iconSize():uint
        {
            return _iconSize;
        }

        /**
         * Request icon size. Honors the user value; only shrinks cols/size if width is tight.
         */
        public function set iconSize(value:uint):void
        {
            if (value < ThingGridRenderer.MIN_ICON_SIZE) value = ThingGridRenderer.MIN_ICON_SIZE;
            if (value > MAX_ICON_SIZE) value = MAX_ICON_SIZE;
            value = snapIconSize(value);
            _fillPriority = FILL_SIZE;
            _iconSize = value;
            if (_viewMode == VIEW_MODE_GRID)
                applyGridLayout(true, false);
            else
                ThingGridRenderer.sharedIconSize = value;
        }

        /**
         * Apply both metrics. exact=true (Dual peer-sync) never dispatches metrics events.
         */
        public function setGridMetrics(columns:uint, size:uint, priority:String = null, exact:Boolean = false):void
        {
            if (columns < MIN_GRID_COLUMNS) columns = MIN_GRID_COLUMNS;
            if (size < ThingGridRenderer.MIN_ICON_SIZE) size = ThingGridRenderer.MIN_ICON_SIZE;
            if (size > MAX_ICON_SIZE) size = MAX_ICON_SIZE;
            size = snapIconSize(size);

            if (priority == FILL_SIZE)
            {
                _fillPriority = FILL_SIZE;
                _iconSize = size;
                _gridColumns = columns;
            }
            else
            {
                _fillPriority = FILL_COLUMNS;
                _gridColumns = columns;
                _iconSize = size;
            }

            if (_viewMode == VIEW_MODE_GRID)
                applyGridLayout(true, exact);
            else
                ThingGridRenderer.sharedIconSize = _iconSize;
        }

        private var _gridLayoutDepth:int;
        private var _gridLayoutPasses:int;
        private var _gridLayoutWidth:Number = -1;
        private var _thumbnailGeneration:uint;

        /** Bumped on every page so in-flight cell updates from the previous page are dropped. */
        public function get thumbnailGeneration():uint
        {
            return _thumbnailGeneration;
        }

        override public function setListObjects(list:*):void
        {
            _thumbnailGeneration++;
            _gridLayoutPasses = 0;
            super.setListObjects(list);
        }

        override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            super.updateDisplayList(unscaledWidth, unscaledHeight);
            if (_viewMode != VIEW_MODE_GRID || _gridLayoutDepth > 0)
                return;
            if (Math.abs(unscaledWidth - _gridLayoutWidth) > 8)
            {
                _gridLayoutWidth = unscaledWidth;
                _gridLayoutPasses = 0;
            }
            // A 2x2 effect page changes the scrollbar and measured height. Without a
            // cap, updateDisplayList invalidates itself until the layout manager gives up
            // and Flex stops dispatching clicks. Three passes is enough to settle.
            if (_gridLayoutPasses >= 3)
                return;
            _gridLayoutPasses++;
            _gridLayoutDepth++;
            try
            {
                applyGridLayout(false, false);
            }
            catch (error:Error)
            {
                LayoutFaultLog.once("ThingList", error);
            }
            finally
            {
                _gridLayoutDepth--;
            }
        }

        /**
         * Fill the viewport: columns from the preferred icon size, then stretch
         * size to close the row and distribute leftover height into rowHeight.
         * Dual panes each call this independently — no peer grow-sync.
         */
        private function applyGridLayout(force:Boolean = false, exact:Boolean = false):void
        {
            if (_viewMode != VIEW_MODE_GRID || !this.dataGroup)
                return;

            var tl:TileLayout;
            if (this.dataGroup.layout is TileLayout)
            {
                tl = TileLayout(this.dataGroup.layout);
            }
            else
            {
                tl = new TileLayout();
                tl.horizontalAlign = HorizontalAlign.LEFT;
                tl.verticalAlign = VerticalAlign.TOP;
                tl.horizontalGap = GRID_GAP;
                tl.verticalGap = GRID_GAP;
                tl.useVirtualLayout = true;
                this.dataGroup.layout = tl;
                force = true;
            }

            tl.horizontalAlign = HorizontalAlign.LEFT;

            var availableW:Number = getGridAvailableWidth();
            var availableH:Number = getGridAvailableHeight();
            if (!force && !exact && availableW > 0
                && Math.abs(availableW - _appliedAvailableWidth) < 1.0
                && Math.abs(availableH - _appliedAvailableHeight) < 1.0
                && _appliedGridColumns == _gridColumns
                && _appliedGridRows == _gridRows
                && _appliedIconSize == _iconSize)
            {
                return;
            }

            var preferred:uint = ThingGridRenderer.DEFAULT_ICON_SIZE;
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

            var cellW:Number = size + ThingGridRenderer.OUTER_WIDTH_PADDING;
            var cellH:Number = size + ThingGridRenderer.OUTER_HEIGHT_PADDING;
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

            // Keep every cell the same height. Stretching the row to fill leftover
            // space toggles the scrollbar and retriggers this layout.
            var rowH:Number = cellH;

            _gridColumns = cols;
            _gridRows = rows;
            _iconSize = size;

            var alreadyApplied:Boolean = (cols == _appliedGridColumns
                && rows == _appliedGridRows
                && size == _appliedIconSize
                && Math.abs(availableW - _appliedAvailableWidth) < 1.0
                && Math.abs(availableH - _appliedAvailableHeight) < 1.0
                && Math.abs(tl.columnWidth - cellW) < 0.5
                && Math.abs(tl.rowHeight - rowH) < 0.5);

            if (alreadyApplied)
                return;

            var sizeChanged:Boolean = (size != _appliedIconSize);
            var pageChanged:Boolean = (cols * rows) != (_appliedGridColumns * _appliedGridRows);
            _appliedGridColumns = cols;
            _appliedGridRows = rows;
            _appliedIconSize = size;
            _appliedAvailableWidth = availableW;
            _appliedAvailableHeight = availableH;
            _appliedRowHeight = rowH;

            tl.horizontalGap = GRID_GAP;
            tl.verticalGap = GRID_GAP;
            tl.requestedColumnCount = cols;
            tl.columnWidth = cellW;
            tl.rowHeight = rowH;

            ThingGridRenderer.sharedIconSize = size;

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

            if (pageChanged && !exact && !_suppressMetricsEvent)
                dispatchEvent(new Event(EVENT_GRID_METRICS_CHANGED));
        }

        private function getGridAvailableWidth():Number
        {
            var w:Number = unscaledWidth > 1 ? unscaledWidth : 0;
            if (w < 1 && this.dataGroup && this.dataGroup.width > 1)
                w = this.dataGroup.width;
            if (w > 16)
                w -= SCROLLBAR_RESERVE;
            return Math.max(0, w);
        }

        private function getGridAvailableHeight():Number
        {
            var h:Number = unscaledHeight > 1 ? unscaledHeight : 0;
            if (h < 1 && this.dataGroup && this.dataGroup.height > 1)
                h = this.dataGroup.height;
            if (h > 16)
                h -= SCROLLBAR_RESERVE;
            return Math.max(0, h);
        }

        private function neededWidth(cols:uint, iconSize:uint):Number
        {
            if (cols == 0) return 0;
            var cellW:Number = iconSize + ThingGridRenderer.OUTER_WIDTH_PADDING;
            return cols * cellW + (cols - 1) * GRID_GAP;
        }

        /** Max even icon size that fills the width for the given column count. */
        private function fillIconSizeForColumns(cols:uint, available:Number):uint
        {
            if (cols < 1) cols = 1;
            if (available <= 0)
                return ThingGridRenderer.MIN_ICON_SIZE;

            // available = cols * (size + pad) + (cols-1) * gap
            var cellTotal:Number = (available - (cols - 1) * GRID_GAP) / cols;
            var size:int = int(Math.floor(cellTotal - ThingGridRenderer.OUTER_WIDTH_PADDING));
            if (size < ThingGridRenderer.MIN_ICON_SIZE)
                size = ThingGridRenderer.MIN_ICON_SIZE;
            if (size > MAX_ICON_SIZE)
                size = MAX_ICON_SIZE;
            size = snapIconSize(uint(size));
            // Ensure even size still fits after snapping
            while (size > ThingGridRenderer.MIN_ICON_SIZE && neededWidth(cols, size) > available)
                size -= 2;
            if (size < ThingGridRenderer.MIN_ICON_SIZE)
                size = ThingGridRenderer.MIN_ICON_SIZE;
            return uint(size);
        }

        private function maxColumnsForSize(iconSize:uint, available:Number):uint
        {
            if (available <= 0)
                return MIN_GRID_COLUMNS;
            var cellW:Number = iconSize + ThingGridRenderer.OUTER_WIDTH_PADDING;
            // available = cols * cellW + (cols-1) * gap => cols = (available + gap) / (cellW + gap)
            var cols:int = int(Math.floor((available + GRID_GAP) / (cellW + GRID_GAP)));
            if (cols < 1)
                cols = 1;
            while (cols > 1 && neededWidth(cols, iconSize) > available)
                cols--;
            // Prefer UI minimum of 2 columns when they fit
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
            while (size > ThingGridRenderer.MIN_ICON_SIZE && neededWidth(cols, size) > available)
            {
                if (size >= 2)
                    size -= 2;
                else
                    size = ThingGridRenderer.MIN_ICON_SIZE;
            }
            if (neededWidth(cols, size) > available && size > ThingGridRenderer.MIN_ICON_SIZE)
                size = ThingGridRenderer.MIN_ICON_SIZE;
            return size;
        }

        private function snapIconSize(value:uint):uint
        {
            // Match NumericStepper stepSize=2
            if ((value % 2) != 0)
                value--;
            if (value < ThingGridRenderer.MIN_ICON_SIZE)
                value = ThingGridRenderer.MIN_ICON_SIZE;
            return value;
        }

        private function updateViewMode():void
        {
            if (_viewMode == VIEW_MODE_GRID)
            {
                var tileLayout:TileLayout = new TileLayout();
                tileLayout.horizontalAlign = HorizontalAlign.LEFT;
                tileLayout.verticalAlign = VerticalAlign.TOP;
                tileLayout.horizontalGap = GRID_GAP;
                tileLayout.verticalGap = GRID_GAP;
                tileLayout.useVirtualLayout = true;

                if (this.dataGroup)
                    this.dataGroup.layout = tileLayout;

                var gridFactory:ClassFactory = new ClassFactory(ThingGridRenderer);
                gridFactory.properties = { iconSize: _iconSize };
                this.itemRenderer = gridFactory;

                _appliedGridColumns = 0;
                _appliedGridRows = 0;
                _appliedIconSize = 0;
                _appliedAvailableWidth = -1;
                _appliedAvailableHeight = -1;
                applyGridLayout(true);
            }
            else
            {
                // Switch to list view
                var vertLayout:VerticalLayout = new VerticalLayout();
                vertLayout.gap = 0;
                vertLayout.horizontalAlign = HorizontalAlign.JUSTIFY;
                vertLayout.useVirtualLayout = true;

                if (this.dataGroup)
                    this.dataGroup.layout = vertLayout;

                this.itemRenderer = new ClassFactory(ThingListRenderer);
            }
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        // --------------------------------------
        // Internal
        // --------------------------------------

        otlib_internal function onContextMenuSelect(index:int, type:String):void
        {
            if (index != -1 && this.dataProvider)
            {
                var listItem:ThingListItem = this.dataProvider.getItemAt(index) as ThingListItem;

                if (listItem && listItem.thing)
                {
                    var event:ThingListEvent;

                    switch (type)
                    {
                        case ThingListEvent.REPLACE:
                            event = new ThingListEvent(ThingListEvent.REPLACE);
                            break;
                        case ThingListEvent.EXPORT:
                            event = new ThingListEvent(ThingListEvent.EXPORT);
                            break;
                        case ThingListEvent.EDIT:
                            event = new ThingListEvent(ThingListEvent.EDIT);
                            break;
                        case ThingListEvent.DUPLICATE:
                            event = new ThingListEvent(ThingListEvent.DUPLICATE);
                            break;
                        case ThingListEvent.BULK_EDIT:
                            event = new ThingListEvent(ThingListEvent.BULK_EDIT);
                            break;
                        case ThingListEvent.CHANGE_CATEGORY:
                            event = new ThingListEvent(ThingListEvent.CHANGE_CATEGORY);
                            break;
                        case ThingListEvent.COPY_OBJECT:
                            event = new ThingListEvent(ThingListEvent.COPY_OBJECT);
                            break;
                        case ThingListEvent.PASTE_OBJECT:
                            event = new ThingListEvent(ThingListEvent.PASTE_OBJECT);
                            break;
                        case ThingListEvent.COPY_PROPERTIES:
                            event = new ThingListEvent(ThingListEvent.COPY_PROPERTIES);
                            break;
                        case ThingListEvent.PASTE_PROPERTIES:
                            event = new ThingListEvent(ThingListEvent.PASTE_PROPERTIES);
                            break;
                        case ThingListEvent.COPY_PATTERNS:
                            event = new ThingListEvent(ThingListEvent.COPY_PATTERNS);
                            break;
                        case ThingListEvent.PASTE_PATTERNS:
                            event = new ThingListEvent(ThingListEvent.PASTE_PATTERNS);
                            break;
                        case ThingListEvent.COPY_CLIENT_ID:
                            Clipboard.generalClipboard.setData(ClipboardFormats.TEXT_FORMAT, listItem.thing.id.toString());
                            break;
                        case ThingListEvent.COPY_SERVER_ID:
                            if (listItem.serverId > 0)
                            {
                                Clipboard.generalClipboard.setData(ClipboardFormats.TEXT_FORMAT, listItem.serverId.toString());
                            }
                            break;
                        case ThingListEvent.REMOVE:
                            event = new ThingListEvent(ThingListEvent.REMOVE);
                            break;
                        case ThingListEvent.COPY_ATTRIBUTES:
                            event = new ThingListEvent(ThingListEvent.COPY_ATTRIBUTES);
                            break;
                        case ThingListEvent.PASTE_ATTRIBUTES:
                            event = new ThingListEvent(ThingListEvent.PASTE_ATTRIBUTES);
                            break;
                        case ThingListEvent.MIGRATE_REPLACE:
                            event = new ThingListEvent(ThingListEvent.MIGRATE_REPLACE);
                            break;
                        case ThingListEvent.MIGRATE_NEW:
                            event = new ThingListEvent(ThingListEvent.MIGRATE_NEW);
                            break;
                        case ThingListEvent.DETECT_MIGRATED:
                            event = new ThingListEvent(ThingListEvent.DETECT_MIGRATED);
                            break;
                        case ThingListEvent.UNMARK_MIGRATED:
                            event = new ThingListEvent(ThingListEvent.UNMARK_MIGRATED);
                            break;
                        case ThingListEvent.CLEAR_MIGRATED:
                            event = new ThingListEvent(ThingListEvent.CLEAR_MIGRATED);
                            break;
                        case ThingListEvent.SWAP_WITH_ID:
                            event = new ThingListEvent(ThingListEvent.SWAP_WITH_ID);
                            break;
                        case ThingListEvent.SELECT_WHOLE_CATEGORY:
                            selectEntireCategory();
                            break;
                        case ThingListEvent.PIXEL_ALIGN_CENTER:
                            event = new ThingListEvent(ThingListEvent.PIXEL_ALIGN_CENTER);
                            break;
                        case ThingListEvent.PIXEL_ALIGN_FLOOR:
                            event = new ThingListEvent(ThingListEvent.PIXEL_ALIGN_FLOOR);
                            break;
                        case ThingListEvent.PIXEL_ALIGN_BOTH:
                            event = new ThingListEvent(ThingListEvent.PIXEL_ALIGN_BOTH);
                            break;
                        default:
                            if (type && type.indexOf(ThingListEvent.MOVE_TO_SUBCATEGORY + ":") == 0)
                            {
                                event = new ThingListEvent(
                                        ThingListEvent.MOVE_TO_SUBCATEGORY,
                                        type.substring((ThingListEvent.MOVE_TO_SUBCATEGORY + ":").length));
                            }
                            break;
                    }

                    if (event)
                    {
                        dispatchEvent(event);
                    }
                }
            }
        }

        otlib_internal function onContextMenuDisplaying(index:int, menu:ContextMenu):void
        {
            if (hasEventListener(ThingListEvent.DISPLAYING_CONTEXT_MENU))
            {
                dispatchEvent(new ThingListEvent(ThingListEvent.DISPLAYING_CONTEXT_MENU));
            }

            var isItem:Boolean = false;
            var canMove:Boolean = false;
            if (index >= 0 && dataProvider && index < dataProvider.length)
            {
                var listItem:ThingListItem = dataProvider.getItemAt(index) as ThingListItem;
                if (listItem && listItem.thing)
                {
                    isItem = ThingCategory.isItemFamily(listItem.thing.category);
                    canMove = ThingCategory.hasSubcategoryTree(listItem.thing.category);
                }
            }
            var attrEnabled:Boolean = isItem && otbLoaded;
            rebuildMoveToSubcategoryMenu(menu, index, canMove);

            function setEnabled(data:String, enabled:Boolean):void
            {
                ThingRendererBase.setMenuItemEnabled(menu, data, enabled);
            }

            if (referenceMode)
            {
                for each (var menuItem:* in menu.items)
                {
                    if (menuItem)
                        menuItem.enabled = false;
                }

                setEnabled(ThingListEvent.MIGRATE_REPLACE, !this.multipleSelected);
                setEnabled(ThingListEvent.MIGRATE_NEW, true);
                setEnabled(ThingListEvent.DETECT_MIGRATED, true);
                setEnabled(ThingListEvent.UNMARK_MIGRATED, true);
                setEnabled(ThingListEvent.CLEAR_MIGRATED, true);
                setEnabled(ThingListEvent.COPY_CLIENT_ID, true);
                ThingRendererBase.setSwapWithIdPresent(menu, false);
                return;
            }

            setEnabled(ThingListEvent.MIGRATE_REPLACE, false);
            setEnabled(ThingListEvent.MIGRATE_NEW, false);
            setEnabled(ThingListEvent.DETECT_MIGRATED, false);
            setEnabled(ThingListEvent.UNMARK_MIGRATED, false);
            setEnabled(ThingListEvent.CLEAR_MIGRATED, false);
            setEnabled(ThingListEvent.MOVE_TO_SUBCATEGORY, canMove && subCategoryProvider != null && !referenceMode);
            ThingRendererBase.setSwapWithIdPresent(menu, pokeMythDatEnabled);
            setEnabled(ThingListEvent.SWAP_WITH_ID, pokeMythDatEnabled);
            updatePixelAlignMenu(menu, isItem);

            if (this.multipleSelected)
            {
                setEnabled(ThingListEvent.EDIT, false);
                setEnabled(ThingListEvent.BULK_EDIT, true);
                setEnabled(ThingListEvent.CHANGE_CATEGORY, true);
                setEnabled(ThingListEvent.COPY_OBJECT, false);
                setEnabled(ThingListEvent.COPY_PATTERNS, false);
                setEnabled(ThingListEvent.COPY_PROPERTIES, false);
                setEnabled(ThingListEvent.COPY_ATTRIBUTES, false);

                setEnabled(ThingListEvent.PASTE_OBJECT, hasClipboardObject);
                setEnabled(ThingListEvent.PASTE_PATTERNS, hasClipboardPatterns);
                setEnabled(ThingListEvent.PASTE_PROPERTIES, hasClipboardProperties);
                setEnabled(ThingListEvent.PASTE_ATTRIBUTES, hasClipboardAttributes && attrEnabled);
            }
            else
            {
                this.setSelectedIndex(index, true);
                setEnabled(ThingListEvent.BULK_EDIT, false);
                setEnabled(ThingListEvent.CHANGE_CATEGORY, true);

                setEnabled(ThingListEvent.COPY_OBJECT, true);
                setEnabled(ThingListEvent.PASTE_OBJECT, hasClipboardObject);
                setEnabled(ThingListEvent.COPY_PATTERNS, true);
                setEnabled(ThingListEvent.PASTE_PATTERNS, hasClipboardPatterns);
                setEnabled(ThingListEvent.COPY_PROPERTIES, true);
                setEnabled(ThingListEvent.PASTE_PROPERTIES, hasClipboardProperties);
                setEnabled(ThingListEvent.COPY_ATTRIBUTES, attrEnabled);
                setEnabled(ThingListEvent.PASTE_ATTRIBUTES, hasClipboardAttributes && attrEnabled);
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
                case Keyboard.C:
                    if (event.ctrlKey)
                    {
                        switch (clipboardAction)
                        {
                            case 0:
                                dispatchEvent(new ThingListEvent(ThingListEvent.COPY_OBJECT));
                                break;
                            case 1:
                                dispatchEvent(new ThingListEvent(ThingListEvent.COPY_PATTERNS));
                                break;
                            case 2:
                                dispatchEvent(new ThingListEvent(ThingListEvent.COPY_PROPERTIES));
                                break;
                        }
                    }
                    break;
                case Keyboard.V:
                    if (event.ctrlKey)
                    {
                        switch (clipboardAction)
                        {
                            case 0:
                                dispatchEvent(new ThingListEvent(ThingListEvent.PASTE_OBJECT));
                                break;
                            case 1:
                                dispatchEvent(new ThingListEvent(ThingListEvent.PASTE_PATTERNS));
                                break;
                            case 2:
                                dispatchEvent(new ThingListEvent(ThingListEvent.PASTE_PROPERTIES));
                                break;
                        }
                    }
                    break;
                case Keyboard.DELETE:
                    dispatchEvent(new ThingListEvent(ThingListEvent.REMOVE));
                    break;
            }
        }

        // --------------------------------------
        // Getters / Setters
        // --------------------------------------

        public function get selectedThing():ThingType
        {
            if (this.selectedItem)
            {
                return this.selectedItem.thing;
            }
            return null;
        }

        /**
         * When list indices form a contiguous block, returns every slot ID from the
         * first to the last selected item (includes empty slots in between).
         */
        public function getContiguousSelectedIds():Vector.<uint>
        {
            var ids:Vector.<uint> = selectedIds;
            if (!selectedIndices || selectedIndices.length < 2)
                return ids;

            var indices:Vector.<int> = new Vector.<int>();
            var length:uint = selectedIndices.length;
            for (var i:uint = 0; i < length; i++)
                indices[indices.length] = selectedIndices[i];
            indices.sort(Array.NUMERIC);

            for (i = 1; i < indices.length; i++)
            {
                if (indices[i] != indices[i - 1] + 1)
                    return ids;
            }

            var firstItem:ThingListItem = dataProvider.getItemAt(indices[0]) as ThingListItem;
            var lastItem:ThingListItem = dataProvider.getItemAt(indices[indices.length - 1]) as ThingListItem;
            if (!firstItem || !lastItem || !firstItem.thing || !lastItem.thing)
                return ids;

            var expanded:Vector.<uint> = new Vector.<uint>();
            for (var id:uint = firstItem.thing.id; id <= lastItem.thing.id; id++)
                expanded[expanded.length] = id;

            return expanded;
        }

        public function get selectedThingItems():Vector.<ThingListItem>
        {
            var result:Vector.<ThingListItem> = new Vector.<ThingListItem>();
            if (this.selectedIndices)
            {
                var length:uint = selectedIndices.length;
                for (var i:uint = 0; i < length; i++)
                {
                    var item:ThingListItem = dataProvider.getItemAt(selectedIndices[i]) as ThingListItem;
                    if (item) result.push(item);
                }
            }
            return result;
        }

        public function get selectedThings():Vector.<ThingType>
        {
            var result:Vector.<ThingType> = new Vector.<ThingType>();
            if (this.selectedIndices)
            {
                var length:uint = selectedIndices.length;
                for (var i:uint = 0; i < length; i++)
                {
                    result[i] = dataProvider.getItemAt(selectedIndices[i]).thing;
                }
            }
            return result;
        }

        public function set selectedThings(value:Vector.<ThingType>):void
        {
            if (value)
            {
                var list:Vector.<int> = new Vector.<int>();
                var length:uint = value.length;
                for (var i:uint = 0; i < length; i++)
                {
                    var index:int = getIndexById(value[i].id);
                    if (index != -1)
                    {
                        list.push(index);
                    }
                }
                this.selectedIndices = list;
            }
        }

        private function dragMouseDown(event:MouseEvent):void
        {
            clearDragGesture();
            if (!thingDragEnabled || referenceMode)
                return;
            var index:int = indexUnderMouse(event);
            if (index < 0)
                return;
            _dragAnchor = new Point(event.stageX, event.stageY);
            if (indexIsSelected(index))
                _dragIds = selectedIds.slice();
            var item:ThingListItem = dataProvider.getItemAt(index) as ThingListItem;
            var category:String = item && item.thing ? item.thing.category : "";
            _dragFamily = ThingCategory.sidebarRootFor(category);
            if (systemManager)
            {
                systemManager.addEventListener(MouseEvent.MOUSE_MOVE, dragMouseMove, true);
                systemManager.addEventListener(MouseEvent.MOUSE_UP, dragMouseUp, true);
            }
        }

        private function dragMouseMove(event:MouseEvent):void
        {
            if (!_dragAnchor || !event.buttonDown)
                return;
            var dx:Number = event.stageX - _dragAnchor.x;
            var dy:Number = event.stageY - _dragAnchor.y;
            if (dx * dx + dy * dy < DRAG_THRESHOLD * DRAG_THRESHOLD)
                return;
            var ids:Vector.<uint> = _dragIds;
            if (!ids || ids.length == 0)
                ids = selectedIds;
            var family:String = _dragFamily;
            clearDragGesture();
            if (!ids || ids.length == 0 || !family)
                return;
            var payload:ThingDrag = new ThingDrag();
            payload.ids = ids;
            payload.family = family;
            var source:DragSource = new DragSource();
            source.addData(payload, DRAG_FORMAT);
            var proxy:IUIComponent = dragProxy(ids);
            DragManager.doDrag(this, source, event, proxy, -12, -12, 0.92, false);
        }

        private function dragMouseUp(event:MouseEvent):void
        {
            clearDragGesture();
        }

        private function clearDragGesture():void
        {
            _dragAnchor = null;
            _dragIds = null;
            _dragFamily = null;
            if (systemManager)
            {
                systemManager.removeEventListener(MouseEvent.MOUSE_MOVE, dragMouseMove, true);
                systemManager.removeEventListener(MouseEvent.MOUSE_UP, dragMouseUp, true);
            }
        }

        private function indexUnderMouse(event:MouseEvent):int
        {
            var node:DisplayObject = event.target as DisplayObject;
            while (node)
            {
                if (node is IItemRenderer)
                    return IItemRenderer(node).itemIndex;
                node = node.parent;
            }
            return -1;
        }

        private function indexIsSelected(index:int):Boolean
        {
            if (!selectedIndices)
                return false;
            for (var i:int = 0; i < selectedIndices.length; i++)
            {
                if (selectedIndices[i] == index)
                    return true;
            }
            return false;
        }

        private function dragProxy(ids:Vector.<uint>):Group
        {
            var box:Group = new Group();
            box.width = 36;
            box.height = 36;
            var thumb:BitmapData = proxyThumb(ids[0]);
            if (thumb)
            {
                var host:SpriteVisualElement = new SpriteVisualElement();
                host.width = thumb.width;
                host.height = thumb.height;
                host.addChild(new Bitmap(thumb));
                box.addElement(host);
            }
            if (ids.length > 1)
            {
                var badge:Label = new Label();
                badge.text = String(ids.length);
                badge.right = 0;
                badge.bottom = 0;
                badge.setStyle("fontSize", 11);
                badge.setStyle("fontFamily", "Inter");
                badge.setStyle("color", 0x111111);
                badge.setStyle("backgroundColor", 0xF5C518);
                badge.setStyle("paddingLeft", 3);
                badge.setStyle("paddingRight", 3);
                box.addElement(badge);
            }
            return box;
        }

        private function proxyThumb(id:uint):BitmapData
        {
            var index:int = getIndexById(id);
            if (index < 0 || !dataProvider)
                return null;
            var item:ThingListItem = dataProvider.getItemAt(index) as ThingListItem;
            if (!item)
                return null;
            var src:BitmapData = item.getBitmap();
            if (!src || src.width < 1 || src.height < 1)
                return null;
            var box:int = 32;
            var scale:Number = Math.min(box / src.width, box / src.height);
            if (scale > 1)
                scale = 1;
            var tw:int = Math.max(1, int(Math.round(src.width * scale)));
            var th:int = Math.max(1, int(Math.round(src.height * scale)));
            var copy:BitmapData = new BitmapData(tw, th, true, 0);
            var matrix:Matrix = new Matrix();
            matrix.scale(scale, scale);
            copy.draw(src, matrix);
            return copy;
        }

        private function updatePixelAlignMenu(menu:ContextMenu, itemFamily:Boolean):void
        {
            var resource:mx.resources.IResourceManager = ResourceManager.getInstance();
            var center:String = resource.getString("strings", "pixelAlignCenterBatch") || "Center | (batch)";
            var floor:String = resource.getString("strings", "pixelAlignFloorBatch") || "Floor (batch)";
            var both:String = resource.getString("strings", "pixelAlignBothBatch") || "Center + Floor (batch)";
            var reason:String = resource.getString("strings", "pixelAlignBlockedTip")
                    || "Not available for item categories.";
            if (itemFamily)
            {
                center += " — " + reason;
                floor += " — " + reason;
                both += " — " + reason;
            }
            ThingRendererBase.setMenuItemCaption(menu, ThingListEvent.PIXEL_ALIGN_CENTER, center);
            ThingRendererBase.setMenuItemCaption(menu, ThingListEvent.PIXEL_ALIGN_FLOOR, floor);
            ThingRendererBase.setMenuItemCaption(menu, ThingListEvent.PIXEL_ALIGN_BOTH, both);
        }

        private function rebuildMoveToSubcategoryMenu(menu:ContextMenu, itemIndex:int, canMove:Boolean):void
        {
            var moveItem:NativeMenuItem = ThingRendererBase.findMenuItemByData(menu, ThingListEvent.MOVE_TO_SUBCATEGORY);
            if (!moveItem)
                return;

            var sub:NativeMenu = new NativeMenu();
            if (canMove && subCategoryProvider != null && !referenceMode)
            {
                var groups:Array = subCategoryProvider();
                if (groups)
                    appendMoveMenuRows(sub, groups);
            }
            moveItem.submenu = sub;
            _moveMenuIndex = itemIndex;
        }

        private function appendMoveMenuRows(menu:NativeMenu, rows:Array):void
        {
            if (!menu || !rows)
                return;
            for (var i:int = 0; i < rows.length; i++)
            {
                var info:Object = rows[i];
                if (!info)
                    continue;
                var item:NativeMenuItem = new NativeMenuItem(String(info.label));
                if (info.children)
                {
                    var childMenu:NativeMenu = new NativeMenu();
                    appendMoveMenuRows(childMenu, info.children as Array);
                    item.submenu = childMenu;
                }
                else if (info.data)
                {
                    item.data = ThingListEvent.MOVE_TO_SUBCATEGORY + ":" + String(info.data);
                    item.addEventListener(Event.SELECT, moveToSubcategorySelectHandler);
                }
                menu.addItem(item);
            }
        }

        private var _moveMenuIndex:int = -1;

        private function moveToSubcategorySelectHandler(event:Event):void
        {
            var item:NativeMenuItem = event.target as NativeMenuItem;
            if (item)
                onContextMenuSelect(_moveMenuIndex, String(item.data));
        }
    }
}
