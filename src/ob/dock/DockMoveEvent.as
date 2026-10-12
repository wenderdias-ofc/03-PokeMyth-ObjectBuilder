package ob.dock
{
    import flash.events.Event;

    public class DockMoveEvent extends Event
    {
        public static const MOVED:String = "panelMoved";

        public var panelId:String = "";
        public var fromColumn:int = -1;
        public var fromIndex:int = -1;
        public var toColumn:int = -1;
        public var toIndex:int = -1;
        public var swapped:Boolean = false;
        public var otherId:String = "";

        public function DockMoveEvent(panelId:String, fromColumn:int, fromIndex:int,
                toColumn:int, toIndex:int)
        {
            super(MOVED, false);
            this.panelId = panelId;
            this.fromColumn = fromColumn;
            this.fromIndex = fromIndex;
            this.toColumn = toColumn;
            this.toIndex = toIndex;
        }

        override public function clone():Event
        {
            var copy:DockMoveEvent = new DockMoveEvent(panelId, fromColumn, fromIndex, toColumn, toIndex);
            copy.swapped = swapped;
            copy.otherId = otherId;
            return copy;
        }
    }
}
