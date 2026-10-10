package ob.dock
{
    import spark.components.Group;
    import spark.layouts.BasicLayout;

    /**
     * Shell around one existing panel body. The body stays the MXML child.
     */
    public class DockPanel extends Group
    {
        public var panelId:String = "";
        private var _slotW:Number = 0;
        private var _slotH:Number = 0;

        public function DockPanel()
        {
            super();
            layout = new BasicLayout();
            percentWidth = 100;
            percentHeight = 100;
        }

        public function setSlot(w:Number, h:Number):void
        {
            _slotW = w;
            _slotH = h;
            width = w;
            height = h;
            if (numElements > 0)
            {
                var child:Object = getElementAt(0);
                if (child)
                {
                    child.x = 0;
                    child.y = 0;
                    if ("width" in child)
                        child.width = w;
                    if ("height" in child)
                        child.height = h;
                }
            }
        }

    }
}
