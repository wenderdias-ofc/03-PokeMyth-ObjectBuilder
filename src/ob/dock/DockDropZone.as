package ob.dock
{
    import flash.geom.Rectangle;

    /** One insert slot or empty column/footer target, in global coordinates. */
    public class DockDropZone
    {
        public var column:int = -1;
        public var index:int = 0;
        public var empty:Boolean = false;
        public var swap:Boolean = false;
        public var targetId:String = "";
        public var bounds:Rectangle = new Rectangle();
        public var line:Rectangle = new Rectangle();

        public function DockDropZone(column:int, index:int, empty:Boolean)
        {
            this.column = column;
            this.index = index;
            this.empty = empty;
        }
    }
}
