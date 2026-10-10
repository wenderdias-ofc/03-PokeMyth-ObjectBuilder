package ob.dock
{
    import flash.display.Graphics;
    import flash.events.MouseEvent;

    import mx.core.UIComponent;

    import ob.theme.Theme;
    import ob.ui.Motion;

    /**
     * 6px hit target with the same 1px line as ObDividerSkin.
     */
    public class DockSplitter extends UIComponent
    {
        public var vertical:Boolean = true;
        public var indexA:int = -1;
        public var indexB:int = -1;
        private var _accent:Number = 0;

        public function DockSplitter()
        {
            super();
            mouseChildren = false;
            addEventListener(MouseEvent.ROLL_OVER, hoverStart);
            addEventListener(MouseEvent.ROLL_OUT, hoverEnd);
            addEventListener(MouseEvent.MOUSE_DOWN, hoverStart);
            addEventListener(MouseEvent.MOUSE_UP, hoverEnd);
        }

        private function hoverStart(event:MouseEvent):void
        {
            fadeAccent(1);
        }

        private function hoverEnd(event:MouseEvent):void
        {
            fadeAccent(0);
        }

        private function fadeAccent(to:Number):void
        {
            var from:Number = _accent;
            Motion.play(Motion.HOVER_MS, function(t:Number):void
            {
                _accent = from + (to - from) * t;
                if (stage)
                    invalidateDisplayList();
            });
        }

        private function mix(from:uint, to:uint, t:Number):uint
        {
            if (t < 0)
                t = 0;
            if (t > 1)
                t = 1;
            var fr:int = (from >> 16) & 0xFF;
            var fg:int = (from >> 8) & 0xFF;
            var fb:int = from & 0xFF;
            var tr:int = (to >> 16) & 0xFF;
            var tg:int = (to >> 8) & 0xFF;
            var tb:int = to & 0xFF;
            var r:int = fr + int((tr - fr) * t);
            var g:int = fg + int((tg - fg) * t);
            var b:int = fb + int((tb - fb) * t);
            return (r << 16) | (g << 8) | b;
        }

        override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            super.updateDisplayList(unscaledWidth, unscaledHeight);
            try
            {
                var g:Graphics = graphics;
                g.clear();
                if (unscaledWidth < 1 || unscaledHeight < 1)
                    return;
                g.beginFill(mix(Theme.BORDER, Theme.ACCENT, _accent));
                if (vertical)
                {
                    var x:Number = Math.round((unscaledWidth - 1) / 2);
                    g.drawRect(x, 0, 1, unscaledHeight);
                    buttonMode = true;
                    useHandCursor = false;
                }
                else
                {
                    var y:Number = Math.round((unscaledHeight - 1) / 2);
                    g.drawRect(0, y, unscaledWidth, 1);
                }
                g.endFill();
            }
            catch (error:Error)
            {
                DockFaults.once("splitter", error);
            }
        }

        public function show(on:Boolean):void
        {
            visible = on;
            includeInLayout = on;
            mouseEnabled = on;
        }
    }
}
