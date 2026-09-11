/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Port of ItemEditor ImageSimilarity/Fourier.cs
*/

package otlib.similarity
{
    import flash.display.BitmapData;

    public final class Fourier2D
    {
        public function Fourier2D()
        {
            throw new Error("Fourier2D is a static utility class.");
        }

        public static function fft(x:Vector.<ComplexNumber>):Vector.<ComplexNumber>
        {
            var length:uint = x.length;
            if (length == 1)
                return new Vector.<ComplexNumber>([x[0].clone()]);

            if (length % 2 != 0)
                throw new Error("N is not a power of 2");

            var even:Vector.<ComplexNumber> = new Vector.<ComplexNumber>(length / 2, true);
            var k:uint;
            for (k = 0; k < length / 2; k++)
                even[k] = x[2 * k];

            var q:Vector.<ComplexNumber> = fft(even);
            var odd:Vector.<ComplexNumber> = new Vector.<ComplexNumber>(length / 2, true);
            for (k = 0; k < length / 2; k++)
                odd[k] = x[2 * k + 1];

            var r:Vector.<ComplexNumber> = fft(odd);
            var y:Vector.<ComplexNumber> = new Vector.<ComplexNumber>(length, true);

            for (k = 0; k < length / 2; k++)
            {
                var angle:Number = -2 * k * Math.PI / length;
                var wk:ComplexNumber = new ComplexNumber(Math.cos(angle), Math.sin(angle));
                var wr:ComplexNumber = wk.multiply(r[k]);
                y[k] = q[k].add(wr);
                y[k + length / 2] = q[k].subtract(wr);
            }

            return y;
        }

        public static function fft2d(input:Vector.<Vector.<ComplexNumber>>):Vector.<Vector.<ComplexNumber>>
        {
            var height:uint = input.length;
            var width:uint = input[0].length;
            var output:Vector.<Vector.<ComplexNumber>> = cloneMatrix(input);
            var row:Vector.<ComplexNumber> = new Vector.<ComplexNumber>(width, true);
            var h:uint;
            var i:uint;

            for (h = 0; h < height; h++)
            {
                for (i = 0; i < width; i++)
                    row[i] = output[h][i];
                row = fft(row);
                for (i = 0; i < width; i++)
                    output[h][i] = row[i];
            }

            var col:Vector.<ComplexNumber> = new Vector.<ComplexNumber>(height, true);
            for (h = 0; h < width; h++)
            {
                for (i = 0; i < height; i++)
                    col[i] = output[i][h];
                col = fft(col);
                for (i = 0; i < height; i++)
                    output[i][h] = col[i];
            }

            return output;
        }

        public static function fft2dRGB(bitmap:BitmapData, reorder:Boolean):BitmapData
        {
            var width:uint = bitmap.width;
            var height:uint = bitmap.height;
            var rgb:Vector.<RGB> = ImageSignature.splitColorChannels(bitmap);
            var scale:Number = 1.0 / Math.sqrt(width * height);

            var fftR:Vector.<RGB> = fftChannel(rgb, width, height, scale, "r", reorder);
            var fftG:Vector.<RGB> = fftChannel(rgb, width, height, scale, "g", reorder);
            var fftB:Vector.<RGB> = fftChannel(rgb, width, height, scale, "b", reorder);

            return ImageSignature.combineFFTChannels(fftR, fftG, fftB, width, height);
        }

        private static function fftChannel(source:Vector.<RGB>, width:uint, height:uint,
                scale:Number, channel:String, reorder:Boolean):Vector.<RGB>
        {
            var cmplx:Vector.<Vector.<ComplexNumber>> = new Vector.<Vector.<ComplexNumber>>(height, true);
            var y:uint;
            var x:uint;

            for (y = 0; y < height; y++)
            {
                cmplx[y] = new Vector.<ComplexNumber>(width, true);
                for (x = 0; x < width; x++)
                {
                    var value:Number = getChannel(source[y * width + x], channel) / 256.0;
                    cmplx[y][x] = new ComplexNumber(value);
                }
            }

            cmplx = fft2d(cmplx);

            var output:Vector.<RGB> = new Vector.<RGB>(width * height, true);
            var i:uint;
            for (i = 0; i < output.length; i++)
            {
                output[i] = new RGB();
                var magnitude:uint = Math.min(255, int(cmplx[i / width][i % width].modulus * 256.0 * scale));
                setChannel(output[i], channel, magnitude);
            }

            if (reorder)
                ImageSignature.reorderFrequencies(output, width, height);

            return output;
        }

        private static function getChannel(rgb:RGB, channel:String):uint
        {
            if (channel == "r") return rgb.r;
            if (channel == "g") return rgb.g;
            return rgb.b;
        }

        private static function setChannel(rgb:RGB, channel:String, value:uint):void
        {
            if (channel == "r") rgb.r = value;
            else if (channel == "g") rgb.g = value;
            else rgb.b = value;
        }

        private static function cloneMatrix(input:Vector.<Vector.<ComplexNumber>>):Vector.<Vector.<ComplexNumber>>
        {
            var output:Vector.<Vector.<ComplexNumber>> = new Vector.<Vector.<ComplexNumber>>(input.length, true);
            var y:uint;
            var x:uint;
            for (y = 0; y < input.length; y++)
            {
                output[y] = new Vector.<ComplexNumber>(input[y].length, true);
                for (x = 0; x < input[y].length; x++)
                    output[y][x] = input[y][x].clone();
            }
            return output;
        }
    }
}
