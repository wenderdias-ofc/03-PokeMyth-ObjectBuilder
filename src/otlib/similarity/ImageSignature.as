/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Port of ItemEditor ImageSimilarity/ImageUtils.cs
*/

package otlib.similarity
{
    import flash.display.BitmapData;
    import flash.geom.Rectangle;

    public final class ImageSignature
    {
        public function ImageSignature()
        {
            throw new Error("ImageSignature is a static utility class.");
        }

        public static function compareSignature(signature1:Vector.<Number>, signature2:Vector.<Number>):Number
        {
            if (!signature1 || !signature2 || signature1.length != signature2.length)
                return Number.MAX_VALUE;

            var blockCount:uint = signature1.length / 3;
            var rSum:Number = 0;
            var gSum:Number = 0;
            var bSum:Number = 0;

            for (var i:uint = 0; i < blockCount; i++)
            {
                var baseIndex:uint = i * 3;
                rSum += (signature1[baseIndex] - signature2[baseIndex]) * (signature1[baseIndex] - signature2[baseIndex]);
                gSum += (signature1[baseIndex + 1] - signature2[baseIndex + 1]) * (signature1[baseIndex + 1] - signature2[baseIndex + 1]);
                bSum += (signature1[baseIndex + 2] - signature2[baseIndex + 2]) * (signature1[baseIndex + 2] - signature2[baseIndex + 2]);
            }

            return Math.sqrt(rSum) + Math.sqrt(gSum) + Math.sqrt(bSum);
        }

        public static function calculateEuclideanDistance(bitmap:BitmapData, blockSize:uint):Vector.<Number>
        {
            var width:uint = bitmap.width;
            var height:uint = bitmap.height;
            var blockCount:uint = (width / blockSize) * (height / blockSize);
            var signature:Vector.<Number> = new Vector.<Number>(blockCount * 3, true);
            var pixels:Vector.<uint> = bitmap.getVector(bitmap.rect);
            var blockNum:uint = 0;

            for (var y:uint = 0; y < height; y += blockSize)
            {
                for (var x:uint = 0; x < width; x += blockSize)
                {
                    var rSum:Number = 0;
                    var gSum:Number = 0;
                    var bSum:Number = 0;

                    for (var blocky:uint = 0; blocky < blockSize; blocky++)
                    {
                        for (var blockx:uint = 0; blockx < blockSize; blockx++)
                        {
                            var color:uint = pixels[(y + blocky) * width + (x + blockx)];
                            rSum += (color >> 16) & 0xFF;
                            gSum += (color >> 8) & 0xFF;
                            bSum += color & 0xFF;
                        }
                    }

                    signature[blockNum * 3] = Math.sqrt(rSum);
                    signature[blockNum * 3 + 1] = Math.sqrt(gSum);
                    signature[blockNum * 3 + 2] = Math.sqrt(bSum);
                    blockNum++;
                }
            }

            normalizeSignature(signature);
            return signature;
        }

        public static function splitColorChannels(bitmap:BitmapData):Vector.<RGB>
        {
            var width:uint = bitmap.width;
            var height:uint = bitmap.height;
            var pixels:Vector.<uint> = bitmap.getVector(bitmap.rect);
            var rgb:Vector.<RGB> = new Vector.<RGB>(width * height, true);

            for (var i:uint = 0; i < pixels.length; i++)
            {
                var color:uint = pixels[i];
                var entry:RGB = new RGB();
                entry.r = (color >> 16) & 0xFF;
                entry.g = (color >> 8) & 0xFF;
                entry.b = color & 0xFF;
                rgb[i] = entry;
            }

            return rgb;
        }

        public static function reorderFrequencies(data:Vector.<RGB>, width:uint, height:uint):void
        {
            for (var i:uint = 0; i < height / 2; i++)
            {
                for (var k:uint = 0; k < width / 2; k++)
                {
                    var val1:RGB = data[i * width + k];
                    var val2:RGB = data[i * width + k + width / 2];
                    data[i * width + k] = data[(i + height / 2) * width + k + width / 2];
                    data[(i + height / 2) * width + k + width / 2] = val1;
                    data[i * width + k + width / 2] = data[(i + height / 2) * width + k];
                    data[(i + height / 2) * width + k] = val2;
                }
            }
        }

        public static function rgbToBitmap(data:Vector.<RGB>, width:uint, height:uint):BitmapData
        {
            var bitmap:BitmapData = new BitmapData(width, height, true, 0xFF000000);
            var pixels:Vector.<uint> = new Vector.<uint>(width * height, true);

            for (var i:uint = 0; i < data.length; i++)
            {
                var entry:RGB = data[i];
                pixels[i] = 0xFF000000 | (entry.r << 16) | (entry.g << 8) | entry.b;
            }

            bitmap.setVector(new Rectangle(0, 0, width, height), pixels);
            return bitmap;
        }

        public static function combineFFTChannels(rData:Vector.<RGB>, gData:Vector.<RGB>, bData:Vector.<RGB>,
                width:uint, height:uint):BitmapData
        {
            var combined:Vector.<RGB> = new Vector.<RGB>(rData.length, true);

            for (var i:uint = 0; i < rData.length; i++)
            {
                var entry:RGB = new RGB();
                entry.r = rData[i].r;
                entry.g = gData[i].g;
                entry.b = bData[i].b;
                combined[i] = entry;
            }

            return rgbToBitmap(combined, width, height);
        }

        private static function normalizeSignature(signature:Vector.<Number>):void
        {
            var blockCount:uint = signature.length / 3;
            var rTotal:Number = 0;
            var gTotal:Number = 0;
            var bTotal:Number = 0;
            var i:uint;

            for (i = 0; i < blockCount; i++)
            {
                rTotal += signature[i * 3];
                gTotal += signature[i * 3 + 1];
                bTotal += signature[i * 3 + 2];
            }

            if (rTotal == 0 || gTotal == 0 || bTotal == 0)
                return;

            for (i = 0; i < blockCount; i++)
            {
                signature[i * 3] /= rTotal;
                signature[i * 3 + 1] /= gTotal;
                signature[i * 3 + 2] /= bTotal;
            }
        }
    }
}
