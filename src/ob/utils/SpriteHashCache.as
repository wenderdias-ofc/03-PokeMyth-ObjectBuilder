package ob.utils
{
    import flash.utils.ByteArray;

    import by.blooddy.crypto.MD5;

    import otlib.sprites.Sprite;
    import otlib.sprites.SpriteStorage;

    /**
     * MD5 of each sprite's decompressed ARGB pixels, with alpha-0 pixels zeroed,
     * computed once per sprite id. Blank, alert, unreadable and fully transparent
     * sprites are empty.
     */
    public final class SpriteHashCache
    {
        private static const UNKNOWN:uint = 0;
        private static const EMPTY:uint = 1;
        private static const HASHED:uint = 2;
        private static const DIGEST_SIZE:uint = 16;

        private var _sprites:SpriteStorage;
        private var _states:ByteArray;
        private var _digests:ByteArray;
        private var _pixels:ByteArray;

        public function SpriteHashCache(sprites:SpriteStorage)
        {
            _sprites = sprites;
            _states = new ByteArray();
            _digests = new ByteArray();
            _pixels = new ByteArray();
            ensureCapacity(sprites ? sprites.spritesCount : 0);
        }

        /** Appends the 16-byte digest of a non-empty sprite to out. */
        public function writeDigest(spriteId:uint, out:ByteArray):Boolean
        {
            if (spriteId == 0 || spriteId == uint.MAX_VALUE)
                return false;

            ensureCapacity(spriteId);
            var state:uint = _states[spriteId];
            if (state == UNKNOWN)
            {
                state = hashSprite(spriteId);
                _states[spriteId] = state;
            }
            if (state != HASHED)
                return false;

            out.writeBytes(_digests, spriteId * DIGEST_SIZE, DIGEST_SIZE);
            return true;
        }

        /** Normalized pixels of a non-empty sprite in a buffer reused by the next call. */
        public function readPixels(spriteId:uint):ByteArray
        {
            if (spriteId == 0 || spriteId == uint.MAX_VALUE)
                return null;

            ensureCapacity(spriteId);
            if (_states[spriteId] == EMPTY)
                return null;

            if (!loadPixels(spriteId))
            {
                _states[spriteId] = EMPTY;
                return null;
            }
            return _pixels;
        }

        public function dispose():void
        {
            _states.clear();
            _digests.clear();
            _pixels.clear();
            _sprites = null;
        }

        private function hashSprite(spriteId:uint):uint
        {
            if (!loadPixels(spriteId))
                return EMPTY;

            var hex:String = MD5.hashBytes(_pixels);
            var offset:uint = spriteId * DIGEST_SIZE;
            for (var i:uint = 0; i < DIGEST_SIZE; i++)
                _digests[offset + i] = (nibble(hex.charCodeAt(i * 2)) << 4) | nibble(hex.charCodeAt(i * 2 + 1));
            return HASHED;
        }

        private function loadPixels(spriteId:uint):Boolean
        {
            if (!_sprites)
                return false;

            var sprite:Sprite = _sprites.getSprite(spriteId);
            if (!sprite || sprite.isEmpty || sprite.id == uint.MAX_VALUE)
                return false;

            try
            {
                sprite.getPixels(_pixels);
            }
            catch (error:Error)
            {
                return false;
            }

            var colored:Boolean = false;
            var length:uint = _pixels.length;
            for (var i:uint = 0; i < length; i += 4)
            {
                if (_pixels[i] != 0)
                {
                    colored = true;
                    continue;
                }
                _pixels[i + 1] = 0;
                _pixels[i + 2] = 0;
                _pixels[i + 3] = 0;
            }
            return colored;
        }

        private function ensureCapacity(spriteId:uint):void
        {
            var needed:uint = spriteId + 1;
            if (needed <= _states.length)
                return;

            var capacity:uint = uint(Math.max(needed, _states.length * 1.25));
            _states.length = capacity;
            _digests.length = capacity * DIGEST_SIZE;
        }

        private static function nibble(code:uint):uint
        {
            return code <= 57 ? code - 48 : (code | 32) - 87;
        }
    }
}
