package otlib.things
{
    import flash.display.BitmapData;
    import flash.utils.ByteArray;

    import otlib.animation.FrameGroup;
    import otlib.sprites.SpriteData;

    /** Editor binding. Changed tiles become unsaved sprite data (id uint.MAX_VALUE). */
    public class EditorPixelTiles implements IPixelTileStore
    {
        private var _binding:BindableThingType;

        public function EditorPixelTiles(binding:BindableThingType)
        {
            _binding = binding;
        }

        public function readSprite(groupType:uint, frameGroup:FrameGroup, index:int):BitmapData
        {
            if (!_binding || index < 0)
                return null;
            return _binding.getSpriteBitmap(groupType, index);
        }

        public function spriteId(groupType:uint, frameGroup:FrameGroup, index:int):uint
        {
            if (!frameGroup || !frameGroup.spriteIndex || index < 0 || index >= frameGroup.spriteIndex.length)
                return 0;
            return frameGroup.spriteIndex[index];
        }

        public function writeSprite(groupType:uint, frameGroup:FrameGroup, index:int, pixels:ByteArray):Boolean
        {
            if (!_binding || !frameGroup || index < 0)
                return false;

            var origId:uint = 0;
            if (frameGroup.spriteIndex && index < frameGroup.spriteIndex.length)
                origId = frameGroup.spriteIndex[index];

            var sd:SpriteData = null;
            if (_binding.sprites && _binding.sprites[groupType] && index < _binding.sprites[groupType].length)
                sd = _binding.sprites[groupType][index];

            if (sd && origId != 0)
            {
                _binding.sprites[groupType][index] = SpriteData.createSpriteData(uint.MAX_VALUE, pixels);
                frameGroup.spriteIndex[index] = uint.MAX_VALUE;
                return true;
            }

            var newSd:SpriteData = SpriteData.createSpriteData(uint.MAX_VALUE, pixels);
            if (!newSd.isEmpty())
            {
                _binding.setSprite(groupType, index, newSd);
                return true;
            }
            return false;
        }
    }
}
