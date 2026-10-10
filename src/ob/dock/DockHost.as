package ob.dock
{
    import flash.events.Event;
    import flash.events.MouseEvent;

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
            var content:UIComponent = contentChild();
            var footer:UIComponent = footerChild();
            var showFooter:Boolean = footer && footer.visible && model.footerVisible();
            var footerH:Number = 0;
            if (showFooter)
            {
                footerH = Math.round(height * model.footerWeight);
                var minH:Number = DockLayoutModel.minHeight(DockLayoutModel.LOG);
                if (footerH < minH)
                    footerH = minH;
                if (footerH > height - 80)
                    footerH = Math.max(minH, height - 80);
            }
            var splitH:Number = showFooter ? SPLIT : 0;
            var contentH:Number = Math.max(0, height - footerH - splitH);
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
            if (footer && showFooter)
            {
                footer.x = 0;
                footer.y = contentH + splitH;
                footer.width = width;
                footer.height = footerH;
            }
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
