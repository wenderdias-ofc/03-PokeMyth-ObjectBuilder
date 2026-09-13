/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  DAT layout profiles. PokeMyth 3.33 is the native authoring product.
*  CLASSIC_4 exists only to decode imported Tibia 7.10–13.10 catalogs.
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

        /**
         * Import-only classic Tibia layout: item, outfit, effect, missile.
         * KEEP for Open / Open Dual. Used when reading a reference/source catalog. Never written.
         */
        public static const CLASSIC_4:String = "classic4";
    }
}
