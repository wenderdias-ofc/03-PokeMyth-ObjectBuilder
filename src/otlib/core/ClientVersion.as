package otlib.core
{
    /**
     * Official client version constants (Version 333 / 3.33).
     * Native write and open: 36 DAT sections, signature 0x504D2433 / PMSP.
     */
    public final class ClientVersion
    {
        public static const CURRENT:uint = 333;
        public static const CURRENT_STR:String = "3.33";

        public static const CATEGORY_NEW:String = "new";
        public static const CATEGORY_LEGACY:String = "legacy";

        /**
         * DAT signature — native PokeMyth 333, 36 sections.
         * "PM" (0x504D) + 0x24 (36 sections) + 0x33 (3.33).
         */
        public static const DAT_SIGNATURE:uint = 0x504D2433;

        /** SPR signature — exclusive PokeMyth 333 ("PMSP"). */
        public static const SPR_SIGNATURE:uint = 0x504D5350;

        /** OTB catalog minor written on save. */
        public static const OTB_VERSION:uint = 59;

        public static const DAT_SECTION_COUNT:uint = 36;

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

        public static function isPokeMythDatSignature(signature:uint):Boolean
        {
            return signature == DAT_SIGNATURE;
        }

        public static function categoryFor(value:uint):String
        {
            if (isCurrent(value))
                return CATEGORY_NEW;
            return CATEGORY_LEGACY;
        }
    }
}
