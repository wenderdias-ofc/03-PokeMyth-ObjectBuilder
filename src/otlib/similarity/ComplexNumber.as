/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.similarity
{
    public class ComplexNumber
    {
        public var re:Number;
        public var im:Number;

        public function ComplexNumber(re:Number = 0, im:Number = 0)
        {
            this.re = re;
            this.im = im;
        }

        public function get modulus():Number
        {
            return Math.sqrt(re * re + im * im);
        }

        public function add(other:ComplexNumber):ComplexNumber
        {
            return new ComplexNumber(re + other.re, im + other.im);
        }

        public function subtract(other:ComplexNumber):ComplexNumber
        {
            return new ComplexNumber(re - other.re, im - other.im);
        }

        public function multiply(other:ComplexNumber):ComplexNumber
        {
            return new ComplexNumber(
                    re * other.re - im * other.im,
                    re * other.im + im * other.re);
        }

        public function divide(scalar:Number):ComplexNumber
        {
            return new ComplexNumber(re / scalar, im / scalar);
        }

        public function clone():ComplexNumber
        {
            return new ComplexNumber(re, im);
        }
    }
}
