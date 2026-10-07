package otlib.things
{
    import flash.display.BitmapData;
    import flash.utils.ByteArray;
    import flash.utils.Dictionary;

    import otlib.animation.FrameGroup;
    import otlib.sprites.SpriteData;
    import otlib.utils.ChangeResult;
    import otlib.sprites.SpriteStorage;
    import otlib.utils.SpriteExtent;

    /**
     * In-memory SPR store. A sprite id used by more than one slot is copied
     * to a new id. A unique id is replaced in place. Identical pixels are not written.
     */
    public class StoragePixelTiles implements IPixelTileStore
    {
        private var _sprites:SpriteStorage;
        private var _counts:Dictionary;
        public var error:String;

        public function StoragePixelTiles(sprites:SpriteStorage, counts:Dictionary)
        {
            _sprites = sprites;
            _counts = counts;
        }

        public function readSprite(groupType:uint, frameGroup:FrameGroup, index:int):BitmapData
        {
            return readStored(spriteId(groupType, frameGroup, index));
        }

        public function readStored(id:uint):BitmapData
        {
            if (!_sprites)
                return null;
            var pixels:ByteArray = _sprites.getPixels(id);
            if (!pixels || pixels.length != SpriteExtent.DEFAULT_DATA_SIZE)
                return null;
            pixels.position = 0;
            var copy:BitmapData = new BitmapData(
                    SpriteExtent.DEFAULT_SIZE, SpriteExtent.DEFAULT_SIZE, true, 0);
            copy.setPixels(copy.rect, pixels);
            return copy;
        }

        public function spriteId(groupType:uint, frameGroup:FrameGroup, index:int):uint
        {
            if (!frameGroup || !frameGroup.spriteIndex || index < 0 || index >= frameGroup.spriteIndex.length)
                return 0;
            return frameGroup.spriteIndex[index];
        }

        public function writeSprite(groupType:uint, frameGroup:FrameGroup, index:int, pixels:ByteArray):Boolean
        {
            if (error || !_sprites || !frameGroup || !frameGroup.spriteIndex)
                return false;
            if (index < 0 || index >= frameGroup.spriteIndex.length)
                return false;
            if (!pixels || pixels.length != SpriteExtent.DEFAULT_DATA_SIZE)
                return false;

            var id:uint = frameGroup.spriteIndex[index];
            if (id != 0 && _sprites.compare(id, pixels))
                return false;

            pixels.position = 0;
            if (id == 0)
            {
                var added:ChangeResult = _sprites.addSprite(pixels);
                if (!added.done || !added.list || added.list.length == 0)
                {
                    error = added.message;
                    return false;
                }
                var newId:uint = SpriteData(added.list[0]).id;
                frameGroup.spriteIndex[index] = newId;
                _counts[newId] = 1;
                return true;
            }

            var count:uint = _counts[id] ? uint(_counts[id]) : 2;
            if (count <= 1)
            {
                var replaced:ChangeResult = _sprites.replaceSprite(id, pixels);
                if (!replaced.done)
                {
                    error = replaced.message;
                    return false;
                }
                return true;
            }

            var copy:ChangeResult = _sprites.addSprite(pixels);
            if (!copy.done || !copy.list || copy.list.length == 0)
            {
                error = copy.message;
                return false;
            }
            var created:uint = SpriteData(copy.list[0]).id;
            frameGroup.spriteIndex[index] = created;
            _counts[id] = count - 1;
            _counts[created] = 1;
            return true;
        }

    }
}
