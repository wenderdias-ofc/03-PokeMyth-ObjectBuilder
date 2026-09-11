/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Behavior-preserving internal labels for DAT layouts already supported.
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

        /** PokeMyth 3.33 — 17 sections, signatures 0x504D1333 / PMSP (legacy 8-section 0x504D0333 still readable). */
        public static const POKEMYTH_333:String = "pokemyth333";

        /** Classic Tibia 4 sections: item, outfit, effect, missile. */
        public static const CLASSIC_4:String = "classic4";
    }
}
