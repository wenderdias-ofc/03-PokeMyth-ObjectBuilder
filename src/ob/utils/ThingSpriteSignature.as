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
    import flash.display.BitmapData;
    import flash.geom.Rectangle;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    import by.blooddy.crypto.MD5;

    import otlib.animation.FrameGroup;
    import otlib.things.ThingType;
    import otlib.utils.SpriteExtent;

    /**
     * Visual identity keys used by Detect migrated.
     */
    public final class ThingSpriteSignature
    {
        /** Realigned keys skip objects whose fullest frame has fewer visible pixels. */
        public static const MIN_REALIGNED_PIXELS:uint = 16;

        public function ThingSpriteSignature()
        {
        }

        /**
         * Ordered digests of every non-empty sprite in every frame group.
         * Empty slots, sizes, layers, patterns and frame counts are not part of the key.
         */
        public static function exactKey(thing:ThingType, cache:SpriteHashCache):String
        {
            if (!thing || !cache || !thing.frameGroups)
                return null;

            var payload:ByteArray = new ByteArray();
            for (var type:uint = 0; type < thing.frameGroups.length; type++)
            {
                var group:FrameGroup = thing.frameGroups[type] as FrameGroup;
                if (!group || !group.spriteIndex)
                    continue;

                var spriteIndex:Vector.<uint> = group.spriteIndex;
                var length:uint = spriteIndex.length;
                for (var i:uint = 0; i < length; i++)
                    cache.writeDigest(spriteIndex[i], payload);
            }

            if (payload.length == 0)
                return null;

            var key:String = MD5.hashBytes(payload);
            payload.clear();
            return key;
        }

        /**
         * Each frame (group, layer, pattern, frame) is composed like the editor preview and
         * cropped to its visible pixels, so a whole-pixel shift such as Center | or Floor
         * keeps the same key.
         */
        public static function realignedKey(thing:ThingType, cache:SpriteHashCache):String
        {
            if (!thing || !cache || !thing.frameGroups)
                return null;

            var payload:ByteArray = new ByteArray();
            payload.endian = Endian.LITTLE_ENDIAN;
            var fullest:uint = 0;
            var tile:Rectangle = new Rectangle(0, 0, SpriteExtent.DEFAULT_SIZE, SpriteExtent.DEFAULT_SIZE);

            for (var type:uint = 0; type < thing.frameGroups.length; type++)
            {
                var group:FrameGroup = thing.frameGroups[type] as FrameGroup;
                if (!group || !group.spriteIndex || group.width == 0 || group.height == 0)
                    continue;

                var canvas:BitmapData = new BitmapData(group.width * SpriteExtent.DEFAULT_SIZE,
                        group.height * SpriteExtent.DEFAULT_SIZE, true, 0);
                for (var l:uint = 0; l < group.layers; l++)
                {
                    for (var z:uint = 0; z < group.patternZ; z++)
                    {
                        for (var y:uint = 0; y < group.patternY; y++)
                        {
                            for (var x:uint = 0; x < group.patternX; x++)
                            {
                                for (var f:uint = 0; f < group.frames; f++)
                                {
                                    var visible:uint = appendFrame(group, canvas, tile, cache, l, x, y, z, f, payload);
                                    if (visible > fullest)
                                        fullest = visible;
                                }
                            }
                        }
                    }
                }
                canvas.dispose();
            }

            if (fullest < MIN_REALIGNED_PIXELS)
            {
                payload.clear();
                return null;
            }

            var key:String = MD5.hashBytes(payload);
            payload.clear();
            return key;
        }

        /** Returns the visible pixel count of the frame, 0 when it is empty. */
        private static function appendFrame(group:FrameGroup,
                canvas:BitmapData,
                tile:Rectangle,
                cache:SpriteHashCache,
                layer:uint,
                patternX:uint,
                patternY:uint,
                patternZ:uint,
                frame:uint,
                payload:ByteArray):uint
        {
            canvas.fillRect(canvas.rect, 0);
            var size:uint = SpriteExtent.DEFAULT_SIZE;
            var drawn:Boolean = false;
            for (var w:uint = 0; w < group.width; w++)
            {
                for (var h:uint = 0; h < group.height; h++)
                {
                    var index:uint = group.getSpriteIndex(w, h, layer, patternX, patternY, patternZ, frame);
                    if (index >= group.spriteIndex.length)
                        continue;

                    var pixels:ByteArray = cache.readPixels(group.spriteIndex[index]);
                    if (!pixels)
                        continue;

                    pixels.position = 0;
                    tile.x = (group.width - w - 1) * size;
                    tile.y = (group.height - h - 1) * size;
                    canvas.setPixels(tile, pixels);
                    drawn = true;
                }
            }
            if (!drawn)
                return 0;

            var bounds:Rectangle = canvas.getColorBoundsRect(0xFF000000, 0, false);
            if (bounds.width == 0 || bounds.height == 0)
                return 0;

            var cropped:ByteArray = canvas.getPixels(bounds);
            payload.writeUnsignedInt(bounds.width);
            payload.writeUnsignedInt(bounds.height);
            payload.writeUTFBytes(MD5.hashBytes(cropped));
            cropped.clear();
            return canvas.threshold(canvas, bounds, bounds.topLeft, "!=", 0, 0, 0xFF000000, false);
        }
    }
}
