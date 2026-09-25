package otlib.core
{
    /**
     * Official client version constants (Version 333 / 3.33).
     * Native write/open: 74 DAT sections, signature 0x504D4A33 / PMSP.
     * One-shot migrate-read: previous native 68-section catalogs (0x504D4A33).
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
         * DAT signature — native PokeMyth 333, 74 sections.
         * "PM" (0x504D) + 0x4A (74 sections) + 0x33 (3.33).
         */
        public static const DAT_SIGNATURE:uint = 0x504D4A33;

        /**
         * Previous native PokeMyth 333 DAT (68 sections). Converted once on open/save;
         * not a long-term reader. "PM" + 0x44 (68) + 0x33.
         */
        public static const PREVIOUS68_DAT_SIGNATURE:uint = 0x504D4433;
        /** @deprecated alias during rename; use PREVIOUS68_DAT_SIGNATURE */
        public static const LEGACY65_DAT_SIGNATURE:uint = PREVIOUS68_DAT_SIGNATURE;

        /** SPR signature — exclusive PokeMyth 333 ("PMSP"). */
        public static const SPR_SIGNATURE:uint = 0x504D5350;

        /** OTB catalog minor written on save. */
        public static const OTB_VERSION:uint = 59;

        public static const DAT_SECTION_COUNT:uint = 74;
        public static const PREVIOUS68_DAT_SECTION_COUNT:uint = 68;
        public static const LEGACY65_DAT_SECTION_COUNT:uint = PREVIOUS68_DAT_SECTION_COUNT;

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
            return signature == DAT_SIGNATURE;
        }

        public static function isLegacy65DatSignature(signature:uint):Boolean
        {
            return signature == PREVIOUS68_DAT_SIGNATURE;
        }

        /** Native 74-section or one-shot 68-section convert-on-open. */
        public static function isReadablePokeMythDatSignature(signature:uint):Boolean
        {
            return signature == DAT_SIGNATURE || signature == PREVIOUS68_DAT_SIGNATURE;
        }

        /**
         * Previous PokeMyth catalogs: "PM" (0x504D) prefix that is not native 0x504D4A33
         * and not the one-shot 65-section 0x504D4133 source.
         * Classic Tibia signatures are not PM-prefixed and stay import-only.
         */
        public static function isRejectedPokeMythDatSignature(signature:uint):Boolean
        {
            return (signature >>> 16) == 0x504D && !isReadablePokeMythDatSignature(signature);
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
