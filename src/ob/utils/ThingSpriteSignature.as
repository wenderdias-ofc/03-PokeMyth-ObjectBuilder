/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Permission is hereby granted, free of charge, to any person obtaining a copy
*  of this software and associated documentation files (the "Software"), to deal
*  in the Software without restriction, including without limitation the rights
*  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
*  copies of the Software, and to permit persons to whom the Software is
*  furnished to do so, subject to the following conditions:
*
*  The above copyright notice and this permission notice shall be included in
*  all copies or substantial portions of the Software.
*
*  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
*  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
*  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
*  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
*  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
*  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
*  THE SOFTWARE.
*/

package ob.utils
{
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    import by.blooddy.crypto.MD5;

    import otlib.animation.FrameGroup;
    import otlib.sprites.Sprite;
    import otlib.sprites.SpriteStorage;
    import otlib.things.ThingType;

    /**
     * Visual identity of a thing: frame-group order, width/height, and sprite pixels
     * in stored frame/layer order. Empty things and things with no colored sprites
     * have no signature.
     */
    public final class ThingSpriteSignature
    {
        public function ThingSpriteSignature()
        {
        }

        public static function contentKey(thing:ThingType, sprites:SpriteStorage):String
        {
            if (!thing || !sprites || !thing.frameGroups || thing.frameGroups.length == 0)
                return null;

            var payload:ByteArray = new ByteArray();
            payload.endian = Endian.LITTLE_ENDIAN;
            var pixelBuf:ByteArray = new ByteArray();
            var colored:Boolean = false;

            for (var type:uint = 0; type < thing.frameGroups.length; type++)
            {
                var group:FrameGroup = thing.frameGroups[type] as FrameGroup;
                if (!group || !group.spriteIndex || group.spriteIndex.length == 0)
                    continue;

                payload.writeUnsignedInt(type);
                payload.writeUnsignedInt(group.width);
                payload.writeUnsignedInt(group.height);
                payload.writeUnsignedInt(group.spriteIndex.length);

                for (var i:uint = 0; i < group.spriteIndex.length; i++)
                {
                    if (!appendSprite(payload, pixelBuf, sprites, group.spriteIndex[i]))
                        continue;
                    colored = true;
                }
            }

            pixelBuf.clear();
            if (!colored)
            {
                payload.clear();
                return null;
            }

            payload.position = 0;
            var digest:String = MD5.hashBytes(payload);
            payload.clear();
            return digest;
        }

        private static function appendSprite(payload:ByteArray,
                pixelBuf:ByteArray,
                sprites:SpriteStorage,
                spriteId:uint):Boolean
        {
            if (spriteId == 0)
            {
                payload.writeByte(0);
                return false;
            }

            var sprite:Sprite = sprites.getSprite(spriteId);
            if (!sprite || sprite.isEmpty)
            {
                payload.writeByte(0);
                return false;
            }

            var pixels:ByteArray;
            try
            {
                pixels = sprite.getPixels(pixelBuf);
            }
            catch (error:Error)
            {
                payload.writeByte(0);
                return false;
            }

            if (!pixels || pixels.length == 0)
            {
                payload.writeByte(0);
                return false;
            }

            payload.writeByte(1);
            payload.writeBytes(pixels, 0, pixels.length);
            return true;
        }
    }
}
