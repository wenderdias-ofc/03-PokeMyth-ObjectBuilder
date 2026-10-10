package ob.dock
{
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    import flash.display.DisplayObject;
    import flash.display.DisplayObjectContainer;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.events.KeyboardEvent;
    import flash.events.MouseEvent;
    import flash.geom.Point;
    import flash.geom.Rectangle;
    import flash.text.TextField;
    import flash.text.TextFieldAutoSize;
    import flash.text.TextFormat;
    import flash.ui.Keyboard;
    import flash.utils.Dictionary;
    import flash.utils.getQualifiedClassName;

    import mx.core.UIComponent;

    import spark.components.Group;
    import spark.layouts.BasicLayout;

    import ob.theme.Theme;
    import ob.ui.Motion;
    import ob.ui.PanelHeader;

    /**
     * Four fixed columns. Empty columns take no width and hide their splitter.
     * Panel bodies are reparented once; they are not recreated.
     */
    [Event(name="change", type="flash.events.Event")]
    [Event(name="metricsHold", type="flash.events.Event")]
    [Event(name="metricsRelease", type="flash.events.Event")]
    [Event(name="panelMoved", type="ob.dock.DockMoveEvent")]
    [Event(name="panelDragCancelled", type="flash.events.Event")]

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
        private var _host:DockHost;
        private var _parkLog:Boolean = false;
        private var _logBody:UIComponent;
        private var _zones:Vector.<DockDropZone> = new Vector.<DockDropZone>();
        private var _showDropZones:Boolean = false;
        private var _pressId:String = "";
        private var _pressX:Number = 0;
        private var _pressY:Number = 0;
        private var _pressHeader:PanelHeader;
        private var _dragPanelId:String = "";
        private var _ghost:Sprite;
        private var _indicator:Sprite;
        private var _focusWasInside:Boolean = false;
        private var _watched:Dictionary = new Dictionary();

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

        public function set host(value:DockHost):void
        {
            _host = value;
            invalidateProperties();
        }

        /** Item Editor and Dual mode keep the log in the footer. */
        public function set parkLogInFooter(value:Boolean):void
        {
            if (_parkLog == value)
                return;
            _parkLog = value;
            if (_host)
                _host.forceLog = value;
            invalidateProperties();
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

        override protected function commitProperties():void
        {
            super.commitProperties();
            try
            {
                syncParents();
            }
            catch (error:Error)
            {
                DockFaults.once("sync-parents", error);
            }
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
            var logShell:DockPanel = new DockPanel();
            logShell.panelId = DockLayoutModel.LOG;
            _panels[DockLayoutModel.LOG] = logShell;
            addElement(logShell);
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
            _zones.length = 0;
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
            var collapsed:int = DockLayoutModel.COLUMN_COUNT - visible.length;
            var strip:Number = _showDropZones ? 8 : 0;
            var inner:Number = Math.max(0, width - splitCount * SPLIT - collapsed * strip);
            var widths:Vector.<Number> = fitWidths(model.columns, mins, visible, inner);
            for (c = 0; c < DockLayoutModel.COLUMN_COUNT; c++)
                _colPixels[c] = 0;

            var x:Number = 0;
            var splitUsed:int = 0;
            var stackSplitUsed:int = 0;
            var lastVisible:int = -1;
            for (c = 0; c < DockLayoutModel.COLUMN_COUNT; c++)
            {
                if (mins[c] <= 0)
                {
                    if (strip > 0)
                    {
                        addZone(c, 0, x, 0, strip, height, true, true);
                        x += strip;
                    }
                    continue;
                }
                if (lastVisible >= 0 && splitUsed < _colSplit.length)
                {
                    var splitter:DockSplitter = _colSplit[splitUsed];
                    splitter.indexA = lastVisible;
                    splitter.indexB = c;
                    placeSplitter(splitter, x, 0, SPLIT, height, true);
                    x += SPLIT;
                    splitUsed++;
                }
                var colW:Number = widths[c];
                if (isNaN(colW) || colW < 1)
                    colW = 1;
                _colPixels[c] = colW;
                stackSplitUsed = layoutStack(model, c, x, 0, colW, height, stackSplitUsed);
                x += colW;
                lastVisible = c;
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
                if (isNaN(ph) || ph < minH)
                    ph = minH;
                if (isNaN(ph) || ph < 1)
                    ph = 1;
                if (isNaN(width) || width < 1)
                    width = 1;
                var panel:DockPanel = _panels[shown[i]] as DockPanel;
                panel.visible = true;
                panel.includeInLayout = true;
                panel.x = x;
                panel.y = yy;
                panel.setSlot(width, ph);
                if (_showDropZones)
                {
                    var topH:Number = ph * 0.25;
                    var midH:Number = ph * 0.5;
                    addZone(column, i, x, yy, width, topH, false, true);
                    var mid:DockDropZone = addZone(column, i, x, yy + topH, width, midH, false, true);
                    if (mid)
                    {
                        mid.swap = true;
                        mid.targetId = shown[i];
                        mid.line = mid.bounds.clone();
                    }
                    addZone(column, i + 1, x, yy + topH + midH, width, topH, false, false);
                }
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

        private function addZone(column:int, index:int, x:Number, y:Number,
                w:Number, h:Number, empty:Boolean, lineAtStart:Boolean = true):DockDropZone
        {
            if (!stage || isNaN(x) || isNaN(y))
                return null;
            var zone:DockDropZone = new DockDropZone(column, index, empty);
            var origin:Point = localToGlobal(new Point(x, y));
            var bw:Number = Math.max(1, w);
            var bh:Number = Math.max(1, h);
            zone.bounds = new Rectangle(origin.x, origin.y, bw, bh);
            if (empty)
                zone.line = zone.bounds.clone();
            else if (lineAtStart)
                zone.line = new Rectangle(origin.x, origin.y, bw, 2);
            else
                zone.line = new Rectangle(origin.x, origin.y + bh - 2, bw, 2);
            _zones.push(zone);
            return zone;
        }

        private function hideMissing(model:DockLayoutModel):void
        {
            for (var key:* in _panels)
            {
                var id:String = String(key);
                var panel:DockPanel = _panels[id] as DockPanel;
                if (!panel)
                    continue;
                var inFooter:Boolean = model.footer.indexOf(id) >= 0;
                var logParked:Boolean = id == DockLayoutModel.LOG && _logBody && _logBody.parent != panel;
                var hide:Boolean = model.isHidden(id) || logParked || (model.columnOf(id) < 0 && !inFooter);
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
                var scale:Number = sumMin > 0 ? inner / sumMin : 1;
                if (isNaN(scale) || scale < 0)
                    scale = 1;
                for (c = 0; c < visible.length; c++)
                {
                    var scaled:Number = mins[visible[c]] * scale;
                    if (isNaN(scaled) || scaled < 1)
                        scaled = 1;
                    out[visible[c]] = scaled;
                }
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
                var sized:Number = mins[col] + flex * share;
                if (isNaN(sized) || sized < 1)
                    sized = Math.max(1, mins[col]);
                out[col] = sized;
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

        /** Hide/show from the window menu: keep grid metrics quiet until the layout settles. */
        public function holdMetricsForVisibility():void
        {
            if (!Motion.dockEnabled)
                return;
            setSuppress(true);
            callLater(releaseVisibilityHold);
        }

        private function releaseVisibilityHold():void
        {
            if (!stage)
                return;
            Motion.play(Motion.MOVE_MS, null, function():void
            {
                if (stage)
                    setSuppress(false);
            });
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

        public function attachLog(body:UIComponent):void
        {
            _logBody = body;
            watchTree(body, DockLayoutModel.LOG);
            invalidateProperties();
        }

        private function syncParents():void
        {
            if (!_collected)
                adoptPanels();
            var model:DockLayoutModel = activeModel();
            var id:String;
            for (var key:* in _panels)
            {
                id = String(key);
                var panel:DockPanel = _panels[id] as DockPanel;
                if (!panel)
                    continue;
                watchTree(panel, id);
                if (id == DockLayoutModel.LOG)
                    continue;
                var footer:Boolean = model.footer.indexOf(id) >= 0;
                if (footer && _host && _host.stage)
                    moveToParent(panel, _host);
                else if (panel.parent != this && stage)
                    addElement(panel);
            }
            placeLog(model);
            if (_host)
            {
                _host.forceLog = _parkLog;
                _host.invalidateDisplayList();
            }
        }

        private function placeLog(model:DockLayoutModel):void
        {
            if (!_logBody)
                return;
            var shell:DockPanel = _panels[DockLayoutModel.LOG] as DockPanel;
            if (!shell)
            {
                shell = new DockPanel();
                shell.panelId = DockLayoutModel.LOG;
                _panels[DockLayoutModel.LOG] = shell;
                if (stage)
                    addElement(shell);
            }
            var inFooter:Boolean = _parkLog || model.footer.indexOf(DockLayoutModel.LOG) >= 0
                    || model.columnOf(DockLayoutModel.LOG) < 0;
            if (inFooter)
            {
                if (_host && _host.stage && _logBody.parent != _host)
                    _host.addChild(_logBody);
            }
            else if (shell.stage && _logBody.parent != shell)
            {
                shell.addElement(_logBody);
            }
        }

        private function moveToParent(child:DisplayObject, parent:DisplayObjectContainer):void
        {
            if (!child || !parent || child.parent == parent || !parent.stage)
                return;
            if (parent is DockHost)
                DockHost(parent).addChild(child);
            else if (parent is Group)
                Group(parent).addElement(child as UIComponent);
        }

        private function watchTree(root:DisplayObjectContainer, panelId:String):void
        {
            if (!root)
                return;
            var header:PanelHeader = root as PanelHeader;
            if (header)
            {
                if (!_watched[header])
                {
                    _watched[header] = panelId;
                    header.addEventListener(MouseEvent.MOUSE_DOWN, headerDown, false, 0, true);
                }
                else
                {
                    _watched[header] = panelId;
                }
                return;
            }
            var n:int = root.numChildren;
            for (var i:int = 0; i < n; i++)
            {
                var child:DisplayObject = root.getChildAt(i);
                if (child is DisplayObjectContainer)
                    watchTree(DisplayObjectContainer(child), panelId);
            }
        }

        private function headerDown(event:MouseEvent):void
        {
            var header:PanelHeader = event.currentTarget as PanelHeader;
            if (!header || !header.allowsPanelDrag(event))
                return;
            if (_drag)
                return;
            _pressHeader = header;
            _pressId = String(_watched[header]);
            _pressX = event.stageX;
            _pressY = event.stageY;
            if (stage)
            {
                stage.addEventListener(MouseEvent.MOUSE_MOVE, panelMove, false, 0, true);
                stage.addEventListener(MouseEvent.MOUSE_UP, panelUp, false, 0, true);
                stage.addEventListener(KeyboardEvent.KEY_DOWN, panelKey, false, 0, true);
            }
        }

        private function panelMove(event:MouseEvent):void
        {
            if (_pressId.length == 0)
                return;
            var dx:Number = event.stageX - _pressX;
            var dy:Number = event.stageY - _pressY;
            if (_dragPanelId.length == 0)
            {
                if (dx * dx + dy * dy < 25)
                    return;
                beginPanelDrag();
            }
            event.stopPropagation();
            moveGhost(event.stageX, event.stageY);
            showIndicator(event.stageX, event.stageY);
        }

        private function beginPanelDrag():void
        {
            _dragPanelId = _pressId;
            _showDropZones = true;
            setSuppress(true);
            var panel:DisplayObject = dragVisual();
            _focusWasInside = false;
            if (stage && stage.focus is DisplayObject && panel is DisplayObjectContainer)
                _focusWasInside = DisplayObjectContainer(panel).contains(DisplayObject(stage.focus));
            _ghost = new Sprite();
            _ghost.mouseEnabled = false;
            _ghost.mouseChildren = false;
            _ghost.alpha = 0.75;
            var title:String = _pressHeader && _pressHeader.title ? _pressHeader.title : _pressId;
            var field:TextField = new TextField();
            field.autoSize = TextFieldAutoSize.LEFT;
            field.defaultTextFormat = new TextFormat("Arial", 12, 0x111111, true);
            field.text = title;
            field.x = 8;
            field.y = 2;
            var gw:Number = Math.max(120, title.length * 8 + 24);
            _ghost.graphics.beginFill(Theme.ACCENT, 1);
            _ghost.graphics.drawRect(0, 0, gw, 22);
            _ghost.graphics.endFill();
            _ghost.addChild(field);
            _indicator = new Sprite();
            _indicator.mouseEnabled = false;
            if (stage)
            {
                stage.addChild(_ghost);
                stage.addChild(_indicator);
            }
            _ghost.alpha = 0;
            _indicator.alpha = 0;
            var ghost:Sprite = _ghost;
            var mark:Sprite = _indicator;
            Motion.play(Motion.HOVER_MS, function(t:Number):void
            {
                if (ghost)
                    ghost.alpha = 0.75 * t;
                if (mark)
                    mark.alpha = t;
            });
            invalidateDisplayList();
        }

        private function dragVisual():DisplayObject
        {
            if (_dragPanelId == DockLayoutModel.LOG)
                return _logBody;
            return _panels[_dragPanelId] as DisplayObject;
        }

        private function moveGhost(stageX:Number, stageY:Number):void
        {
            if (!_ghost || !stage)
                return;
            var limit:Rectangle = windowBounds();
            var x:Number = stageX + 8;
            var y:Number = stageY + 8;
            if (x < limit.x)
                x = limit.x;
            if (y < limit.y)
                y = limit.y;
            if (x + _ghost.width > limit.right)
                x = limit.right - _ghost.width;
            if (y + _ghost.height > limit.bottom)
                y = limit.bottom - _ghost.height;
            _ghost.x = x;
            _ghost.y = y;
        }

        private function windowBounds():Rectangle
        {
            var app:UIComponent = parentApplication as UIComponent;
            if (app && app.stage)
            {
                var origin:Point = app.localToGlobal(new Point(0, 0));
                var w:Number = app.width;
                var h:Number = app.height;
                if (isNaN(w) || w < 1)
                    w = stage.stageWidth;
                if (isNaN(h) || h < 1)
                    h = stage.stageHeight;
                return new Rectangle(origin.x, origin.y, w, h);
            }
            return new Rectangle(0, 0, stage.stageWidth, stage.stageHeight);
        }

        private function showIndicator(stageX:Number, stageY:Number):void
        {
            if (!_indicator)
                return;
            var zone:DockDropZone = zoneAt(stageX, stageY);
            _indicator.graphics.clear();
            if (!zone)
                return;
            if (zone.empty || zone.swap)
            {
                _indicator.graphics.lineStyle(2, Theme.ACCENT, 1);
                _indicator.graphics.drawRect(zone.bounds.x, zone.bounds.y, zone.bounds.width, zone.bounds.height);
                if (zone.swap)
                    drawSwapMark(zone.bounds);
            }
            else
            {
                _indicator.graphics.beginFill(Theme.ACCENT, 1);
                _indicator.graphics.drawRect(zone.line.x, zone.line.y, zone.line.width, 2);
                _indicator.graphics.endFill();
            }
        }

        private function drawSwapMark(bounds:Rectangle):void
        {
            var cx:Number = bounds.x + bounds.width * 0.5;
            var cy:Number = bounds.y + bounds.height * 0.5;
            _indicator.graphics.lineStyle(2, Theme.ACCENT, 1);
            _indicator.graphics.moveTo(cx - 14, cy - 4);
            _indicator.graphics.lineTo(cx + 10, cy - 4);
            _indicator.graphics.lineTo(cx + 4, cy - 10);
            _indicator.graphics.moveTo(cx + 10, cy - 4);
            _indicator.graphics.lineTo(cx + 4, cy + 2);
            _indicator.graphics.moveTo(cx + 14, cy + 4);
            _indicator.graphics.lineTo(cx - 10, cy + 4);
            _indicator.graphics.lineTo(cx - 4, cy + 10);
            _indicator.graphics.moveTo(cx - 10, cy + 4);
            _indicator.graphics.lineTo(cx - 4, cy - 2);
        }

        private function zoneAt(stageX:Number, stageY:Number):DockDropZone
        {
            var point:Point = new Point(stageX, stageY);
            var i:int;
            var footerHit:DockDropZone = null;
            if (_host)
                footerHit = _host.footerZoneAt(point, activeModel());
            for (i = 0; i < _zones.length; i++)
            {
                if (_zones[i].bounds.containsPoint(point))
                    return _zones[i];
            }
            return footerHit;
        }

        private function panelUp(event:MouseEvent):void
        {
            var started:Boolean = _dragPanelId.length > 0;
            var zone:DockDropZone = started ? zoneAt(event.stageX, event.stageY) : null;
            endPanelTracking();
            if (!started)
                return;
            if (!zone)
            {
                dispatchEvent(new Event("panelDragCancelled", true));
                finishPanelDrag();
                setSuppress(false);
                return;
            }
            dropOn(zone);
        }

        private function panelKey(event:KeyboardEvent):void
        {
            if (event.keyCode != Keyboard.ESCAPE)
                return;
            var started:Boolean = _dragPanelId.length > 0;
            endPanelTracking();
            if (started)
            {
                dispatchEvent(new Event("panelDragCancelled", true));
                finishPanelDrag();
                setSuppress(false);
            }
        }

        private function dropOn(zone:DockDropZone):void
        {
            var model:DockLayoutModel = activeModel();
            var id:String = _dragPanelId;
            var fromColumn:int = model.columnOf(id);
            var fromIndex:int = fromColumn >= 0 ? model.indexInColumn(id) : model.footerIndex(id);
            var shots:Vector.<Bitmap> = new Vector.<Bitmap>();
            captureShot(id, shots);
            if (zone.swap && zone.targetId)
                captureShot(zone.targetId, shots);
            var moved:Boolean = false;
            var swapped:Boolean = false;
            try
            {
                if (zone.swap && zone.targetId && zone.targetId != id)
                {
                    swapped = model.swapPanels(id, zone.targetId);
                    moved = swapped;
                }
                else if (!zone.swap)
                {
                    moved = model.place(id, zone.column, zone.index);
                }
            }
            catch (error:Error)
            {
                DockFaults.once("panel-drop", error);
            }
            finishPanelDrag();
            if (!moved)
            {
                discardShots(shots);
                return;
            }
            var landed:DockMoveEvent = new DockMoveEvent(id, fromColumn, fromIndex, zone.column, zone.index);
            landed.swapped = swapped;
            landed.otherId = zone.targetId;
            dispatchEvent(landed);
            dispatchEvent(new Event(Event.CHANGE, true));
            var panel:DisplayObject = id == DockLayoutModel.LOG ? _logBody : _panels[id] as DisplayObject;
            callLater(afterDrop, [panel, _focusWasInside, shots]);
        }

        private function captureShot(id:String, shots:Vector.<Bitmap>):void
        {
            if (!Motion.dockEnabled)
                return;
            var visual:DisplayObject = id == DockLayoutModel.LOG ? _logBody : _panels[id] as DisplayObject;
            if (!visual || !visual.stage)
                return;
            var w:int = int(Math.ceil(visual.width));
            var h:int = int(Math.ceil(visual.height));
            if (w < 2 || h < 2)
            {
                Motion.skip("panel too small");
                return;
            }
            try
            {
                var data:BitmapData = new BitmapData(w, h, true, 0);
                data.draw(visual);
                var shot:Bitmap = new Bitmap(data);
                shot.name = id;
                var origin:Point = visual.localToGlobal(new Point(0, 0));
                shot.x = origin.x;
                shot.y = origin.y;
                shots.push(shot);
            }
            catch (error:Error)
            {
                Motion.fail(error);
            }
        }

        private function discardShots(shots:Vector.<Bitmap>):void
        {
            if (!shots)
                return;
            for (var i:int = 0; i < shots.length; i++)
            {
                if (shots[i] && shots[i].bitmapData)
                    shots[i].bitmapData.dispose();
            }
            shots.length = 0;
        }

        private function finishPanelDrag():void
        {
            _dragPanelId = "";
            _showDropZones = false;
            fadeOverlay();
            invalidateProperties();
            invalidateDisplayList();
        }

        private function afterDrop(panel:DisplayObject, restore:Boolean, shots:Vector.<Bitmap>):void
        {
            if (!stage)
            {
                discardShots(shots);
                setSuppress(false);
                return;
            }
            invalidateDisplayList();
            playShots(shots);
            if (restore && panel is DisplayObjectContainer)
            {
                var list:UIComponent = findList(DisplayObjectContainer(panel));
                if (list)
                    list.setFocus();
            }
        }

        private function playShots(shots:Vector.<Bitmap>):void
        {
            if (!shots || shots.length == 0 || !Motion.dockEnabled)
            {
                discardShots(shots);
                setSuppress(false);
                return;
            }
            if (!stage)
            {
                discardShots(shots);
                setSuppress(false);
                return;
            }
            var fromX:Vector.<Number> = new Vector.<Number>();
            var fromY:Vector.<Number> = new Vector.<Number>();
            var toX:Vector.<Number> = new Vector.<Number>();
            var toY:Vector.<Number> = new Vector.<Number>();
            var toW:Vector.<Number> = new Vector.<Number>();
            var toH:Vector.<Number> = new Vector.<Number>();
            var i:int;
            for (i = 0; i < shots.length; i++)
            {
                var shot:Bitmap = shots[i];
                stage.addChild(shot);
                fromX.push(shot.x);
                fromY.push(shot.y);
                var visual:DisplayObject = shot.name == DockLayoutModel.LOG ? _logBody : _panels[shot.name] as DisplayObject;
                var dest:Point = visual && visual.stage ? visual.localToGlobal(new Point(0, 0)) : new Point(shot.x, shot.y);
                toX.push(dest.x);
                toY.push(dest.y);
                var dw:Number = visual ? visual.width : shot.width;
                var dh:Number = visual ? visual.height : shot.height;
                if (isNaN(dw) || dw < 1)
                    dw = shot.width;
                if (isNaN(dh) || dh < 1)
                    dh = shot.height;
                toW.push(dw);
                toH.push(dh);
                if (visual is UIComponent)
                    UIComponent(visual).alpha = 0;
            }
            var localShots:Vector.<Bitmap> = shots;
            Motion.play(Motion.MOVE_MS, function(t:Number):void
            {
                for (var k:int = 0; k < localShots.length; k++)
                {
                    var bmp:Bitmap = localShots[k];
                    if (!bmp)
                        continue;
                    bmp.x = fromX[k] + (toX[k] - fromX[k]) * t;
                    bmp.y = fromY[k] + (toY[k] - fromY[k]) * t;
                    var sw:Number = bmp.bitmapData ? bmp.bitmapData.width : 1;
                    var sh:Number = bmp.bitmapData ? bmp.bitmapData.height : 1;
                    if (sw < 1)
                        sw = 1;
                    if (sh < 1)
                        sh = 1;
                    bmp.scaleX = (sw + (toW[k] - sw) * t) / sw;
                    bmp.scaleY = (sh + (toH[k] - sh) * t) / sh;
                    bmp.alpha = 1;
                }
            }, function():void
            {
                for (var k:int = 0; k < localShots.length; k++)
                {
                    var bmp:Bitmap = localShots[k];
                    var visual:DisplayObject = bmp ? (bmp.name == DockLayoutModel.LOG ? _logBody : _panels[bmp.name] as DisplayObject) : null;
                    if (visual is UIComponent)
                        UIComponent(visual).alpha = 1;
                    if (bmp && bmp.parent)
                        bmp.parent.removeChild(bmp);
                }
                discardShots(localShots);
                if (stage)
                    setSuppress(false);
            });
        }

        private function findList(root:DisplayObjectContainer):UIComponent
        {
            var n:int = root.numChildren;
            for (var i:int = 0; i < n; i++)
            {
                var child:DisplayObject = root.getChildAt(i);
                var qname:String = child ? getQualifiedClassName(child) : "";
                if (child is UIComponent && (qname.indexOf("ThingList") >= 0 || qname.indexOf("SpriteList") >= 0))
                    return UIComponent(child);
                if (child is DisplayObjectContainer)
                {
                    var nested:UIComponent = findList(DisplayObjectContainer(child));
                    if (nested)
                        return nested;
                }
            }
            return null;
        }

        private function endPanelTracking():void
        {
            _pressId = "";
            _pressHeader = null;
            if (stage)
            {
                stage.removeEventListener(MouseEvent.MOUSE_MOVE, panelMove);
                stage.removeEventListener(MouseEvent.MOUSE_UP, panelUp);
                stage.removeEventListener(KeyboardEvent.KEY_DOWN, panelKey);
            }
        }

        private function fadeOverlay():void
        {
            var ghost:Sprite = _ghost;
            var mark:Sprite = _indicator;
            _ghost = null;
            _indicator = null;
            if (!ghost && !mark)
                return;
            Motion.play(Motion.HOVER_MS, function(t:Number):void
            {
                if (ghost)
                    ghost.alpha = 0.75 * (1 - t);
                if (mark)
                    mark.alpha = 1 - t;
            }, function():void
            {
                if (ghost && ghost.parent)
                    ghost.parent.removeChild(ghost);
                if (mark && mark.parent)
                    mark.parent.removeChild(mark);
            });
        }
    }
}
