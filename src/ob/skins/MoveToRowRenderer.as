package ob.skins
{
    import spark.components.Label;
    import spark.components.supportClasses.ItemRenderer;

    import ob.components.MoveToRow;
    import ob.theme.Theme;

    public class MoveToRowRenderer extends ItemRenderer
    {
        private var _label:Label;

        public function MoveToRowRenderer()
        {
            super();
            autoDrawBackground = true;
            minHeight = 24;
            height = 24;
        }

        override public function set data(value:Object):void
        {
            super.data = value;
            if (_label)
                apply();
        }

        override protected function createChildren():void
        {
            super.createChildren();
            _label = new Label();
            _label.setStyle("fontFamily", Theme.FONT_FAMILY);
            _label.setStyle("fontSize", 12);
            _label.setStyle("verticalAlign", "middle");
            _label.left = 4;
            _label.right = 4;
            _label.top = 0;
            _label.bottom = 0;
            addElement(_label);
            apply();
        }

        private function apply():void
        {
            var row:MoveToRow = data as MoveToRow;
            if (!row || !_label)
            {
                if (_label)
                    _label.text = "";
                return;
            }
            var mark:String = "";
            if (row.expandable)
                mark = row.expanded ? "▾ " : "▸ ";
            var pad:String = "";
            var i:int = 0;
            while (i < row.depth)
            {
                pad += "    ";
                i++;
            }
            _label.text = pad + mark + row.label;
            _label.setStyle("color", row.muted ? Theme.TEXT_SECONDARY : Theme.TEXT_PRIMARY);
            toolTip = row.path ? row.path : row.label;
        }
    }
}
