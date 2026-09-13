package otlib.core
{
    /**
     * Official client version constants (Version 333 / 3.33).
     * Unique PokeMyth format: 37 DAT sections, exclusive signatures.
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

        /**
         * DAT signature — PokeMyth 333 revision 2, 37 sections.
         * "PM" (0x504D) + 0x25 (37 sections) + 0x33 (3.33).
         */
        public static const DAT_SIGNATURE:uint = 0x504D2533;

        /** DAT signature — PokeMyth 333 revision 1, 17 sections ("PM" + 0x1333). Migrate-read only. */
        public static const DAT_SIGNATURE_V1:uint = 0x504D1333;

        /** DAT signature — original PokeMyth 333, 8 sections ("PM" + 0x0333). Migrate-read only. */
        public static const DAT_SIGNATURE_V0:uint = 0x504D0333;

        /** SPR signature — exclusive PokeMyth 333 ("PMSP"). */
        public static const SPR_SIGNATURE:uint = 0x504D5350;

        /** OTB catalog minor written on save. */
        public static const OTB_VERSION:uint = 59;

        public static const DAT_SECTION_COUNT:uint = 37;
        public static const DAT_SECTION_COUNT_V1:uint = 17;
        public static const DAT_SECTION_COUNT_V0:uint = 8;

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
            return signature == DAT_SIGNATURE
                || signature == DAT_SIGNATURE_V1
                || signature == DAT_SIGNATURE_V0;
        }

        /** Section count implied by a PokeMyth DAT signature. 0 if unknown. */
        public static function expectedDatSectionCount(signature:uint):uint
        {
            if (signature == DAT_SIGNATURE)
                return DAT_SECTION_COUNT;
            if (signature == DAT_SIGNATURE_V1)
                return DAT_SECTION_COUNT_V1;
            if (signature == DAT_SIGNATURE_V0)
                return DAT_SECTION_COUNT_V0;
            return 0;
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
