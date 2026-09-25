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

package otlib.things
{
    import com.mignari.errors.AbstractClassError;

    public final class MetadataFilePosition
    {
        public function MetadataFilePosition()
        {
            throw new AbstractClassError(MetadataFilePosition);
        }

        // --------------------------------------------------------------------------
        // STATIC — Classic Tibia: signature + 4 category counts = 12 bytes
        // Order: Item, Outfit, Effect, Missile
        // --------------------------------------------------------------------------

        public static const CLASSIC_HEADER_SIZE:uint = 12;
        public static const CLASSIC_ITEMS_COUNT:uint = 4;
        public static const CLASSIC_OUTFITS_COUNT:uint = 6;
        public static const CLASSIC_EFFECTS_COUNT:uint = 8;
        public static const CLASSIC_MISSILES_COUNT:uint = 10;

        // --------------------------------------------------------------------------
        // STATIC — Native PokeMyth 333: signature + 74 category counts = 152 bytes
        // Wire order 0–73 is CategoryRegistry.pokemyth333() (UI tree leaf order).
        // Previous 68-section catalogs: signature + 68 counts = 140 bytes (one-shot migrate).
        // --------------------------------------------------------------------------

        public static const SIGNATURE:uint = 0;
        public static const HEADER_SIZE:uint = 152;
        public static const PREVIOUS68_HEADER_SIZE:uint = 140;
        public static const LEGACY65_HEADER_SIZE:uint = PREVIOUS68_HEADER_SIZE;
    }
}
