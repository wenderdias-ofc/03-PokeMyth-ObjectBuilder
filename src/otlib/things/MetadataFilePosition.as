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
        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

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
        // STATIC — PokeMyth 333 revision 2: signature + 37 category counts = 78 bytes
        // Order: Item, Outfit, NPC, Pokemon, PokemonAddon, PokemonAbility, Effect, Missile,
        // then item-family / effect / missile leaves (ids 8–36).
        // Revision 1 (17 sections) header is 38 bytes (HEADER_SIZE_V1).
        // Original 3.33 (8 sections) header is 20 bytes (HEADER_SIZE_V0).
        // --------------------------------------------------------------------------

        public static const SIGNATURE:uint = 0;
        public static const ITEMS_COUNT:uint = 4;
        public static const OUTFITS_COUNT:uint = 6;
        public static const NPCS_COUNT:uint = 8;
        public static const POKEMONS_COUNT:uint = 10;
        public static const POKEMON_ADDONS_COUNT:uint = 12;
        public static const POKEMON_ABILITIES_COUNT:uint = 14;
        public static const EFFECTS_COUNT:uint = 16;
        public static const MISSILES_COUNT:uint = 18;
        public static const HEADER_SIZE_V0:uint = 20;
        public static const HEADER_SIZE_V1:uint = 38;
        public static const HEADER_SIZE:uint = 78;
    }
}
