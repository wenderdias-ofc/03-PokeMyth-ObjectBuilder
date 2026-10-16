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
    import flash.display.DisplayObject;
    import flash.events.MouseEvent;

    import mx.collections.ArrayCollection;
    import mx.events.FlexEvent;

    import spark.components.List;
    import spark.components.IItemRenderer;
    import otlib.utils.ThingListItem;

    [Exclude(kind="property", name="dataProvider")]

    public class ListBase extends List
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        private var _ensureIdIsVisible:uint = uint.MAX_VALUE;
        private var _scrollSave:ScrollPosition;
        private var _contextMenuEnabled:Boolean = true;
        private var _minId:uint;
        private var _maxId:uint;
        private var _rightClickGuardInstalled:Boolean = false;

        // --------------------------------------
        // Getters / Setters
        // --------------------------------------

        [Bindable("change")]
        [Bindable("valueCommit")]
        [Inspectable(category="General", defaultValue="0")]
        public function get selectedId():uint
        {
            if (this.selectedItem)
            {
                return this.selectedItem.id;
            }
            return 0;
        }

        public function set selectedId(value:uint):void
        {
            if (selectedId != value)
            {
                this.selectedIndex = getIndexById(value);
            }
        }

        public function get firstSelectedId():uint
        {
            if (selectedIndices && selectedIndices.length > 0)
                return idAtIndex(selectedIndices[0]);
            return 0;
        }

        public function get lastSelectedId():uint
        {
            if (selectedIndices && selectedIndices.length > 0)
                return idAtIndex(selectedIndices[selectedIndices.length - 1]);
            return 0;
        }

        public function get selectedIds():Vector.<uint>
        {
            var result:Vector.<uint> = new Vector.<uint>();

            if (selectedIndices)
            {
                var length:uint = selectedIndices.length;
                for (var i:uint = 0; i < length; i++)
                {
                    var id:uint = idAtIndex(selectedIndices[i]);
                    if (id > 0)
                        result.push(id);
                }
            }
            return result;
        }

        /** 0 when the selection index is stale for the current dataProvider. */
        private function idAtIndex(index:int):uint
        {
            if (!dataProvider || index < 0 || index >= dataProvider.length)
                return 0;
            var item:Object = dataProvider.getItemAt(index);
            if (!item || item.id == null)
                return 0;
            return uint(item.id);
        }

        public function set selectedIds(value:Vector.<uint>):void
        {
            if (value)
            {
                var indices:Vector.<int> = new Vector.<int>();
                var length:uint = value.length;
                if (length > 1)
                {
                    for (var i:uint = 0; i < length; i++)
                    {
                        var index:uint = getIndexById(value[i]);
                        if (index != -1)
                            indices[indices.length] = index;
                    }
                    this.selectedIndices = indices;
                }
                else if (length == 1)
                {
                    this.selectedIndex = getIndexById(value[0]);
                }
            }
        }

        public function get maxId():uint
        {
            return _maxId;
        }
        public function get minId():uint
        {
            return _minId;
        }
        public function get multipleSelected():Boolean
        {
            return (this.selectedIndices && this.selectedIndices.length > 1);
        }
        public function get isEmpty():Boolean
        {
            return (dataProvider.length == 0);
        }

        [Inspectable(category="General", defaultValue="true")]
        public function get contextMenuEnabled():Boolean
        {
            return _contextMenuEnabled;
        }
        public function set contextMenuEnabled(value:Boolean):void
        {
            if (_contextMenuEnabled != value)
            {
                _contextMenuEnabled = value;
            }
        }

        public function get length():uint
        {
            return dataProvider.length;
        }

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ListBase()
        {
            this.dataProvider = new ArrayCollection();
            this.addEventListener(FlexEvent.UPDATE_COMPLETE, updateCompleteHandler);
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        // --------------------------------------
        // Public
        // --------------------------------------

        private var _forceNextUpdate:Boolean = false;

        public function forceNextUpdate():void
        {
            _forceNextUpdate = true;
        }

        public function setListObjects(list:*):void
        {
            if (!list)
            {
                this.removeAll();
                return;
            }

            _minId = uint.MAX_VALUE;
            _maxId = 0;
            var length:uint = list.length;
            var changed:Boolean = _forceNextUpdate;
            _forceNextUpdate = false;

            // Check length first
            if (!changed && dataProvider.length != length)
            {
                changed = true;
            }

            for (var i:uint = 0; i < length; i++)
            {
                var object:IListObject = list[i];
                var id:uint = object.id;
                _minId = id < _minId ? id : _minId;
                _maxId = id > _maxId ? id : _maxId;

                // Check if item at this index is different (by ID or serverId for ThingListItem)
                if (!changed && i < dataProvider.length)
                {
                    var currentItem:IListObject = dataProvider.getItemAt(i) as IListObject;
                    if (!currentItem || currentItem.id != id)
                    {
                        changed = true;
                    }
                    else
                    {
                        // For ThingListItem, also compare serverId and category
                        var currentThingItem:ThingListItem = currentItem as ThingListItem;
                        var newThingItem:ThingListItem = object as ThingListItem;
                        if (currentThingItem && newThingItem)
                        {
                            // Compare serverId
                            if (currentThingItem.serverId != newThingItem.serverId)
                            {
                                changed = true;
                            }
                            // Compare category to detect category switches with overlapping IDs
                            else if (currentThingItem.thing && newThingItem.thing &&
                                    currentThingItem.thing.category != newThingItem.thing.category)
                            {
                                changed = true;
                            }
                        }
                    }
                }
            }

            if (!changed)
                return;

            // Drop indices that pointed at the previous provider before it is replaced.
            this.selectedIndex = -1;

            if (list is Array && dataProvider is ArrayCollection)
            {
                ArrayCollection(dataProvider).source = list as Array;
            }
            else
            {
                this.removeAll();
                for (i = 0; i < length; i++)
                {
                    dataProvider.addItem(list[i]);
                }
            }
        }

        public function removeSelectedIndices():void
        {
            var selectedIndices:Vector.<int> = this.selectedIndices;
            if (selectedIndices)
            {
                selectedIndices.sort(Array.NUMERIC);
                var length:uint = selectedIndices.length;
                for (var i:int = length - 1; i >= 0; i--)
                {
                    dataProvider.removeItemAt(selectedIndices[i]);
                }
            }
        }

        public function removeAll():void
        {
            _minId = 0;
            _maxId = 0;
            this.selectedIndex = -1;
            if (dataProvider)
                dataProvider.removeAll();
        }

        public function getIndexById(id:uint):int
        {
            var length:uint = dataProvider.length;
            for (var i:uint = 0; i < length; i++)
            {
                if (dataProvider.getItemAt(i).id == id)
                {
                    return i;
                }
            }
            return -1;
        }

        public function getIndexOf(object:IListObject):int
        {
            if (object)
            {
                return this.dataProvider.getItemIndex(object);
            }
            return -1;
        }

        public function getObjectAt(index:int):IListObject
        {
            return this.dataProvider.getItemAt(index) as IListObject;
        }

        public function rememberScroll():void
        {
            if (dataGroup && dataProvider.length != 0)
            {
                var indicesInView:Vector.<int> = dataGroup.getItemIndicesInView();
                if (indicesInView && indicesInView.length != 0)
                {
                    var firstVisible:int = indicesInView[0];
                    var lastVisible:int = indicesInView[indicesInView.length - 1];
                    if (firstVisible < dataProvider.length && lastVisible < dataProvider.length)
                    {
                        _scrollSave = new ScrollPosition();
                        _scrollSave.horizontalPosition = dataGroup.horizontalScrollPosition;
                        _scrollSave.verticalPosition = dataGroup.verticalScrollPosition;
                        _scrollSave.firstVisible = dataProvider.getItemAt(firstVisible) as IListObject;
                        _scrollSave.lastVisible = dataProvider.getItemAt(lastVisible) as IListObject;
                    }
                }
            }
        }

        public function ensureIdIsVisible(id:uint):void
        {
            _ensureIdIsVisible = id;
            invalidateDisplayList();
        }

        public function refresh():void
        {
            ArrayCollection(dataProvider).refresh();
        }

        // --------------------------------------
        // Private
        // --------------------------------------

        private function onEnsureIdIsVisible(id:uint):void
        {
            if (this.isEmpty)
                return;

            var firstVisible:IListObject;
            var lastVisible:IListObject;

            if (_scrollSave)
            {
                firstVisible = _scrollSave.firstVisible;
                lastVisible = _scrollSave.lastVisible;
            }
            else
            {
                var indicesInView:Vector.<int> = (dataGroup && dataProvider) ? dataGroup.getItemIndicesInView() : null;
                if (!indicesInView || indicesInView.length == 0 || dataProvider.length == 0)
                    return;
                var firstIndex:int = indicesInView[0];
                var lastIndex:int = indicesInView[indicesInView.length - 1];
                if (firstIndex < 0 || lastIndex < 0 || firstIndex >= dataProvider.length || lastIndex >= dataProvider.length)
                    return;
                firstVisible = dataProvider.getItemAt(firstIndex) as IListObject;
                lastVisible = dataProvider.getItemAt(lastIndex) as IListObject;
            }
            // If scrollSave is from a different list (e.g. filter toggled), force scroll
            var scrollSaveInvalid:Boolean = _scrollSave &&
                ((firstVisible && firstVisible.id > id) || (lastVisible && lastVisible.id < id));

            var needsScroll:Boolean = scrollSaveInvalid ||
                (firstVisible && (id - 1) < firstVisible.id) ||
                (lastVisible && (id + 1) > lastVisible.id);
            var scrolled:Boolean = false;

            if (needsScroll)
            {
                var index:int = getIndexById(id);
                if (index != -1)
                {
                    ensureIndexIsVisible(index);
                    scrolled = true;
                }
            }

            if (!scrolled && _scrollSave)
            {
                dataGroup.horizontalScrollPosition = _scrollSave.horizontalPosition;
                dataGroup.verticalScrollPosition = _scrollSave.verticalPosition;
            }

            _scrollSave = null;
        }

        // --------------------------------------
        // Event Handlers
        // --------------------------------------

        protected function updateCompleteHandler(event:FlexEvent):void
        {
            installRightClickSelectionGuard();

            if (_ensureIdIsVisible != uint.MAX_VALUE)
            {
                onEnsureIdIsVisible(_ensureIdIsVisible);
                _ensureIdIsVisible = uint.MAX_VALUE;
            }
        }

        private function installRightClickSelectionGuard():void
        {
            if (_rightClickGuardInstalled || !dataGroup)
                return;

            dataGroup.addEventListener(MouseEvent.RIGHT_MOUSE_DOWN, rightMouseDownHandler, true);
            _rightClickGuardInstalled = true;
        }

        private function rightMouseDownHandler(event:MouseEvent):void
        {
            var renderer:IItemRenderer = findItemRenderer(event.target as DisplayObject);
            if (!renderer || renderer.itemIndex < 0)
                return;

            if (selectedIndices && selectedIndices.length > 1 && selectedIndices.indexOf(renderer.itemIndex) != -1)
                event.stopImmediatePropagation();
        }

        private function findItemRenderer(target:DisplayObject):IItemRenderer
        {
            var current:DisplayObject = target;
            while (current)
            {
                if (current is IItemRenderer)
                    return current as IItemRenderer;
                current = current.parent as DisplayObject;
            }
            return null;
        }
    }
}
