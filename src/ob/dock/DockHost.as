package ob.dock
{
    import flash.events.Event;
    import flash.events.MouseEvent;
    import flash.geom.Point;
    import flash.geom.Rectangle;

    import mx.containers.Canvas;
    import mx.core.UIComponent;

    /**
     * Page stack plus a full-width footer. Canvas, not a Spark group, because
     * the page stack is an MX ViewStack and cannot live in a Spark display list.
     * The Item Editor page is inside that stack, so it keeps this footer.
     */
    [Event(name="change", type="flash.events.Event")]

    public class DockHost extends Canvas
    {
        public static const SPLIT:Number = 6;

        private var _model:DockLayoutModel;
        private var _splitter:DockSplitter;
        private var _dragStartY:Number;
        private var _dragFooter:Number;
        private var _dragging:Boolean = false;
        public var forceLog:Boolean = false;

        public function DockHost()
        {
            super();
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

        override protected function createChildren():void
        {
            super.createChildren();
            if (_splitter)
                return;
            _splitter = new DockSplitter();
            _splitter.vertical = false;
            addChild(_splitter);
            _splitter.addEventListener(MouseEvent.MOUSE_DOWN, dragStart);
        }

        override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            super.updateDisplayList(unscaledWidth, unscaledHeight);
            try
            {
                layoutHost(unscaledWidth, unscaledHeight);
            }
            catch (error:Error)
            {
                DockFaults.once("footer", error);
            }
        }

        private function contentChild():UIComponent
        {
            for (var i:int = 0; i < numChildren; i++)
            {
                var child:UIComponent = getChildAt(i) as UIComponent;
                if (!child || child == _splitter)
                    continue;
                if (child.id == "logPanel")
                    continue;
                return child;
            }
            return null;
        }

        private function footerChild():UIComponent
        {
            for (var i:int = 0; i < numChildren; i++)
            {
                var child:UIComponent = getChildAt(i) as UIComponent;
                if (child && child.id == "logPanel")
                    return child;
            }
            return null;
        }

        private function layoutHost(width:Number, height:Number):void
        {
            var model:DockLayoutModel = _model ? _model : DockLayoutModel.createDefault();
            if (forceLog)
            {
                for (var hidden:int = 0; hidden < numChildren; hidden++)
                {
                    var parked:DockPanel = getChildAt(hidden) as DockPanel;
                    if (parked)
                        parked.visible = false;
                }
            }
            var content:UIComponent = contentChild();
            var members:Vector.<UIComponent> = footerMembers(model);
            var showFooter:Boolean = members.length > 0;
            var footerH:Number = 0;
            if (showFooter)
            {
                footerH = Math.round(height * model.footerWeight);
                var minH:Number = 30;
                for (var m:int = 0; m < members.length; m++)
                {
                    var need:Number = memberMinHeight(members[m]);
                    if (need > minH)
                        minH = need;
                }
                if (isNaN(footerH) || footerH < minH)
                    footerH = minH;
                if (footerH > height - 80)
                    footerH = Math.max(minH, height - 80);
            }
            var splitH:Number = showFooter ? SPLIT : 0;
            var contentH:Number = Math.max(0, height - footerH - splitH);
            if (isNaN(contentH))
                contentH = 0;
            if (content)
            {
                content.x = 0;
                content.y = 0;
                content.width = width;
                content.height = contentH;
            }
            if (_splitter)
            {
                _splitter.show(showFooter);
                _splitter.x = 0;
                _splitter.y = contentH;
                _splitter.width = width;
                _splitter.height = splitH;
            }
            if (!showFooter)
                return;
            var gaps:int = members.length > 1 ? members.length - 1 : 0;
            var inner:Number = Math.max(1, footerH - gaps * SPLIT);
            var each:Number = inner / members.length;
            if (isNaN(each) || each < 1)
                each = 1;
            var y:Number = contentH + splitH;
            for (m = 0; m < members.length; m++)
            {
                var item:UIComponent = members[m];
                item.visible = true;
                item.x = 0;
                item.y = y;
                item.width = width > 1 ? width : 1;
                item.height = each;
                y += each;
            }
        }

        private function footerMembers(model:DockLayoutModel):Vector.<UIComponent>
        {
            var out:Vector.<UIComponent> = new Vector.<UIComponent>();
            var log:UIComponent = footerChild();
            if (forceLog && log && log.visible)
            {
                out.push(log);
                return out;
            }
            var i:int;
            for (i = 0; i < model.footer.length; i++)
            {
                if (model.isHidden(model.footer[i]))
                    continue;
                var child:UIComponent = memberById(model.footer[i]);
                if (child && child.visible)
                    out.push(child);
            }
            return out;
        }

        private function memberById(id:String):UIComponent
        {
            if (id == DockLayoutModel.LOG)
                return footerChild();
            for (var i:int = 0; i < numChildren; i++)
            {
                var panel:DockPanel = getChildAt(i) as DockPanel;
                if (panel && panel.panelId == id)
                    return panel;
            }
            return null;
        }

        private function memberMinHeight(child:UIComponent):Number
        {
            var panel:DockPanel = child as DockPanel;
            if (panel)
                return DockLayoutModel.minHeight(panel.panelId);
            return DockLayoutModel.minHeight(DockLayoutModel.LOG);
        }

        public function footerZoneAt(point:Point, model:DockLayoutModel):DockDropZone
        {
            if (!stage || !model)
                return null;
            var members:Vector.<UIComponent> = footerMembers(model);
            var zone:DockDropZone;
            var i:int;
            if (members.length == 0)
            {
                var band:Number = 48;
                var origin:Point = localToGlobal(new Point(0, Math.max(0, unscaledHeight - band)));
                zone = new DockDropZone(-1, 0, true);
                zone.bounds = new Rectangle(origin.x, origin.y, Math.max(1, width), band);
                zone.line = zone.bounds.clone();
                if (zone.bounds.containsPoint(point))
                    return zone;
                return null;
            }
            for (i = 0; i < members.length; i++)
            {
                var member:UIComponent = members[i];
                var top:Point = member.localToGlobal(new Point(0, 0));
                var mw:Number = Math.max(1, member.width);
                var mh:Number = Math.max(1, member.height);
                var target:String = member is DockPanel ? DockPanel(member).panelId : DockLayoutModel.LOG;
                zone = new DockDropZone(-1, i, false);
                zone.bounds = new Rectangle(top.x, top.y, mw, mh * 0.25);
                zone.line = new Rectangle(top.x, top.y, mw, 2);
                if (zone.bounds.containsPoint(point))
                    return zone;
                var mid:DockDropZone = new DockDropZone(-1, i, false);
                mid.swap = true;
                mid.targetId = target;
                mid.bounds = new Rectangle(top.x, top.y + mh * 0.25, mw, mh * 0.5);
                mid.line = mid.bounds.clone();
                if (mid.bounds.containsPoint(point))
                    return mid;
                if (i == members.length - 1)
                {
                    zone = new DockDropZone(-1, i + 1, false);
                    zone.bounds = new Rectangle(top.x, top.y + mh * 0.75, mw, mh * 0.25);
                    zone.line = new Rectangle(top.x, top.y + mh - 2, mw, 2);
                    if (zone.bounds.containsPoint(point))
                        return zone;
                }
            }
            return null;
        }

        private function dragStart(event:MouseEvent):void
        {
            if (!_splitter || !_splitter.visible)
                return;
            event.stopImmediatePropagation();
            _dragging = true;
            _dragStartY = event.stageY;
            var footer:UIComponent = footerChild();
            _dragFooter = footer ? footer.height : 0;
            if (stage)
            {
                stage.addEventListener(MouseEvent.MOUSE_MOVE, dragMove, false, 0, true);
                stage.addEventListener(MouseEvent.MOUSE_UP, dragEnd, false, 0, true);
            }
        }

        private function dragMove(event:MouseEvent):void
        {
            if (!_dragging)
                return;
            try
            {
                var model:DockLayoutModel = _model ? _model : DockLayoutModel.createDefault();
                _model = model;
                var footerH:Number = _dragFooter - (event.stageY - _dragStartY);
                var minH:Number = DockLayoutModel.minHeight(DockLayoutModel.LOG);
                if (footerH < minH)
                    footerH = minH;
                if (unscaledHeight > 0)
                {
                    var weight:Number = footerH / unscaledHeight;
                    if (weight < 0.05)
                        weight = 0.05;
                    if (weight > 0.6)
                        weight = 0.6;
                    model.footerWeight = weight;
                }
                invalidateDisplayList();
            }
            catch (error:Error)
            {
                DockFaults.once("footer-drag", error);
            }
        }

        private function dragEnd(event:MouseEvent):void
        {
            _dragging = false;
            if (stage)
            {
                stage.removeEventListener(MouseEvent.MOUSE_MOVE, dragMove);
                stage.removeEventListener(MouseEvent.MOUSE_UP, dragEnd);
            }
            dispatchEvent(new Event(Event.CHANGE, true));
        }
    }
}
