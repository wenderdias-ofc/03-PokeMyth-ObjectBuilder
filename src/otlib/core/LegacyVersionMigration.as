package otlib.core
{
    import otlib.things.MetadataReader;
    import otlib.things.MetadataReader1;
    import otlib.things.MetadataReader2;
    import otlib.things.MetadataReader3;
    import otlib.things.MetadataReader4;
    import otlib.things.MetadataReader5;
    import otlib.things.MetadataReader6;

    /**
     * Classic Tibia 7.10–13.10 is IMPORT-ONLY (Open / Open Dual).
     * KEEP this class. Native authoring always writes MetadataWriter6 + 68 DAT sections.
     *
     * Quarantined read stack (do not add compile/write APIs here; do not delete):
     *   MetadataReader1–5 + MetadataFlags1–5
     *   ThingSerializer.readProperties1–5 (OBD import)
     *   DatProfile.CLASSIC_4 + CategoryRegistry.classic4()
     *   ThingTypeStorage.tryLoadClassicFormat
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
         * MetadataReader for a client version value.
         * 333 and 10.10+ use MetadataReader6. Readers 1–5 decode 7.10–9.86 catalogs.
         * Header section count is handled by ThingTypeStorage
         * (68 native 0x504D4433, one-shot 65-section 0x504D4133 convert, or 4-section classic import).
         */
        public static function createReader(versionValue:uint):MetadataReader
        {
            if (ClientVersion.isCurrent(versionValue))
                return new MetadataReader6();
            if (versionValue <= 730)
                return new MetadataReader1();
            if (versionValue <= 750)
                return new MetadataReader2();
            if (versionValue <= 772)
                return new MetadataReader3();
            if (versionValue <= 854)
                return new MetadataReader4();
            if (versionValue <= 986)
                return new MetadataReader5();
            return new MetadataReader6();
        }
    }
}
