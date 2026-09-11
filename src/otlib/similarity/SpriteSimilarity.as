/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.similarity
{
    import flash.display.BitmapData;
    import flash.geom.Matrix;
    import flash.utils.ByteArray;

    import otlib.animation.FrameGroup;
    import otlib.things.FrameGroupType;
    import otlib.sprites.SpriteStorage;
    import otlib.things.ThingCategory;
    import otlib.things.ThingType;
    import otlib.things.ThingTypeStorage;
    import otlib.utils.SpriteExtent;

    /**
     * Visual sprite similarity search (ItemEditor ImageSimilarity port using FFT signatures).
     */
    public final class SpriteSimilarity
    {
        private static const SAMPLE_SIZE:uint = 32;
        private static const BLOCK_SIZE:uint = 4;

        public function SpriteSimilarity()
        {
            throw new Error("SpriteSimilarity is a static utility class.");
        }

        public static function findCandidates(sourceThing:ThingType,
                things:ThingTypeStorage,
                sprites:SpriteStorage,
                excludeClientId:uint,
                maxResults:uint):Array
        {
            var result:Array = [];
            if (!sourceThing || !things || !sprites || maxResults == 0)
                return result;

            var sourceSignature:Vector.<Number> = buildSignature(sourceThing, sprites);
            if (!sourceSignature)
                return result;

            var maxId:uint = things.itemsCount;
            var scored:Array = [];

            for (var clientId:uint = ThingTypeStorage.MIN_ITEM_ID; clientId <= maxId; clientId++)
            {
                if (clientId == excludeClientId)
                    continue;

                var candidate:ThingType = things.getThingType(clientId, ThingCategory.ITEM);
                if (!candidate)
                    continue;

                var signature:Vector.<Number> = buildSignature(candidate, sprites);
                if (!signature)
                    continue;

                var distance:Number = ImageSignature.compareSignature(sourceSignature, signature);
                scored.push({clientId: clientId, distance: distance});
            }

            scored.sortOn("distance", Array.NUMERIC);
            var count:uint = Math.min(maxResults, scored.length);
            for (var i:uint = 0; i < count; i++)
                result.push(scored[i]);

            return result;
        }

        private static function buildSignature(thing:ThingType, sprites:SpriteStorage):Vector.<Number>
        {
            var bitmap:BitmapData = getThingBitmap(thing, sprites);
            if (!bitmap)
                return null;

            var sample:BitmapData = new BitmapData(SAMPLE_SIZE, SAMPLE_SIZE, true, 0x00000000);
            var matrix:Matrix = new Matrix();
            matrix.scale(SAMPLE_SIZE / bitmap.width, SAMPLE_SIZE / bitmap.height);
            sample.draw(bitmap, matrix, null, null, null, true);
            bitmap.dispose();

            var fftBitmap:BitmapData = Fourier2D.fft2dRGB(sample, true);
            sample.dispose();

            var signature:Vector.<Number> = ImageSignature.calculateEuclideanDistance(fftBitmap, BLOCK_SIZE);
            fftBitmap.dispose();
            return signature;
        }

        private static function getThingBitmap(thing:ThingType, sprites:SpriteStorage):BitmapData
        {
            var frameGroup:FrameGroup = thing.getFrameGroup(FrameGroupType.DEFAULT);
            if (!frameGroup || frameGroup.spriteIndex.length == 0)
                return null;

            var spriteId:uint = frameGroup.spriteIndex[0];
            var pixels:ByteArray = sprites.getPixels(spriteId);
            if (!pixels)
                return null;

            var size:uint = SpriteExtent.DEFAULT_SIZE;
            var bitmap:BitmapData = new BitmapData(size, size, true, 0x00000000);
            pixels.position = 0;
            if (pixels.length >= size * size * 4)
                bitmap.setPixels(bitmap.rect, pixels);
            return bitmap;
        }
    }
}
