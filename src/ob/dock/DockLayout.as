package ob.dock
{
    import flash.events.Event;
    import flash.events.MouseEvent;
    import flash.geom.Point;
    import flash.utils.Dictionary;

    import spark.components.Group;
    import spark.layouts.BasicLayout;

    /**
     * Four fixed columns. Empty columns take no width and hide their splitter.
     * Panel bodies are reparented once; they are not recreated.
     */
    [Event(name="change", type="flash.events.Event")]
    [Event(name="metricsHold", type="flash.events.Event")]
    [Event(name="metricsRelease", type="flash.events.Event")]

    public class DockLayout extends Group
    {
        public static const SPLIT:Number = 6;

        private var _model:DockLayoutModel;
        private var _panels:Dictionary = new Dictionary();
        private var _colSplit:Vector.<DockSplitter> = new Vector.<DockSplitter>();
        private var _stackSplit:Vector.<DockSplitter> = new Vector.<DockSplitter>();
        private var _collected:Boolean = false;
        private var _scale:Number = 1;
        private var _drag:DockSplitter;
        private var _dragStart:Number;
        private var _dragLeftPx:Number;
        private var _dragRightPx:Number;
        private var _colPixels:Vector.<Number> = new Vector.<Number>(DockLayoutModel.COLUMN_COUNT, true);
        private var _suppressDepth:int = 0;

        public function DockLayout()
        {
            super();
            layout = new BasicLayout();
            percentWidth = 100;
            percentHeight = 100;
        }

        public function get model():DockLayoutModel
        {
            return _model;
        }

        public function set model(value:DockLayoutModel):void
        {
            _model = value ? value : DockLayoutModel.createDefault();
            invalidateDisplayList();
        }

        public function set minScale(value:Number):void
        {
            _scale = value > 1 ? value : 1;
            invalidateDisplayList();
        }

        public function columnPixelWidth(index:int):Number
        {
            if (index < 0 || index >= _colPixels.length)
                return 0;
            return _colPixels[index];
        }

        public function minimumChromeWidth():Number
        {
            var model:DockLayoutModel = activeModel();
            var sum:Number = 0;
            var visible:int = 0;
            for (var c:int = 0; c < DockLayoutModel.COLUMN_COUNT; c++)
            {
                var m:Number = model.columnMinWidth(c, _scale);
                if (m > 0)
                {
                    sum += m;
                    visible++;
                }
            }
            if (visible > 1)
                sum += (visible - 1) * SPLIT;
            return sum;
        }

        override protected function createChildren():void
        {
            super.createChildren();
            var i:int;
            for (i = 0; i < DockLayoutModel.COLUMN_COUNT - 1; i++)
            {
                var col:DockSplitter = new DockSplitter();
                col.vertical = true;
                col.indexA = i;
                _colSplit.push(col);
                addElement(col);
                col.addEventListener(MouseEvent.MOUSE_DOWN, columnDragStart);
            }
            for (i = 0; i < 4; i++)
            {
                var stack:DockSplitter = new DockSplitter();
                stack.vertical = false;
                stack.indexA = i;
                _stackSplit.push(stack);
                addElement(stack);
                stack.addEventListener(MouseEvent.MOUSE_DOWN, stackDragStart);
            }
        }

        override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            super.updateDisplayList(unscaledWidth, unscaledHeight);
            try
            {
                layoutColumns(unscaledWidth, unscaledHeight);
            }
            catch (error:Error)
            {
                DockFaults.once("columns", error);
            }
        }

        public function adoptPanels():void
        {
            if (_collected)
                return;
            var found:Vector.<DockPanel> = new Vector.<DockPanel>();
            var i:int;
            for (i = 0; i < numElements; i++)
            {
                var panel:DockPanel = getElementAt(i) as DockPanel;
                if (panel)
                    found.push(panel);
            }
            for (i = 0; i < found.length; i++)
            {
                var item:DockPanel = found[i];
                if (item.parent == this)
                    removeElement(item);
                _panels[item.panelId] = item;
                addElement(item);
            }
            _collected = true;
            invalidateDisplayList();
        }

        private function activeModel():DockLayoutModel
        {
            if (!_model)
                _model = DockLayoutModel.createDefault();
            return _model;
        }

        private function layoutColumns(width:Number, height:Number):void
        {
            if (!_collected)
                adoptPanels();
            var model:DockLayoutModel = activeModel();
            model.normalize();
            var mins:Vector.<Number> = new Vector.<Number>(DockLayoutModel.COLUMN_COUNT, true);
            var visible:Vector.<int> = new Vector.<int>();
            var c:int;
            for (c = 0; c < DockLayoutModel.COLUMN_COUNT; c++)
            {
                mins[c] = model.columnMinWidth(c, _scale);
                if (mins[c] > 0)
                    visible.push(c);
            }
            var splitCount:int = visible.length > 1 ? visible.length - 1 : 0;
            var inner:Number = Math.max(0, width - splitCount * SPLIT);
            var widths:Vector.<Number> = fitWidths(model.columns, mins, visible, inner);
            for (c = 0; c < DockLayoutModel.COLUMN_COUNT; c++)
                _colPixels[c] = 0;

            var x:Number = 0;
            var splitUsed:int = 0;
            var stackSplitUsed:int = 0;
            for (var v:int = 0; v < visible.length; v++)
            {
                var col:int = visible[v];
                var colW:Number = widths[col];
                _colPixels[col] = colW;
                stackSplitUsed = layoutStack(model, col, x, 0, colW, height, stackSplitUsed);
                x += colW;
                if (v < visible.length - 1)
                {
                    var splitter:DockSplitter = _colSplit[splitUsed];
                    splitter.indexA = col;
                    splitter.indexB = visible[v + 1];
                    placeSplitter(splitter, x, 0, SPLIT, height, true);
                    x += SPLIT;
                    splitUsed++;
                }
            }
            for (c = splitUsed; c < _colSplit.length; c++)
                _colSplit[c].show(false);
            for (c = stackSplitUsed; c < _stackSplit.length; c++)
                _stackSplit[c].show(false);
            hideMissing(model);
        }

        private function layoutStack(model:DockLayoutModel, column:int,
                x:Number, y:Number, width:Number, height:Number, splitCursor:int):int
        {
            var ids:Vector.<String> = model.stacks[column];
            var shown:Vector.<String> = new Vector.<String>();
            var wts:Vector.<Number> = new Vector.<Number>();
            var i:int;
            for (i = 0; i < ids.length; i++)
            {
                if (model.isHidden(ids[i]))
                    continue;
                if (!_panels[ids[i]])
                    continue;
                shown.push(ids[i]);
                var wt:Number = i < model.weights[column].length ? model.weights[column][i] : 1;
                wts.push(wt);
            }
            normalize(wts);
            var gaps:int = shown.length > 1 ? shown.length - 1 : 0;
            var inner:Number = Math.max(0, height - gaps * SPLIT);
            var yy:Number = y;
            for (i = 0; i < shown.length; i++)
            {
                var ph:Number = inner * wts[i];
                var minH:Number = DockLayoutModel.minHeight(shown[i]) * _scale;
                if (ph < minH)
                    ph = minH;
                var panel:DockPanel = _panels[shown[i]] as DockPanel;
                panel.visible = true;
                panel.includeInLayout = true;
                panel.x = x;
                panel.y = yy;
                panel.setSlot(width, ph);
                yy += ph;
                if (i < shown.length - 1 && splitCursor < _stackSplit.length)
                {
                    var splitter:DockSplitter = _stackSplit[splitCursor];
                    splitter.indexA = column;
                    splitter.indexB = i;
                    placeSplitter(splitter, x, yy, width, SPLIT, true);
                    yy += SPLIT;
                    splitCursor++;
                }
            }
            return splitCursor;
        }

        private function hideMissing(model:DockLayoutModel):void
        {
            for (var key:* in _panels)
            {
                var id:String = String(key);
                var panel:DockPanel = _panels[id] as DockPanel;
                if (!panel)
                    continue;
                var hide:Boolean = model.isHidden(id) || model.columnOf(id) < 0;
                if (hide)
                {
                    panel.visible = false;
                    panel.includeInLayout = false;
                    panel.setSlot(0, 0);
                }
            }
        }

        private function placeSplitter(splitter:DockSplitter, x:Number, y:Number,
                w:Number, h:Number, on:Boolean):void
        {
            splitter.show(on);
            splitter.x = x;
            splitter.y = y;
            splitter.width = w;
            splitter.height = h;
        }

        private function fitWidths(fractions:Vector.<Number>, mins:Vector.<Number>,
                visible:Vector.<int>, inner:Number):Vector.<Number>
        {
            var out:Vector.<Number> = new Vector.<Number>(DockLayoutModel.COLUMN_COUNT, true);
            var c:int;
            for (c = 0; c < DockLayoutModel.COLUMN_COUNT; c++)
                out[c] = 0;
            if (visible.length == 0 || inner <= 0)
                return out;
            var sumMin:Number = 0;
            for (c = 0; c < visible.length; c++)
                sumMin += mins[visible[c]];
            if (sumMin >= inner)
            {
                var scale:Number = inner / sumMin;
                for (c = 0; c < visible.length; c++)
                    out[visible[c]] = mins[visible[c]] * scale;
                return out;
            }
            var flex:Number = inner - sumMin;
            var fracSum:Number = 0;
            for (c = 0; c < visible.length; c++)
                fracSum += fractions[visible[c]];
            if (fracSum <= 0)
                fracSum = visible.length;
            for (c = 0; c < visible.length; c++)
            {
                var col:int = visible[c];
                var share:Number = fractions[col] / fracSum;
                out[col] = mins[col] + flex * share;
            }
            return out;
        }

        private function columnDragStart(event:MouseEvent):void
        {
            var splitter:DockSplitter = event.currentTarget as DockSplitter;
            if (!splitter || splitter.indexA < 0 || splitter.indexB < 0)
                return;
            event.stopImmediatePropagation();
            beginDrag(splitter, event, true);
        }

        private function stackDragStart(event:MouseEvent):void
        {
            var splitter:DockSplitter = event.currentTarget as DockSplitter;
            if (!splitter)
                return;
            event.stopImmediatePropagation();
            beginDrag(splitter, event, false);
        }

        private function beginDrag(splitter:DockSplitter, event:MouseEvent, column:Boolean):void
        {
            _drag = splitter;
            var point:Point = new Point(event.stageX, event.stageY);
            _dragStart = column ? point.x : point.y;
            if (column)
            {
                _dragLeftPx = _colPixels[splitter.indexA];
                _dragRightPx = _colPixels[splitter.indexB];
            }
            else
            {
                _dragLeftPx = 0;
                _dragRightPx = 0;
            }
            setSuppress(true);
            if (stage)
            {
                stage.addEventListener(MouseEvent.MOUSE_MOVE, dragMove, false, 0, true);
                stage.addEventListener(MouseEvent.MOUSE_UP, dragEnd, false, 0, true);
            }
        }

        private function dragMove(event:MouseEvent):void
        {
            if (!_drag || !stage)
                return;
            try
            {
                if (_drag.vertical)
                    dragColumns(event.stageX - _dragStart);
                else
                    dragStack(event.stageY - _dragStart);
                invalidateDisplayList();
            }
            catch (error:Error)
            {
                DockFaults.once("splitter-drag", error);
            }
        }

        private function dragColumns(delta:Number):void
        {
            var model:DockLayoutModel = activeModel();
            var a:int = _drag.indexA;
            var b:int = _drag.indexB;
            var minA:Number = model.columnMinWidth(a, _scale);
            var minB:Number = model.columnMinWidth(b, _scale);
            var left:Number = _dragLeftPx + delta;
            var right:Number = _dragRightPx - delta;
            if (left < minA)
            {
                right -= (minA - left);
                left = minA;
            }
            if (right < minB)
            {
                left -= (minB - right);
                right = minB;
            }
            if (left < minA)
                left = minA;
            var total:Number = 0;
            var c:int;
            for (c = 0; c < DockLayoutModel.COLUMN_COUNT; c++)
                total += _colPixels[c];
            if (total <= 0)
                return;
            var next:Vector.<Number> = new Vector.<Number>(DockLayoutModel.COLUMN_COUNT, true);
            for (c = 0; c < DockLayoutModel.COLUMN_COUNT; c++)
                next[c] = _colPixels[c];
            next[a] = left;
            next[b] = right;
            var sum:Number = 0;
            for (c = 0; c < next.length; c++)
                sum += next[c];
            if (sum <= 0)
                return;
            for (c = 0; c < DockLayoutModel.COLUMN_COUNT; c++)
                model.columns[c] = next[c] / sum;
        }

        private function dragStack(delta:Number):void
        {
            var model:DockLayoutModel = activeModel();
            var column:int = _drag.indexA;
            var index:int = _drag.indexB;
            var ids:Vector.<String> = model.stacks[column];
            var shown:Vector.<int> = new Vector.<int>();
            var i:int;
            for (i = 0; i < ids.length; i++)
            {
                if (!model.isHidden(ids[i]))
                    shown.push(i);
            }
            if (index < 0 || index >= shown.length - 1)
                return;
            var topI:int = shown[index];
            var botI:int = shown[index + 1];
            var top:DockPanel = _panels[ids[topI]] as DockPanel;
            var bot:DockPanel = _panels[ids[botI]] as DockPanel;
            if (!top || !bot)
                return;
            var pair:Number = top.height + bot.height;
            if (pair <= 0)
                return;
            var topH:Number = top.height + delta;
            var minTop:Number = DockLayoutModel.minHeight(ids[topI]) * _scale;
            var minBot:Number = DockLayoutModel.minHeight(ids[botI]) * _scale;
            if (topH < minTop)
                topH = minTop;
            if (pair - topH < minBot)
                topH = pair - minBot;
            model.weights[column][topI] = topH / pair;
            model.weights[column][botI] = (pair - topH) / pair;
            var others:Number = 0;
            for (i = 0; i < model.weights[column].length; i++)
            {
                if (i != topI && i != botI)
                    others += model.weights[column][i];
            }
            var pairShare:Number = 1 - others;
            if (pairShare < 0.01)
                pairShare = 0.01;
            var local:Number = model.weights[column][topI] + model.weights[column][botI];
            if (local <= 0)
                return;
            model.weights[column][topI] = pairShare * (model.weights[column][topI] / local);
            model.weights[column][botI] = pairShare * (model.weights[column][botI] / local);
        }

        private function dragEnd(event:MouseEvent):void
        {
            if (stage)
            {
                stage.removeEventListener(MouseEvent.MOUSE_MOVE, dragMove);
                stage.removeEventListener(MouseEvent.MOUSE_UP, dragEnd);
            }
            _drag = null;
            setSuppress(false);
            dispatchEvent(new Event(Event.CHANGE, true));
        }

        private function setSuppress(on:Boolean):void
        {
            if (on)
                _suppressDepth++;
            else if (_suppressDepth > 0)
                _suppressDepth--;
            dispatchEvent(new Event(on ? "metricsHold" : "metricsRelease"));
        }

        public function holdMetrics():Boolean
        {
            return _suppressDepth > 0;
        }

        private static function normalize(values:Vector.<Number>):void
        {
            var sum:Number = 0;
            var i:int;
            for (i = 0; i < values.length; i++)
            {
                if (values[i] < 0 || isNaN(values[i]))
                    values[i] = 0;
                sum += values[i];
            }
            if (sum <= 0)
            {
                var even:Number = values.length > 0 ? 1 / values.length : 0;
                for (i = 0; i < values.length; i++)
                    values[i] = even;
                return;
            }
            for (i = 0; i < values.length; i++)
                values[i] = values[i] / sum;
        }
    }
}
