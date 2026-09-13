/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  DAT layout profiles. PokeMyth 3.33 is the only authoring product.
*/

package otlib.things
{
    import nail.errors.AbstractClassError;

    /**
     * Internal DAT layout profiles. Values do not change on-disk formats.
     */
    public final class DatProfile
    {
        public function DatProfile()
        {
            throw new AbstractClassError(DatProfile);
        }

        /** Native PokeMyth 3.33 — 36 sections, signature 0x504D2433 / PMSP. */
        public static const POKEMYTH_333:String = "pokemyth333";
    }
}
