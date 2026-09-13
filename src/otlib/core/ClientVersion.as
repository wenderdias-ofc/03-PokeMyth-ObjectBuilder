package otlib.core
{
    /**
     * Official client version constants (Version 333 / 3.33).
     * Native write: 36 DAT sections, signature 0x504D2433 / PMSP.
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
         * DAT signature — native PokeMyth 333, 36 sections.
         * "PM" (0x504D) + 0x24 (36 sections) + 0x33 (3.33).
         */
        public static const DAT_SIGNATURE:uint = 0x504D2433;

        /**
         * DAT signature — previous 37-section catalog ("PM" + 0x25 + 0x33).
         * Migrate-read only: drop empty corpseRegional, remap ids 11–36 → 10–35.
         */
        public static const DAT_SIGNATURE_PREV:uint = 0x504D2533;

        /** Rejected former 17-section 3.33 signature. Not migrated. */
        public static const DAT_SIGNATURE_REJECTED_17:uint = 0x504D1333;

        /** Rejected former 8-section 3.33 signature. Not migrated. */
        public static const DAT_SIGNATURE_REJECTED_8:uint = 0x504D0333;

        /** SPR signature — exclusive PokeMyth 333 ("PMSP"). */
        public static const SPR_SIGNATURE:uint = 0x504D5350;

        /** OTB catalog minor written on save. */
        public static const OTB_VERSION:uint = 59;

        public static const DAT_SECTION_COUNT:uint = 36;
        public static const DAT_SECTION_COUNT_PREV:uint = 37;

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
            return signature == DAT_SIGNATURE || signature == DAT_SIGNATURE_PREV;
        }

        public static function isRejectedPokeMythDatSignature(signature:uint):Boolean
        {
            return signature == DAT_SIGNATURE_REJECTED_17 || signature == DAT_SIGNATURE_REJECTED_8;
        }

        /** Section count implied by a PokeMyth DAT signature. 0 if unknown. */
        public static function expectedDatSectionCount(signature:uint):uint
        {
            if (signature == DAT_SIGNATURE)
                return DAT_SECTION_COUNT;
            if (signature == DAT_SIGNATURE_PREV)
                return DAT_SECTION_COUNT_PREV;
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
