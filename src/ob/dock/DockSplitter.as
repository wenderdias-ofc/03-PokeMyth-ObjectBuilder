package ob.dock
{
    import flash.display.Graphics;

    import mx.core.UIComponent;

    import ob.theme.Theme;

    /**
     * 6px hit target with the same 1px line as ObDividerSkin.
     */
    public class DockSplitter extends UIComponent
    {
        public var vertical:Boolean = true;
        public var indexA:int = -1;
        public var indexB:int = -1;

        public function DockSplitter()
        {
            super();
            mouseChildren = false;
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
                g.beginFill(Theme.BORDER);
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
