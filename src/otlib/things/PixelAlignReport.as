package otlib.things
{
    public class PixelAlignReport
    {
        public var changedIds:Vector.<uint> = new Vector.<uint>();
        public var unchangedIds:Vector.<uint> = new Vector.<uint>();
        public var skippedIds:Vector.<uint> = new Vector.<uint>();
        public var skippedSets:uint;
        public var cancelled:Boolean;
        public var error:String;

        public function PixelAlignReport()
        {
        }
    }
}
