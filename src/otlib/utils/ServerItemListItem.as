/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.utils
{
    import flash.display.BitmapData;
    import flash.utils.ByteArray;

    import otlib.animation.FrameGroup;
    import otlib.components.IListObject;
    import otlib.things.ThingType;

    /**
     * List row for OTB slots sorted by Server ID.
     * id returns serverId for ListBase selection/pagination.
     */
    public class ServerItemListItem implements IListObject
    {
        public var serverId:uint;
        public var clientId:uint;
        public var datCategory:String;
        public var name:String;
        public var thing:ThingType;
        public var frameGroup:FrameGroup;
        public var pixels:ByteArray;
        public var outOfSync:Boolean;
        /** True when this server id has a pending edit that is not written yet. */
        public var dirty:Boolean;

        private var _bitmap:BitmapData;

        public function get id():uint
        {
            return serverId;
        }

        public function getBitmap(backgroundColor:uint = 0x00000000):BitmapData
        {
            if (pixels && thing && frameGroup && !_bitmap)
            {
                pixels.position = 0;
                _bitmap = new BitmapData(
                        Math.max(SpriteExtent.DEFAULT_SIZE, frameGroup.width * SpriteExtent.DEFAULT_SIZE),
                        Math.max(SpriteExtent.DEFAULT_SIZE, frameGroup.height * SpriteExtent.DEFAULT_SIZE),
                        true, backgroundColor);
                if (frameGroup.width != 0 &&
                        frameGroup.height != 0 &&
                        pixels.length == (_bitmap.width * _bitmap.height * 4))
                {
                    _bitmap.setPixels(_bitmap.rect, pixels);
                }

                pixels.clear();
                pixels = null;
            }
            return _bitmap;
        }

        public function dispose():void
        {
            if (_bitmap)
            {
                _bitmap.dispose();
                _bitmap = null;
            }
            if (pixels)
            {
                pixels.clear();
                pixels = null;
            }
            thing = null;
            frameGroup = null;
        }
    }
}
