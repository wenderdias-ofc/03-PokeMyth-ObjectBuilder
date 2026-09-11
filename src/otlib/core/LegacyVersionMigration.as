package otlib.core
{
    import otlib.things.MetadataReader;
    import otlib.things.MetadataReader1;
    import otlib.things.MetadataReader2;
    import otlib.things.MetadataReader3;
    import otlib.things.MetadataReader4;
    import otlib.things.MetadataReader5;
    import otlib.things.MetadataReader6;
    import otlib.things.MetadataWriter;
    import otlib.things.MetadataWriter6;

    /**
     * Import-only helpers for classic Tibia DAT property-flag bands.
     * PokeMyth 3.33 authoring always writes MetadataWriter6 + 17 sections.
     * Readers 1–5 exist so Open / Open Dual can still decode 7.10–9.86 catalogs.
     */
    public final class LegacyVersionMigration
    {
        /**
         * Resolve a Version for opening or converting assets from versions.xml.
         */
        public static function resolveForImport(datSignature:uint, sprSignature:uint):Version
        {
            return VersionStorage.getInstance().getBySignatures(datSignature, sprSignature);
        }

        /**
         * Features required to correctly READ a classic / pre-333 client version.
         */
        public static function featuresForLegacy(legacyValue:uint):ClientFeatures
        {
            var features:ClientFeatures = new ClientFeatures();
            features.applyVersionDefaults(legacyValue);
            return features;
        }

        /**
         * Features always used for PokeMyth 3.33.
         */
        public static function featuresForCurrent():ClientFeatures
        {
            return new ClientFeatures(true, true, true, true, "default", null);
        }

        /**
         * Create the MetadataReader that can decode a given version value.
         * Version 333 uses MetadataReader6. Header section count is handled by
         * ThingTypeStorage (17 native, 8-section v0 upgrade, or 4-section import).
         */
        public static function createLegacyReader(legacyValue:uint):MetadataReader
        {
            if (ClientVersion.isCurrent(legacyValue))
                return new MetadataReader6();
            if (legacyValue <= 730)
                return new MetadataReader1();
            if (legacyValue <= 750)
                return new MetadataReader2();
            if (legacyValue <= 772)
                return new MetadataReader3();
            if (legacyValue <= 854)
                return new MetadataReader4();
            if (legacyValue <= 986)
                return new MetadataReader5();
            return new MetadataReader6();
        }

        /**
         * Property-flag writer for the given version.
         * Writer6 covers 10.10+ property flags and PokeMyth 333.
         * Pre-10.10 catalogs use the same Writer6 wire helpers available in this tree
         * (Readers 1–5 still decode classic property bands on load).
         */
        public static function createLegacyWriter(legacyValue:uint):MetadataWriter
        {
            // Only MetadataWriter6 is shipped; header section count is handled by ThingTypeStorage.
            return new MetadataWriter6();
        }
    }
}
