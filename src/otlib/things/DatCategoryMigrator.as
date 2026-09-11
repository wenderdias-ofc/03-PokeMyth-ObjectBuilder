/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.things
{
    import flash.filesystem.File;
    import flash.filesystem.FileMode;
    import flash.filesystem.FileStream;
    import flash.utils.Dictionary;
    import flash.utils.Endian;

    import nail.errors.NullArgumentError;
    import nail.utils.FileUtil;

    import ob.settings.ObjectBuilderSettings;

    import otlib.core.ClientFeatures;
    import otlib.core.ClientVersion;
    import otlib.core.LegacyVersionMigration;
    import otlib.core.PokeMythContract;
    import otlib.core.Version;
    import otlib.sprites.SpriteStorage;
    import otlib.utils.OTFI;
    import otlib.utils.SpriteExtent;

    /**
     * Converts classic 4-section DAT/SPR/OTFI to New Version 3.33 (17 sections).
     * Compile Legacy→New uses the in-memory equivalent in ThingTypeStorage.compile.
     */
    public final class DatCategoryMigrator
    {
        public function DatCategoryMigrator()
        {
            throw new Error("DatCategoryMigrator is a static utility class.");
        }

        /** Find first file with the given extension in a directory (non-recursive). */
        public static function findFileInDirectory(directory:File, extension:String):File
        {
            if (!directory || !directory.exists || !directory.isDirectory)
                return null;

            extension = extension.toLowerCase();
            if (extension.charAt(0) == ".")
                extension = extension.substr(1);

            var entries:Array = directory.getDirectoryListing();
            for each (var entry:File in entries)
            {
                if (entry.isDirectory)
                    continue;
                if (entry.extension && entry.extension.toLowerCase() == extension)
                    return entry;
            }
            return null;
        }

        /**
         * Convert a folder containing .dat/.spr/(optional).otfi into destination folder.
         * Output files keep the same base names as the source.
         * Returns null on success, or an error message.
         */
        public static function convertFolderTo333(sourceDir:File,
                destinationDir:File,
                settings:ObjectBuilderSettings):String
        {
            if (!sourceDir || !sourceDir.exists || !sourceDir.isDirectory)
                return "Source folder is invalid.";
            if (!destinationDir)
                return "Destination folder is required.";
            if (!settings)
                throw new NullArgumentError("settings");

            if (!destinationDir.exists)
                destinationDir.createDirectory();

            var sourceDat:File = findFileInDirectory(sourceDir, "dat");
            var sourceSpr:File = findFileInDirectory(sourceDir, "spr");
            var sourceOtfi:File = findFileInDirectory(sourceDir, "otfi");

            if (!sourceDat)
                return "No .dat file found in the source folder.";
            if (!sourceSpr)
                return "No .spr file found in the source folder.";

            var destDat:File = destinationDir.resolvePath(sourceDat.name);
            var destSpr:File = destinationDir.resolvePath(sourceSpr.name);
            var destOtfi:File = destinationDir.resolvePath(FileUtil.getName(sourceDat) + ".otfi");

            return convertTo333(sourceDat, destDat, sourceSpr, destSpr, sourceOtfi, destOtfi, settings);
        }

        private static function peekSignatures(datFile:File, sprFile:File):Object
        {
            var result:Object = { dat: 0, spr: 0 };
            var stream:FileStream = new FileStream();
            stream.endian = Endian.LITTLE_ENDIAN;

            stream.open(datFile, FileMode.READ);
            result.dat = stream.readUnsignedInt();
            stream.close();

            stream.open(sprFile, FileMode.READ);
            result.spr = stream.readUnsignedInt();
            stream.close();

            return result;
        }

        /**
         * Convert DAT (+ SPR + optional OTFI) to official PokeMyth 333.
         * Always rewrites SPR signature (never raw-copies the source SPR).
         */
        public static function convertTo333(sourceDat:File,
                destinationDat:File,
                sourceSpr:File,
                destinationSpr:File,
                sourceOtfi:File,
                destinationOtfi:File,
                settings:ObjectBuilderSettings):String
        {
            if (!sourceDat || !sourceDat.exists)
                throw new NullArgumentError("sourceDat");
            if (!destinationDat)
                throw new NullArgumentError("destinationDat");
            if (!sourceSpr || !sourceSpr.exists)
                return "Source SPR is required.";
            if (!destinationSpr)
                return "Destination SPR is required.";
            if (!settings)
                throw new NullArgumentError("settings");

            var sigs:Object = peekSignatures(sourceDat, sourceSpr);
            var loadVersion:Version = LegacyVersionMigration.resolveForImport(sigs.dat, sigs.spr);
            if (!loadVersion)
                return "Unsupported source version signatures.";

            var loadFeatures:ClientFeatures;
            if (sourceOtfi && sourceOtfi.exists)
            {
                var otfiIn:OTFI = new OTFI();
                if (otfiIn.load(sourceOtfi))
                    loadFeatures = otfiIn.features.clone();
            }

            if (!loadFeatures)
            {
                if (ClientVersion.isCurrent(loadVersion.value) &&
                        ClientVersion.isPokeMythDatSignature(loadVersion.datSignature))
                    loadFeatures = LegacyVersionMigration.featuresForCurrent();
                else
                    loadFeatures = LegacyVersionMigration.featuresForLegacy(loadVersion.value);
                loadFeatures.transparency = true;
            }

            var targetVersion:Version = ClientVersion.createVersion();
            var targetFeatures:ClientFeatures = LegacyVersionMigration.featuresForCurrent();
            targetFeatures.attributeServer = PokeMythContract.normalizeAttributeServer(
                loadFeatures.attributeServer);
            if (loadFeatures.metadataController)
                targetFeatures.metadataController = loadFeatures.metadataController;

            var storage:ThingTypeStorage = new ThingTypeStorage(settings);
            storage.load(sourceDat, loadVersion, loadFeatures);
            if (!storage.loaded)
                return "Failed to read source DAT.";

            var items:Dictionary = storage.items;
            var outfits:Dictionary = storage.outfits;
            var npcs:Dictionary = storage.npcs && storage.npcsCount > 0 ? storage.npcs : null;
            var pokemons:Dictionary = storage.pokemons && storage.pokemonsCount > 0 ? storage.pokemons : null;
            var effects:Dictionary = storage.effects;
            var missiles:Dictionary = storage.missiles;

            var npcsCount:uint = storage.npcsCount;
            var pokemonsCount:uint = storage.pokemonsCount;

            if (!npcs || npcsCount == 0)
            {
                npcs = new Dictionary();
                npcsCount = ThingTypeStorage.MIN_NPC_ID;
                npcs[npcsCount] = ThingType.create(npcsCount, ThingCategory.NPC, true, settings.getDefaultDuration(ThingCategory.NPC));
            }

            if (!pokemons || pokemonsCount == 0)
            {
                pokemons = new Dictionary();
                pokemonsCount = ThingTypeStorage.MIN_POKEMON_ID;
                pokemons[pokemonsCount] = ThingType.create(pokemonsCount, ThingCategory.POKEMON, true, settings.getDefaultDuration(ThingCategory.POKEMON));
            }

            var target:ThingTypeStorage = new ThingTypeStorage(settings);
            target.importFromMigrationData(
                ClientVersion.DAT_SIGNATURE,
                items, storage.itemsCount,
                outfits, storage.outfitsCount,
                npcs, npcsCount,
                pokemons, pokemonsCount,
                effects, storage.effectsCount,
                missiles, storage.missilesCount,
                targetVersion, targetFeatures);

            if (!target.compile(destinationDat, targetVersion, targetFeatures))
                return "Failed to write converted DAT.";

            var sprites:SpriteStorage = new SpriteStorage();
            sprites.load(sourceSpr, loadVersion, loadFeatures);
            if (!sprites.loaded)
                return "Failed to read source SPR.";

            // Force full rewrite so SPR gets the new signature (avoids raw-copy shortcut).
            sprites.invalidate();
            if (!sprites.compile(destinationSpr, targetVersion, targetFeatures))
                return "Failed to write converted SPR.";

            if (!destinationOtfi)
                destinationOtfi = FileUtil.getDirectory(destinationDat).resolvePath(FileUtil.getName(destinationDat) + ".otfi");

            var otfiOut:OTFI = new OTFI(
                targetFeatures,
                destinationDat.name,
                destinationSpr.name,
                SpriteExtent.DEFAULT_SIZE,
                SpriteExtent.DEFAULT_DATA_SIZE);
            if (!otfiOut.save(destinationOtfi))
                return "Failed to write converted OTFI.";

            return null;
        }
    }
}
