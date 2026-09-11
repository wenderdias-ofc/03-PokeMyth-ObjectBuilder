package otlib.core
{
    /**
     * Official client version constants (Version 333 / 3.33).
     * Unique PokeMyth format: 17 DAT sections, exclusive signatures.
     * Legacy catalog is classic Tibia 7.10–13.10 (4 DAT sections).
     */
    public final class ClientVersion
    {
        public static const CURRENT:uint = 333;
        public static const CURRENT_STR:String = "3.33";

        public static const CATEGORY_NEW:String = "new";
        public static const CATEGORY_LEGACY:String = "legacy";

        public static const LEGACY_MIN:uint = 710;
        public static const LEGACY_MAX:uint = 1310;

        /** DAT signature — PokeMyth 333 revision 1, 17 sections ("PM" + 0x1333). */
        public static const DAT_SIGNATURE:uint = 0x504D1333;

        /** DAT signature — original PokeMyth 333, 8 sections ("PM" + 0x0333). Readable, not written. */
        public static const DAT_SIGNATURE_V0:uint = 0x504D0333;

        /** SPR signature — exclusive PokeMyth 333 ("PMSP"). */
        public static const SPR_SIGNATURE:uint = 0x504D5350;

        /** OTB catalog minor written on save. */
        public static const OTB_VERSION:uint = 59;

        public static function createVersion():Version
        {
            var version:Version = new Version();
            version.value = CURRENT;
            version.valueStr = CURRENT_STR;
            version.datSignature = DAT_SIGNATURE;
            version.sprSignature = SPR_SIGNATURE;
            version.otbVersion = OTB_VERSION;
            version.category = CATEGORY_NEW;
            return version;
        }

        public static function isCurrent(value:uint):Boolean
        {
            return value == CURRENT;
        }

        public static function isLegacy(value:uint):Boolean
        {
            return value >= LEGACY_MIN && value <= LEGACY_MAX;
        }

        public static function isPokeMythDatSignature(signature:uint):Boolean
        {
            return signature == DAT_SIGNATURE || signature == DAT_SIGNATURE_V0;
        }

        public static function isLegacy333DatSignature(signature:uint):Boolean
        {
            return signature == DAT_SIGNATURE_V0;
        }

        public static function categoryFor(value:uint):String
        {
            if (isCurrent(value))
                return CATEGORY_NEW;
            if (isLegacy(value))
                return CATEGORY_LEGACY;
            return CATEGORY_LEGACY;
        }
    }
}
