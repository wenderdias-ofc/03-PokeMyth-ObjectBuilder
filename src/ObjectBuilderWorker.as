/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Permission is hereby granted, free of charge, to any person obtaining a copy
*  of this software and associated documentation files (the "Software"), to deal
*  in the Software without restriction, including without limitation the rights
*  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
*  copies of the Software, and to permit persons to whom the Software is
*  furnished to do so, subject to the following conditions:
*
*  The above copyright notice and this permission notice shall be included in
*  all copies or substantial portions of the Software.
*
*  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
*  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
*  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
*  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
*  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
*  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
*  THE SOFTWARE.
*/

package
{
    import com.mignari.workers.IWorkerCommunicator;
    import com.mignari.workers.WorkerCommand;
    import com.mignari.workers.WorkerCommunicator;

    import flash.display.BitmapData;
    import flash.display.Sprite;
    import flash.events.ErrorEvent;
    import flash.events.Event;
    import flash.filesystem.File;
    import flash.filesystem.FileMode;
    import flash.filesystem.FileStream;
    import flash.system.System;
    import flash.geom.Rectangle;
    import flash.utils.ByteArray;
    import flash.utils.Dictionary;
    import flash.utils.Endian;

    import mx.resources.ResourceManager;

    import nail.errors.NullArgumentError;
    import nail.errors.NullOrEmptyArgumentError;
    import nail.image.ImageCodec;
    import nail.image.ImageFormat;
    import nail.logging.Log;
    import nail.utils.FileUtil;
    import nail.utils.SaveHelper;
    import nail.utils.StringUtil;
    import nail.utils.VectorUtils;
    import nail.utils.isNullOrEmpty;

    import flash.utils.getTimer;
    import flash.utils.setTimeout;

    import nail.utils.FileQueueHelper;

    import ob.commands.FindResultCommand;
    import ob.commands.HideProgressBarCommand;
    import ob.commands.LoadVersionsCommand;
    import ob.commands.LoadSpriteDimensionsCommand;
    import ob.commands.NeedToReloadCommand;
    import ob.commands.ProgressBarID;
    import ob.commands.ProgressCommand;
    import ob.commands.SetClientInfoCommand;
    import ob.commands.SetRefClientInfoCommand;
    import ob.commands.SettingsCommand;
    import ob.commands.files.CompileAsCommand;
    import ob.commands.files.CreateNewFilesCommand;
    import ob.commands.files.DualLoadStatusCommand;
    import ob.commands.files.LoadDualFilesCommand;
    import ob.commands.files.LoadFilesCommand;
    import ob.commands.files.UnloadFilesCommand;
    import ob.commands.files.UnloadReferenceCommand;
    import ob.commands.sprites.ExportSpritesCommand;
    import ob.commands.sprites.FindSpritesCommand;
    import ob.commands.sprites.GetSpriteListCommand;
    import ob.commands.sprites.ImportSpritesCommand;
    import ob.commands.sprites.ImportSpritesFromFileCommand;
    import ob.commands.sprites.NewSpriteCommand;
    import ob.commands.sprites.OptimizeSpritesCommand;
    import ob.commands.sprites.OptimizeSpritesResultCommand;
    import ob.commands.sprites.RemoveSpritesCommand;
    import ob.commands.sprites.ReplaceSpritesCommand;
    import ob.commands.sprites.ReplaceSpritesFromFilesCommand;
    import ob.commands.sprites.SetSpriteListCommand;
    import ob.commands.SetStatusTextCommand;
    import ob.commands.things.ChangeThingCategoryCommand;
    import ob.commands.things.SwapOrMoveThingCommand;
    import ob.commands.things.SwapOrMoveThingsBatchCommand;
    import ob.commands.things.UndoSwapOrMoveThingCommand;
    import ob.commands.things.DuplicateThingCommand;
    import ob.commands.things.ExportThingCommand;
    import ob.commands.things.FindThingCommand;
    import ob.commands.things.GetThingCommand;
    import ob.commands.things.GetThingListCommand;
    import ob.commands.things.GetServerItemListCommand;
    import ob.commands.things.SetCreatedThingIdsCommand;
    import ob.commands.things.SetServerItemListCommand;
    import ob.commands.things.SetServerItemRowCommand;
    import ob.commands.things.ImportThingsFromFilesCommand;
    import ob.commands.things.NewThingCommand;
    import ob.commands.things.RemoveThingCommand;
    import ob.commands.things.ReplaceThingsCommand;
    import ob.commands.things.ReplaceThingsFromFilesCommand;
    import ob.commands.things.SetThingDataCommand;
    import ob.commands.things.SetThingListCommand;
    import ob.commands.things.UpdateThingCommand;
    import ob.commands.things.BatchPixelAlignCommand;
    import ob.commands.things.BatchPixelAlignResultCommand;
    import ob.commands.things.CancelBatchPixelAlignCommand;
    import ob.commands.things.BulkUpdateThingsCommand;
    import ob.commands.things.GetRefThingCommand;
    import ob.commands.things.GetRefThingListCommand;
    import ob.commands.things.MigrateNewCommand;
    import ob.commands.things.MigrateReplaceCommand;
    import ob.commands.things.UnmarkMigratedCommand;
    import ob.commands.things.ClearMigratedCommand;
    import ob.commands.things.DetectMigratedCommand;
    import ob.commands.things.CancelDetectMigratedCommand;
    import ob.commands.things.DetectMigratedResultCommand;
    import ob.commands.things.FindDuplicatesCommand;
    import ob.commands.things.CancelFindDuplicatesCommand;
    import ob.commands.things.FindDuplicatesResultCommand;
    import ob.commands.things.ApplyDuplicatesCommand;
    import ob.commands.things.UndoDuplicatesCommand;
    import ob.commands.things.DuplicatesAppliedCommand;
    import ob.commands.things.SaveReferenceCommand;
    import ob.commands.things.SaveReferenceResultCommand;
    import ob.commands.things.SetRefShowMigratedCommand;
    import ob.utils.ClientSideFingerprint;
    import ob.utils.MigratedDetector;
    import ob.utils.DuplicateFinder;
    import ob.utils.SpriteHashCache;
    import ob.utils.MigratedHideStore;
    import ob.commands.things.SetRefThingDataCommand;
    import ob.commands.things.SetRefThingListCommand;
    import ob.commands.things.PasteThingDataCommand;
    import ob.commands.things.UpdateThingPropertiesCommand;
    import ob.commands.things.GetServerItemCommand;
    import ob.commands.things.SetServerItemDataCommand;
    import ob.commands.things.CreateServerItemCommand;
    import ob.commands.things.ReloadServerItemCommand;
    import ob.commands.things.DuplicateServerItemCommand;
    import ob.commands.things.DuplicateServerItemByIdCommand;
    import ob.commands.things.FindNextOutOfSyncCommand;
    import ob.commands.things.SetNextOutOfSyncCommand;
    import ob.commands.things.AppendServerItemsCommand;
    import ob.commands.things.FillServerIdGapsCommand;
    import ob.commands.things.UpdateServerItemCommand;
    import ob.commands.things.ApplyPendingServerItemsCommand;
    import ob.commands.things.SetPendingApplyResultCommand;
    import ob.commands.things.PreviewDatServerItemCommand;
    import ob.commands.things.GetServerItemSnapshotsCommand;
    import ob.commands.things.SetServerItemSnapshotsCommand;
    import ob.commands.things.ValidateClientIdRangeCommand;
    import ob.commands.things.SetClientIdRangeResultCommand;
    import ob.commands.things.SetDatPreviewCommand;
    import ob.commands.things.RemoveServerItemCommand;
    import ob.commands.things.FindSpriteCandidatesCommand;
    import ob.commands.things.SetSpriteCandidatesCommand;
    import ob.settings.ObjectBuilderSettings;
    import ob.utils.SpritesFinder;

    import otlib.items.ServerItemStorage;
    import otlib.items.ServerItem;
    import otlib.items.ServerItemData;
    import otlib.items.ServerItemList;
    import otlib.similarity.SpriteSimilarity;
    import otlib.items.ServerItemType;
    import otlib.items.TileStackOrder;
    import otlib.items.OtbSync;
    import otlib.events.ThingListEvent;
    import otlib.things.PixelAlignReport;
    import otlib.things.PixelAligner;
    import otlib.things.PixelAlignResult;
    import otlib.things.StoragePixelTiles;
    import otlib.utils.OtlibUtils;

    import otlib.animation.FrameDuration;
    import otlib.animation.FrameGroup;
    import otlib.core.Version;
    import otlib.core.VersionStorage;
    import otlib.core.ClientFeatures;
    import otlib.core.ClientVersion;
    import otlib.core.PokeMythContract;
    import otlib.core.LegacyVersionMigration;
    import otlib.events.ProgressEvent;
    import otlib.loaders.PathHelper;
    import otlib.loaders.SpriteDataLoader;
    import otlib.loaders.ThingDataLoader;
    import otlib.obd.OBDEncoder;
    import otlib.obd.OBDVersions;
    import otlib.resources.Resources;
    import otlib.sprites.SpriteData;
    import otlib.sprites.SpriteStorage;
    import otlib.storages.events.StorageEvent;
    import otlib.things.CategoryRegistry;
    import otlib.things.DatProfile;
    import otlib.things.FrameGroupType;
    import otlib.things.ThingCategory;
    import otlib.things.ThingData;
    import otlib.things.ThingProperty;
    import otlib.things.ThingType;
    import otlib.things.ThingTypeStorage;
    import otlib.utils.ChangeResult;
    import otlib.utils.ClientInfo;
    import otlib.utils.ThingMigrator;
    import otlib.utils.OTFI;
    import otlib.utils.OTFormat;
    import otlib.utils.SpritesOptimizer;
    import otlib.utils.ThingListItem;
    import otlib.utils.ServerItemListItem;
    import otlib.core.SpriteDimensionStorage;
    import otlib.utils.SpriteExtent;
    import ob.commands.SetSpriteDimensionCommand;
    import otlib.utils.ThingUtils;
    import otlib.items.ItemAttributeStorage;

    [ResourceBundle("strings")]

    public class ObjectBuilderWorker extends flash.display.Sprite
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        private var _communicator:IWorkerCommunicator;
        private var _things:ThingTypeStorage;
        private var _thingListLogAt:int = -1000;
        private var _sprites:SpriteStorage;
        private var _datFile:File;
        private var _sprFile:File;
        private var _version:Version;
        private var _features:ClientFeatures;
        private var _refThings:ThingTypeStorage;
        private var _refSprites:SpriteStorage;
        private var _refDatFile:File;
        private var _refSprFile:File;
        private var _refVersion:Version;
        private var _refFeatures:ClientFeatures;
        private var _pendingRefLoad:Boolean;
        private var _pendingRefDatPath:String;
        private var _pendingRefSprPath:String;
        private var _pendingRefVersion:Version;
        private var _pendingRefFeatures:ClientFeatures;
        private var _dualLoadInProgress:Boolean;
        private var _refExtendedRetried:Boolean;
        private var _refImprovedAnimRetried:Boolean;
        private var _refFeaturesLegacyRetried:Boolean;
        private var _errorMessage:String;
        private var _compiled:Boolean;
        private var _isTemporary:Boolean;
        private var _thingListAmount:uint;
        private var _spriteListAmount:uint;
        private var _thingListPageSize:uint = 0;
        private var _refThingListPageSize:uint = 0;
        private var _spriteListPageSize:uint = 0;
        private var _thingListFilterMode:uint = 0;
        private var _listedCategory:String = "";
        private var _listedAnchorId:uint = 0;
        private var _thingListFilterIds:Vector.<uint> = null;
        private var _refThingListFilterMode:uint = 0;
        private var _refThingListFilterIds:Vector.<uint> = null;
        private var _refThingListCategory:String = null;
        private var _refShowMigrated:Boolean = false;
        private var _settings:ObjectBuilderSettings;

        public function get referenceLoaded():Boolean
        {
            return (_refThings && _refThings.loaded && _refSprites && _refSprites.loaded);
        }

        // OTB support
        private var _items:ServerItemStorage;
        private var _attributeRegistry:ItemAttributeStorage;
        private var _knownAttributeKeys:Array;

        private var _batchSize:uint = 50;
        private var _pixelAlignCancel:Boolean;
        private var _pixelAlignRunning:Boolean;
        private var _pixelAlignIds:Vector.<uint>;
        private var _pixelAlignCategory:String;
        private var _pixelAlignMode:uint;
        private var _pixelAlignFocusId:uint;
        private var _pixelAlignIndex:uint;
        private var _pixelAlignCounts:Dictionary;
        private var _pixelAlignReport:PixelAlignReport;
        private var _pixelAlignDicts:Array;
        private var _pixelAlignDictPos:int;
        private var _pixelAlignKeys:Array;
        private var _pixelAlignKeyPos:int;
        private var _otbSwapUndo:Array;
        private var _detector:MigratedDetector;
        private var _dupFinder:DuplicateFinder;
        private var _dupTarget:String;
        private var _dupUndo:Object;

        /** Safe page size for sprite list payloads (full pixels per ID over MessageChannel). */
        private static const MAX_SPRITE_LIST_AMOUNT:uint = 500;
        private static const DEFAULT_SPRITE_LIST_AMOUNT:uint = 100;
        private static const DETECT_MIGRATED_STEP_MS:int = 100;

        // Reusable render buffer to avoid BitmapData allocation churn
        private static var _renderBuffer:BitmapData;
        private static var _renderBufferSize:uint = 0;

        // --------------------------------------
        // Getters / Setters
        // --------------------------------------

        public function get clientChanged():Boolean
        {
            return ((_things && _things.changed) || (_sprites && _sprites.changed) || (_items && _items.changed));
        }

        public function get clientIsTemporary():Boolean
        {
            return (_things && _things.isTemporary && _sprites && _sprites.isTemporary);
        }

        public function get clientLoaded():Boolean
        {
            return (_things && _things.loaded && _sprites && _sprites.loaded);
        }

        public function get otbLoaded():Boolean
        {
            return (_items && _items.loaded);
        }

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ObjectBuilderWorker()
        {
            super();

            Resources.manager = ResourceManager.getInstance();

            _communicator = new WorkerCommunicator();

            Log.commnunicator = _communicator;

            _thingListAmount = 100;
            _spriteListAmount = 100;

            // Initialize ItemAttributeStorage in the worker thread
            try
            {
                var attrPath:String = File.applicationDirectory.resolvePath("config/attributes").nativePath;
                _attributeRegistry = ItemAttributeStorage.getInstance();
                _attributeRegistry.initialize(attrPath);
            }
            catch (e:Error)
            {
                Log.error("Failed to initialize ItemAttributeStorage in worker: " + e.message);
            }

            register();
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        // --------------------------------------
        // Public
        // --------------------------------------

        public function getThingCallback(id:uint, category:String, serverId:uint = 0):void
        {
            sendThingData(id, category, serverId);
        }

        public function setSelectedThingIds(value:Vector.<uint>, category:String, forceUpdate:Boolean = false):void
        {
            if (value && value.length > 0)
            {
                if (value.length > 1)
                {
                    value.sort(Array.NUMERIC | Array.DESCENDING);
                }

                var max:uint = _things.getMaxId(category);
                if (value[0] > max)
                {
                    value = Vector.<uint>([max]);
                }

                sendThingList(value, category, forceUpdate);
            }
        }

        public function setSelectedSpriteIds(value:Vector.<uint>, forceUpdate:Boolean = false):void
        {
            if (value && value.length > 0)
            {
                if (value.length > 1)
                {
                    value.sort(Array.NUMERIC | Array.DESCENDING);
                }

                if (value[0] > _sprites.spritesCount)
                {
                    value = Vector.<uint>([_sprites.spritesCount]);
                }
                sendSpriteList(value, forceUpdate);
            }
        }

        public function sendCommand(command:WorkerCommand):void
        {
            _communicator.sendCommand(command);
        }

        // --------------------------------------
        // Override Protected
        // --------------------------------------

        public function register():void
        {
            // Register classes.
            _communicator.registerClass(ByteArray);
            _communicator.registerClass(ClientInfo);
            _communicator.registerClass(FrameDuration);
            _communicator.registerClass(FrameGroup);
            _communicator.registerClass(ObjectBuilderSettings);
            _communicator.registerClass(PathHelper);
            _communicator.registerClass(SpriteData);
            _communicator.registerClass(ThingData);
            _communicator.registerClass(ServerItemData);
            _communicator.registerClass(ThingListItem);
            _communicator.registerClass(ServerItemListItem);
            _communicator.registerClass(ThingProperty);
            _communicator.registerClass(ThingType);
            _communicator.registerClass(PixelAlignReport);
            _communicator.registerClass(Version);
            _communicator.registerClass(ClientFeatures);

            _communicator.registerCallback(SettingsCommand, settingsCallback);

            _communicator.registerCallback(LoadVersionsCommand, loadClientVersionsCallback);
            _communicator.registerCallback(LoadSpriteDimensionsCommand, loadSpriteDimensionsCallback);
            _communicator.registerCallback(SetSpriteDimensionCommand, setSpriteDimensionCallback);

            // File commands
            _communicator.registerCallback(CreateNewFilesCommand, createNewFilesCallback);
            _communicator.registerCallback(LoadFilesCommand, loadFilesCallback);
            _communicator.registerCallback(LoadDualFilesCommand, loadDualFilesCallback);
            _communicator.registerCallback(CompileAsCommand, compileAsCallback);
            _communicator.registerCallback(UnloadFilesCommand, unloadFilesCallback);
            _communicator.registerCallback(UnloadReferenceCommand, unloadReferenceCallback);

            // Thing commands
            _communicator.registerCallback(NewThingCommand, newThingCallback);
            _communicator.registerCallback(UpdateThingCommand, updateThingCallback);
            _communicator.registerCallback(BatchPixelAlignCommand, batchPixelAlignCallback);
            _communicator.registerCallback(CancelBatchPixelAlignCommand, cancelBatchPixelAlignCallback);
            _communicator.registerCallback(ImportThingsFromFilesCommand, importThingsFromFilesCallback);
            _communicator.registerCallback(ExportThingCommand, exportThingCallback);
            _communicator.registerCallback(ReplaceThingsCommand, replaceThingsCallback);
            _communicator.registerCallback(ReplaceThingsFromFilesCommand, replaceThingsFromFilesCallback);
            _communicator.registerCallback(DuplicateThingCommand, duplicateThingCallback);
            _communicator.registerCallback(ChangeThingCategoryCommand, changeThingCategoryCallback);
            _communicator.registerCallback(SwapOrMoveThingCommand, swapOrMoveThingCallback);
            _communicator.registerCallback(SwapOrMoveThingsBatchCommand, swapOrMoveThingsBatchCallback);
            _communicator.registerCallback(UndoSwapOrMoveThingCommand, undoSwapOrMoveThingCallback);
            _communicator.registerCallback(BulkUpdateThingsCommand, bulkUpdateThingsCallback);
            _communicator.registerCallback(MigrateReplaceCommand, migrateReplaceCallback);
            _communicator.registerCallback(UnmarkMigratedCommand, unmarkMigratedCallback);
            _communicator.registerCallback(ClearMigratedCommand, clearMigratedCallback);
            _communicator.registerCallback(DetectMigratedCommand, detectMigratedCallback);
            _communicator.registerCallback(CancelDetectMigratedCommand, cancelDetectMigratedCallback);
            _communicator.registerCallback(FindDuplicatesCommand, findDuplicatesCallback);
            _communicator.registerCallback(CancelFindDuplicatesCommand, cancelFindDuplicatesCallback);
            _communicator.registerCallback(ApplyDuplicatesCommand, applyDuplicatesCallback);
            _communicator.registerCallback(UndoDuplicatesCommand, undoDuplicatesCallback);
            _communicator.registerCallback(SaveReferenceCommand, saveReferenceCallback);
            _communicator.registerCallback(SetRefShowMigratedCommand, setRefShowMigratedCallback);
            _communicator.registerCallback(MigrateNewCommand, migrateNewCallback);
            _communicator.registerCallback(RemoveThingCommand, removeThingsCallback);
            _communicator.registerCallback(GetThingCommand, getThingCallback);
            _communicator.registerCallback(GetThingListCommand, getThingListCallback);
            _communicator.registerCallback(GetRefThingCommand, getRefThingCallback);
            _communicator.registerCallback(GetRefThingListCommand, getRefThingListCallback);
            _communicator.registerCallback(GetServerItemListCommand, getServerItemListCallback);
            _communicator.registerCallback(FindThingCommand, findThingCallback);
            _communicator.registerCallback(PasteThingDataCommand, pasteThingDataCallback);
            _communicator.registerCallback(CreateServerItemCommand, createServerItemCallback);
            _communicator.registerCallback(ReloadServerItemCommand, reloadServerItemCallback);
            _communicator.registerCallback(DuplicateServerItemCommand, duplicateServerItemCallback);
            _communicator.registerCallback(DuplicateServerItemByIdCommand, duplicateServerItemByIdCallback);
            _communicator.registerCallback(AppendServerItemsCommand, appendServerItemsCallback);
            _communicator.registerCallback(FillServerIdGapsCommand, fillServerIdGapsCallback);
            _communicator.registerCallback(FindNextOutOfSyncCommand, findNextOutOfSyncCallback);
            _communicator.registerCallback(UpdateServerItemCommand, updateServerItemCallback);
            _communicator.registerCallback(ApplyPendingServerItemsCommand, applyPendingServerItemsCallback);
            _communicator.registerCallback(PreviewDatServerItemCommand, previewDatServerItemCallback);
            _communicator.registerCallback(GetServerItemSnapshotsCommand, getServerItemSnapshotsCallback);
            _communicator.registerCallback(ValidateClientIdRangeCommand, validateClientIdRangeCallback);
            _communicator.registerCallback(RemoveServerItemCommand, removeServerItemCallback);
            _communicator.registerCallback(GetServerItemCommand, getServerItemCallback);
            _communicator.registerCallback(FindSpriteCandidatesCommand, findSpriteCandidatesCallback);

            // Sprite commands
            _communicator.registerCallback(NewSpriteCommand, newSpriteCallback);
            _communicator.registerCallback(ImportSpritesCommand, addSpritesCallback);
            _communicator.registerCallback(ImportSpritesFromFileCommand, importSpritesFromFilesCallback);
            _communicator.registerCallback(ExportSpritesCommand, exportSpritesCallback);
            _communicator.registerCallback(ReplaceSpritesCommand, replaceSpritesCallback);
            _communicator.registerCallback(ReplaceSpritesFromFilesCommand, replaceSpritesFromFilesCallback);
            _communicator.registerCallback(RemoveSpritesCommand, removeSpritesCallback);
            _communicator.registerCallback(GetSpriteListCommand, getSpriteListCallback);
            _communicator.registerCallback(FindSpritesCommand, findSpritesCallback);
            _communicator.registerCallback(OptimizeSpritesCommand, optimizeSpritesCallback);

            // General commands
            _communicator.registerCallback(NeedToReloadCommand, needToReloadCallback);

            _communicator.start();
        }

        // --------------------------------------
        // Private
        // --------------------------------------

        private function loadClientVersionsCallback(path:String):void
        {
            if (isNullOrEmpty(path))
                throw new NullOrEmptyArgumentError("path");

            VersionStorage.getInstance().load(new File(path));
        }

        private function loadSpriteDimensionsCallback(path:String):void
        {
            if (isNullOrEmpty(path))
                throw new NullOrEmptyArgumentError("path");

            SpriteDimensionStorage.getInstance().load(new File(path));
        }

        private function setSpriteDimensionCallback(value:String, size:uint, dataSize:uint):void
        {
            if (isNullOrEmpty(value))
                throw new NullOrEmptyArgumentError("value");

            if (size == 0)
                throw new ArgumentError("size");

            if (dataSize == 0)
                throw new ArgumentError("dataSize");

            SpriteExtent.DEFAULT_VALUE = value;
            SpriteExtent.DEFAULT_SIZE = size;
            SpriteExtent.DEFAULT_DATA_SIZE = dataSize;
        }

        private function clampSpriteListAmount(amount:uint):uint
        {
            if (amount == 0)
                return DEFAULT_SPRITE_LIST_AMOUNT;
            if (amount > MAX_SPRITE_LIST_AMOUNT)
                return MAX_SPRITE_LIST_AMOUNT;
            return amount;
        }

        private function resolveThingListPageSize():uint
        {
            if (_thingListPageSize > 0)
                return _thingListPageSize;
            return _thingListAmount > 0 ? _thingListAmount : 100;
        }

        private function resolveRefThingListPageSize():uint
        {
            if (_refThingListPageSize > 0)
                return _refThingListPageSize;
            return _thingListAmount > 0 ? _thingListAmount : 100;
        }

        private function resolveSpriteListPageSize():uint
        {
            if (_spriteListPageSize > 0)
                return clampSpriteListAmount(_spriteListPageSize);
            return clampSpriteListAmount(_spriteListAmount);
        }

        private function settingsCallback(settings:ObjectBuilderSettings):void
        {
            if (isNullOrEmpty(settings))
                throw new NullOrEmptyArgumentError("settings");

            Resources.locale = settings.getLanguage()[0];
            _thingListAmount = settings.objectsListAmount;
            _spriteListAmount = clampSpriteListAmount(settings.spritesListAmount);
            _batchSize = settings.exportBatchSize > 0 ? settings.exportBatchSize : 50;

            _settings = settings;
        }

        private function createNewFilesCallback(datSignature:uint,
                sprSignature:uint,
                features:ClientFeatures):void
        {
            unloadFilesCallback();

            _version = ClientVersion.createVersion();
            _features = features ? features.clone() : LegacyVersionMigration.featuresForCurrent();
            _features.applyVersionDefaults(ClientVersion.CURRENT);
            _features.attributeServer = PokeMythContract.normalizeAttributeServer(
                _features.attributeServer || PokeMythContract.DEFAULT_ATTRIBUTE_SERVER);
            _attributeRegistry.loadServer(_features.attributeServer);

            createStorage();

            // Create things.
            _things.createNew(_version, _features);

            // Create sprites.
            _sprites.createNew(_version, _features);

            // Update preview.
            var thing:ThingType = _things.getItemType(ThingTypeStorage.MIN_ITEM_ID);
            getThingCallback(thing.id, thing.category);

            // Send sprites.
            sendSpriteList(Vector.<uint>([1]));

            Log.info(Resources.getString("logCreatedNewFiles", _version.toString()));
        }

        private function createStorage():void
        {
            _things = new ThingTypeStorage(_settings);
            _things.addEventListener(StorageEvent.LOAD, storageLoadHandler);
            _things.addEventListener(StorageEvent.CHANGE, storageChangeHandler);
            _things.addEventListener(ProgressEvent.PROGRESS, thingsProgressHandler);
            _things.addEventListener(ErrorEvent.ERROR, thingsErrorHandler);

            _sprites = new SpriteStorage();
            _sprites.addEventListener(StorageEvent.LOAD, storageLoadHandler);
            _sprites.addEventListener(StorageEvent.CHANGE, storageChangeHandler);
            _sprites.addEventListener(ProgressEvent.PROGRESS, spritesProgressHandler);
            _sprites.addEventListener(ErrorEvent.ERROR, spritesErrorHandler);
        }

        private function loadFilesCallback(datPath:String,
                sprPath:String,
                version:Version,
                serverItemsPath:String,
                features:ClientFeatures,
                knownAttributes:Array):void
        {
            loadFilesInternal(datPath, sprPath, version, serverItemsPath,
                    features, knownAttributes, false);
        }

        private function loadFilesInternal(datPath:String,
                sprPath:String,
                version:Version,
                serverItemsPath:String,
                features:ClientFeatures,
                knownAttributes:Array = null,
                preserveReference:Boolean = false):void
        {
            if (isNullOrEmpty(sprPath))
                throw new NullOrEmptyArgumentError("sprPath");

            if (!version)
                throw new NullArgumentError("version");

            if (preserveReference)
                unloadDestinationOnly();
            else
                unloadFilesCallback();

            _datFile = isNullOrEmpty(datPath) ? null : new File(datPath);
            _sprFile = new File(sprPath);
            _version = version;
            _features = features ? features.clone() : new ClientFeatures();
            if (knownAttributes)
                _knownAttributeKeys = knownAttributes;
            // Only force modern defaults when already on official 333.
            // Legacy loads keep ClientInfoLoader feature bands for correct DAT/SPR readers.
            if (_version.value == ClientVersion.CURRENT)
                _features.applyVersionDefaults(_version.value);

            if (_version && ClientVersion.isCurrent(_version.value))
            {
                _features.attributeServer = PokeMythContract.normalizeAttributeServer(
                    _features.attributeServer || PokeMythContract.DEFAULT_ATTRIBUTE_SERVER);
                _attributeRegistry.loadServer(_features.attributeServer);
            }
            else
            {
                _features.attributeServer = null;
            }

            createStorage();

            // 1/3 Loading DAT (or creating empty if SPR-only)
            sendCommand(new ProgressCommand(ProgressBarID.METADATA, 0, 3, "Loading DAT"));
            var activeThings:ThingTypeStorage = _things;
            try
            {
                if (_datFile)
                    activeThings.load(_datFile, _version, _features);
                else
                    activeThings.createNew(_version, _features);
            }
            catch (datError:Error)
            {
                if (_dualLoadInProgress)
                    failDualLoad("Client 2 (Destination) DAT failed: " + datError.message);
                else
                    throw datError;
                return;
            }

            // An ErrorEvent may have started a retry or failed the atomic load.
            if (_things != activeThings || !activeThings.loaded)
                return;

            // 2/3 Loading Server Items (if path was provided)
            if (!isNullOrEmpty(serverItemsPath))
            {
                sendCommand(new ProgressCommand(ProgressBarID.METADATA, 1, 3, "Loading Server Items"));
                loadServerItemsCallback(serverItemsPath, null, knownAttributes);
            }

            // 3/3 Loading SPR
            sendCommand(new ProgressCommand(ProgressBarID.METADATA, 2, 3, "Loading SPR"));
            var activeSprites:SpriteStorage = _sprites;
            try
            {
                activeSprites.load(_sprFile, _version, _features);
            }
            catch (sprError:Error)
            {
                if (_dualLoadInProgress)
                    failDualLoad("Client 2 (Destination) SPR failed: " + sprError.message);
                else
                    throw sprError;
            }
        }

        /**
         * After dest DAT/SPR have been read with their on-disk feature bands,
         * switch the in-memory catalog to native 74-section PokeMyth 333.
         * ITEM section ids stay put. Reference catalogs are not promoted.
         */
        private function promoteDestinationToPokeMyth333():void
        {
            if (!_things || !_things.loaded)
                return;
            if (!_things.promoteToPokeMyth333())
                return;

            _version = _things.version;
            var promotedServer:String = PokeMythContract.normalizeAttributeServer(
                _features && _features.attributeServer
                    ? _features.attributeServer
                    : PokeMythContract.DEFAULT_ATTRIBUTE_SERVER);
            _features = LegacyVersionMigration.featuresForCurrent();
            _features.attributeServer = promotedServer;
            _attributeRegistry.loadServer(_features.attributeServer);
            Log.info("Destination catalog promoted to PokeMyth 3.33 (74 DAT sections, 0x504D4A33). Compile to write native assets.");
        }

        private function loadDualFilesCallback(destDatPath:String,
                destSprPath:String,
                destVersion:Version,
                destFeatures:ClientFeatures,
                serverItemsPath:String,
                knownAttributes:Array,
                refDatPath:String,
                refSprPath:String,
                refVersion:Version,
                refFeatures:ClientFeatures):void
        {
            _dualLoadInProgress = true;
            sendCommand(new DualLoadStatusCommand(DualLoadStatusCommand.STARTED));
            Log.info("Open Dual started: loading Client 2 (Destination) first.");

            try
            {
                if (isNullOrEmpty(destSprPath))
                    throw new NullOrEmptyArgumentError("destSprPath");
                if (!destVersion)
                    throw new NullArgumentError("destVersion");
                if (isNullOrEmpty(refSprPath))
                    throw new NullOrEmptyArgumentError("refSprPath");
                if (!refVersion)
                    throw new NullArgumentError("refVersion");

                // Reset both sides without publishing a transient reference=false.
                _pendingRefLoad = false;
                clearPendingReferenceParams();
                unloadReferenceInternal(false);
                unloadDestinationOnly();

                _refExtendedRetried = false;
                _refImprovedAnimRetried = false;
                _refFeaturesLegacyRetried = false;

                _pendingRefDatPath = isNullOrEmpty(refDatPath) ? null : refDatPath;
                _pendingRefSprPath = refSprPath;
                _pendingRefVersion = refVersion;
                _pendingRefFeatures = refFeatures ? refFeatures.clone() : new ClientFeatures();
                _pendingRefLoad = true;

                // Client 1 starts from clientLoadComplete only after Client 2 is ready.
                loadFilesInternal(destDatPath, destSprPath, destVersion, serverItemsPath,
                        destFeatures, knownAttributes, true);
            }
            catch (error:Error)
            {
                failDualLoad(error.message);
            }
        }

        private function startPendingReferenceLoad():void
        {
            if (!_pendingRefLoad)
                return;

            _pendingRefLoad = false;

            if (isNullOrEmpty(_pendingRefSprPath))
            {
                failReferenceLoad("SPR path missing.");
                return;
            }

            _refDatFile = isNullOrEmpty(_pendingRefDatPath) ? null : new File(_pendingRefDatPath);
            _refSprFile = new File(_pendingRefSprPath);
            _refVersion = _pendingRefVersion;
            _refFeatures = _pendingRefFeatures ? _pendingRefFeatures.clone() : new ClientFeatures();

            // Resolve Version from file signatures; keep UI/OTFI feature flags.
            if (!resolveReferenceVersionAndFeatures())
                return;

            createReferenceStorage();

            sendCommand(new ProgressCommand(ProgressBarID.METADATA, 0, 2, "Loading Reference DAT"));
            try
            {
                if (_refDatFile)
                    _refThings.load(_refDatFile, _refVersion, _refFeatures);
                else
                    _refThings.createNew(_refVersion, _refFeatures);
            }
            catch (error:Error)
            {
                failReferenceLoad(error.message);
                return;
            }

            // If DAT failed via ErrorEvent, storage is not loaded â€” stop before SPR.
            // If a retry handler already finished DAT+SPR, do not load SPR again.
            if (!_refThings || !_refThings.loaded)
                return;

            if (_refSprites && _refSprites.loaded)
                return;

            sendCommand(new ProgressCommand(ProgressBarID.METADATA, 1, 2, "Loading Reference SPR"));
            try
            {
                _refSprites.load(_refSprFile, _refVersion, _refFeatures);
            }
            catch (sprError:Error)
            {
                failReferenceLoad(sprError.message);
            }
        }

        /**
         * Resolve Version from DAT/SPR signatures. Keep Open Dual UI/OTFI features;
         * only fill defaults when features are missing.
         */
        private function resolveReferenceVersionAndFeatures():Boolean
        {
            if (!_refSprFile || !_refSprFile.exists)
            {
                failReferenceLoad("SPR file missing.");
                return false;
            }

            var datSignature:uint = 0;
            var sprSignature:uint = 0;
            var stream:FileStream = new FileStream();
            try
            {
                if (_refDatFile && _refDatFile.exists)
                {
                    stream.open(_refDatFile, FileMode.READ);
                    stream.endian = Endian.LITTLE_ENDIAN;
                    datSignature = stream.readUnsignedInt();
                    stream.close();
                }

                stream.open(_refSprFile, FileMode.READ);
                stream.endian = Endian.LITTLE_ENDIAN;
                sprSignature = stream.readUnsignedInt();
                stream.close();
            }
            catch (error:Error)
            {
                try { stream.close(); } catch (closeError:Error) {}
                failReferenceLoad("Failed to read signatures: " + error.message);
                return false;
            }

            var resolved:Version = VersionStorage.getInstance().getBySignatures(datSignature, sprSignature);
            if (!resolved
                    && ClientVersion.isReadablePokeMythDatSignature(datSignature)
                    && sprSignature == ClientVersion.SPR_SIGNATURE)
            {
                resolved = ClientVersion.createVersion();
            }
            if (resolved)
                _refVersion = resolved;
            else if (!_refVersion)
            {
                failReferenceLoad("Unsupported signatures dat=0x"
                        + datSignature.toString(16).toUpperCase()
                        + " spr=0x"
                        + sprSignature.toString(16).toUpperCase());
                return false;
            }

            if (!_refFeatures)
                _refFeatures = new ClientFeatures();

            var isOfficial333:Boolean = (ClientVersion.isReadablePokeMythDatSignature(datSignature) &&
                    sprSignature == ClientVersion.SPR_SIGNATURE);

            // Only apply band defaults when UI did not supply a usable feature set
            // (all-false with no transparency often means empty/default constructor).
            var uiLooksEmpty:Boolean = !_refFeatures.extended
                    && !_refFeatures.improvedAnimations
                    && !_refFeatures.frameGroups
                    && !_refFeatures.transparency;

            if (uiLooksEmpty)
            {
                if (isOfficial333 || ClientVersion.isCurrent(_refVersion.value))
                    _refFeatures = LegacyVersionMigration.featuresForCurrent();
                else
                    _refFeatures = LegacyVersionMigration.featuresForLegacy(_refVersion.value);
            }

            Log.info("Client 1 (ReferÃªncia) resolved version=" + _refVersion.valueStr
                    + " extended=" + _refFeatures.extended
                    + " improvedAnimations=" + _refFeatures.improvedAnimations
                    + " frameGroups=" + _refFeatures.frameGroups
                    + " transparency=" + _refFeatures.transparency);
            return true;
        }

        private function failReferenceLoad(message:String):void
        {
            var detail:String = message ? message : "unknown error";
            var flags:String = "";
            if (_refVersion || _refFeatures)
            {
                flags = " [version=" + (_refVersion ? _refVersion.valueStr : "?")
                        + " extended=" + (_refFeatures ? _refFeatures.extended : "?")
                        + " improvedAnimations=" + (_refFeatures ? _refFeatures.improvedAnimations : "?")
                        + " frameGroups=" + (_refFeatures ? _refFeatures.frameGroups : "?")
                        + " transparency=" + (_refFeatures ? _refFeatures.transparency : "?")
                        + "]";
            }

            var failure:String = "Client 1 (Reference) load failed: " + detail + flags;
            if (_dualLoadInProgress)
            {
                failDualLoad(failure);
                return;
            }

            sendCommand(new HideProgressBarCommand(ProgressBarID.METADATA));
            Log.error(failure);
            _pendingRefLoad = false;
            clearPendingReferenceParams();
            unloadReferenceCallback();
        }

        /**
         * Rolls back both clients and publishes exactly one terminal failure.
         */
        private function failDualLoad(message:String):void
        {
            if (!_dualLoadInProgress)
                return;

            var detail:String = isNullOrEmpty(message) ? "Unknown Open Dual error." : message;
            _dualLoadInProgress = false;
            _pendingRefLoad = false;
            clearPendingReferenceParams();
            unloadReferenceInternal(false);
            unloadDestinationOnly();

            sendCommand(new HideProgressBarCommand(ProgressBarID.METADATA));
            Log.error("Open Dual failed: " + detail);
            sendCommand(new DualLoadStatusCommand(DualLoadStatusCommand.FAILED, detail));
        }

        private function completeDualLoad():void
        {
            if (!_dualLoadInProgress)
                return;

            _dualLoadInProgress = false;
            _pendingRefLoad = false;
            clearPendingReferenceParams();
            bindMigratedHidePair();
            sendCommand(new HideProgressBarCommand(ProgressBarID.METADATA));
            Log.info("Open Dual complete: Destination and Reference are ready.");
            sendCommand(new DualLoadStatusCommand(DualLoadStatusCommand.COMPLETE));
        }

        private function retryReferenceDatLoad(progressLabel:String):Boolean
        {
            if (_refThings)
            {
                _refThings.removeEventListener(StorageEvent.LOAD, refStorageLoadHandler);
                _refThings.removeEventListener(ErrorEvent.ERROR, refThingsErrorHandler);
                _refThings.unload();
                _refThings = null;
            }

            _refThings = new ThingTypeStorage(_settings);
            _refThings.addEventListener(StorageEvent.LOAD, refStorageLoadHandler);
            _refThings.addEventListener(ErrorEvent.ERROR, refThingsErrorHandler);

            sendCommand(new ProgressCommand(ProgressBarID.METADATA, 0, 2, progressLabel));
            try
            {
                if (_refDatFile)
                    _refThings.load(_refDatFile, _refVersion, _refFeatures);
                else
                    _refThings.createNew(_refVersion, _refFeatures);
            }
            catch (error:Error)
            {
                failReferenceLoad(error.message);
                return false;
            }

            if (!_refThings || !_refThings.loaded)
                return false;

            sendCommand(new ProgressCommand(ProgressBarID.METADATA, 1, 2, "Loading Reference SPR"));
            try
            {
                _refSprites.load(_refSprFile, _refVersion, _refFeatures);
            }
            catch (sprError:Error)
            {
                failReferenceLoad(sprError.message);
                return false;
            }
            return true;
        }

        private function clearPendingReferenceParams():void
        {
            _pendingRefDatPath = null;
            _pendingRefSprPath = null;
            _pendingRefVersion = null;
            _pendingRefFeatures = null;
        }

        private function createReferenceStorage():void
        {
            // Unload previous ref storage without wiping active file handles we just set.
            if (_refThings)
            {
                _refThings.unload();
                _refThings.removeEventListener(StorageEvent.LOAD, refStorageLoadHandler);
                _refThings.removeEventListener(ErrorEvent.ERROR, refThingsErrorHandler);
                _refThings = null;
            }

            if (_refSprites)
            {
                _refSprites.unload();
                _refSprites.removeEventListener(StorageEvent.LOAD, refStorageLoadHandler);
                _refSprites.removeEventListener(ErrorEvent.ERROR, refSpritesErrorHandler);
                _refSprites = null;
            }

            _refThings = new ThingTypeStorage(_settings);
            _refThings.addEventListener(StorageEvent.LOAD, refStorageLoadHandler);
            _refThings.addEventListener(ErrorEvent.ERROR, refThingsErrorHandler);

            _refSprites = new SpriteStorage();
            _refSprites.addEventListener(StorageEvent.LOAD, refStorageLoadHandler);
            _refSprites.addEventListener(ErrorEvent.ERROR, refSpritesErrorHandler);
        }


        private function compileAsCallback(datPath:String,
                sprPath:String,
                serverItemsPath:String,
                serverItemsBinaryPeer:String,
                version:Version,
                features:ClientFeatures,
                saveServerItems:Boolean = false,
                pendingItems:Vector.<ServerItemData> = null):void
        {
            if (pendingItems && pendingItems.length > 0)
            {
                if (!applyPendingServerItems(pendingItems, 0, false))
                    return;
            }

            if (isNullOrEmpty(datPath))
                throw new NullOrEmptyArgumentError("datPath");

            if (isNullOrEmpty(sprPath))
                throw new NullOrEmptyArgumentError("sprPath");

            if (!version)
                throw new NullArgumentError("version");

            if (!_things || !_things.loaded)
                throw new Error(Resources.getString("metadataNotLoaded"));

            if (!_sprites || !_sprites.loaded)
                throw new Error(Resources.getString("spritesNotLoaded"));

            // Compile always writes native PokeMyth 3.33 (74 DAT sections, PMSP, 0x504D4A33).
            version = ClientVersion.createVersion();
            features = features ? features.clone() : LegacyVersionMigration.featuresForCurrent();
            features.applyVersionDefaults(ClientVersion.CURRENT);
            features.attributeServer = PokeMythContract.normalizeAttributeServer(
                features.attributeServer || PokeMythContract.DEFAULT_ATTRIBUTE_SERVER);

            var dat:File = new File(datPath);
            var spr:File = new File(sprPath);
            var structureChanged:Boolean = _features.differs(features);

            if (otbLoaded && _items && _items.changed)
                saveServerItems = true;

            // Update attribute server in registry using the features passed to compile
            if (features.attributeServer)
            {
                _attributeRegistry.loadServer(features.attributeServer);
            }

            var hideOverlay:Boolean = true;
            try
            {
                // 1/3 Saving DAT
                sendCommand(new ProgressCommand(ProgressBarID.METADATA, 0, 3, "Saving DAT"));
                if (!_things.compile(dat, version, features))
                {
                    Log.error("Failed to save DAT.");
                    return;
                }

                // 2/3 Saving SPR
                sendCommand(new ProgressCommand(ProgressBarID.METADATA, 1, 3, "Saving SPR"));
                if (!_sprites.compile(spr, version, features))
                {
                    Log.error("Failed to save SPR.");
                    return;
                }

                // 3/3 Server items â€” only when user explicitly opts in
                if (saveServerItems && otbLoaded && _items && _items.loaded)
                {
                    var validationError:String = _items.validateServerIds();
                    if (validationError)
                    {
                        Log.error(validationError);
                        return;
                    }

                    sendCommand(new ProgressCommand(ProgressBarID.METADATA, 2, 3, "Saving Server Items"));

                    var itemsDir:File = null;
                    if (!isNullOrEmpty(serverItemsPath))
                    {
                        var pathFile:File = new File(serverItemsPath);
                        if (pathFile.exists && pathFile.isDirectory)
                            itemsDir = pathFile;
                        else if (pathFile.exists)
                            itemsDir = pathFile.parent;
                        else if (pathFile.parent && pathFile.parent.exists)
                            itemsDir = pathFile.parent;
                    }
                    if (!itemsDir && _items.file)
                        itemsDir = _items.file.parent;

                    if (itemsDir)
                    {
                        var peer:String = serverItemsBinaryPeer;
                        if (!peer)
                            peer = _items.binaryFormat || OTFormat.OTB;
                        if (!_items.saveServerItemsWithBackup(itemsDir, peer, dat))
                        {
                            Log.error("Failed to save server items (backup or write). DAT/SPR were saved.");
                        }
                    }
                    else
                    {
                        Log.error("Cannot save server items: no items directory.");
                    }
                }
                else if (saveServerItems)
                {
                    Log.warn("Save server items requested but OTB/items are not loaded.");
                }

                // Save .otfi file
                var dir:File = FileUtil.getDirectory(dat);
                var otfiFile:File = dir.resolvePath(FileUtil.getName(dat) + ".otfi");
                var otfi:OTFI = new OTFI(features, dat.name, spr.name, SpriteExtent.DEFAULT_SIZE, SpriteExtent.DEFAULT_DATA_SIZE);
                otfi.save(otfiFile);

                // Complete
                sendCommand(new ProgressCommand(ProgressBarID.METADATA, 3, 3, "Saving complete"));

                _datFile = dat;
                _sprFile = spr;
                _version = version;
                _features = features;

                clientCompileComplete();
                hideOverlay = false;

                if (structureChanged)
                {
                    sendCommand(new NeedToReloadCommand(features));
                }
            }
            catch (error:Error)
            {
                Log.error("Compile failed: " + error.message);
                if (error.getStackTrace())
                    Log.error(error.getStackTrace());
            }
            finally
            {
                if (hideOverlay)
                    sendCommand(new HideProgressBarCommand(ProgressBarID.METADATA));
            }
        }

        private function unloadDestinationOnly():void
        {
            _otbSwapUndo = null;
            if (_dupUndo && _dupUndo.target == DuplicateFinder.DESTINATION)
                _dupUndo = null;
            if (_things)
            {
                _things.unload();
                _things.removeEventListener(StorageEvent.LOAD, storageLoadHandler);
                _things.removeEventListener(StorageEvent.CHANGE, storageChangeHandler);
                _things.removeEventListener(ProgressEvent.PROGRESS, thingsProgressHandler);
                _things.removeEventListener(ErrorEvent.ERROR, thingsErrorHandler);
                _things = null;
            }

            if (_sprites)
            {
                _sprites.unload();
                _sprites.removeEventListener(StorageEvent.LOAD, storageLoadHandler);
                _sprites.removeEventListener(StorageEvent.CHANGE, storageChangeHandler);
                _sprites.removeEventListener(ProgressEvent.PROGRESS, spritesProgressHandler);
                _sprites.removeEventListener(ErrorEvent.ERROR, spritesErrorHandler);
                _sprites = null;
            }

            _datFile = null;
            _sprFile = null;
            _version = null;
            _features = null;
            _errorMessage = null;
            if (_items)
            {
                _items.unload();
                _items.removeEventListener(ProgressEvent.PROGRESS, itemsProgressHandler);
                _items = null;
            }
        }

        private function unloadFilesCallback():void
        {
            _dualLoadInProgress = false;
            _pendingRefLoad = false;
            clearPendingReferenceParams();
            unloadReferenceCallback();
            unloadDestinationOnly();
        }

        private function unloadReferenceCallback():void
        {
            unloadReferenceInternal(true);
        }

        private function unloadReferenceInternal(notifyUI:Boolean):void
        {
            if (_dupUndo && _dupUndo.target == DuplicateFinder.REFERENCE)
                _dupUndo = null;
            if (_refThings)
            {
                _refThings.unload();
                _refThings.removeEventListener(StorageEvent.LOAD, refStorageLoadHandler);
                _refThings.removeEventListener(ErrorEvent.ERROR, refThingsErrorHandler);
                _refThings = null;
            }

            if (_refSprites)
            {
                _refSprites.unload();
                _refSprites.removeEventListener(StorageEvent.LOAD, refStorageLoadHandler);
                _refSprites.removeEventListener(ErrorEvent.ERROR, refSpritesErrorHandler);
                _refSprites = null;
            }

            _refDatFile = null;
            _refSprFile = null;
            _refVersion = null;
            _refFeatures = null;
            _refShowMigrated = false;
            MigratedHideStore.getInstance().unbind();

            if (notifyUI)
            {
                // Notify UI that reference is gone.
                var emptyInfo:ClientInfo = new ClientInfo();
                emptyInfo.loaded = false;
                sendCommand(new SetRefClientInfoCommand(emptyInfo));
            }
        }

        /**
         * Load Server Items (OTB/XML) using ServerItemStorage
         */
        private function loadServerItemsCallback(serverItemsPath:String, itemsXmlPath:String = null, knownAttributes:Array = null):void
        {
            if (isNullOrEmpty(serverItemsPath))
            {
                Log.error(Resources.getString("otbPathEmpty")); // Keep resource key for now unless invalid
                return;
            }

            var otbFile:File = new File(serverItemsPath);
            if (!_items)
            {
                _items = new ServerItemStorage();
                _items.addEventListener(ProgressEvent.PROGRESS, itemsProgressHandler);
            }

            // Set known attributes (injected from main thread); keep last set for extended retry
            if (knownAttributes)
            {
                _knownAttributeKeys = knownAttributes;
                _items.knownAttributeKeys = knownAttributes;
            }
            else if (_knownAttributeKeys)
            {
                _items.knownAttributeKeys = _knownAttributeKeys;
            }

            if (_items.load(otbFile))
            {
                // Update client info with otbLoaded state
                sendClientInfo();

                // Refresh the thing list to show server IDs
                if (clientLoaded)
                {
                    sendThingList(Vector.<uint>([ThingTypeStorage.MIN_ITEM_ID]), ThingCategory.ITEM);
                }

                Log.info(Resources.getString("logOtbLoaded", _items.items.count));
            }
            // Failures are logged inside ServerItemStorage.load with detailed messages.
        }

        /**
         * Reloads item attributes from DAT for all OTB items.
         * Used internally (e.g. after sprite optimize); not exposed as a worker command.
         */
        private function reloadItemAttributesCallback(selectedId:uint, recalculateHashes:Boolean = false):void
        {
            if (!_items || !_items.loaded)
            {
                Log.error(Resources.getString("noOtbLoaded", "reload item attributes"));
                return;
            }

            if (!_things || !_things.loaded)
            {
                Log.error(Resources.getString("noDatLoaded", "reload item attributes"));
                return;
            }

            var items:Array = _items.items.toArray();
            var progressLabel:String = recalculateHashes ? Resources.getString("reloadingWithHashes") : Resources.getString("reloadingItemAttributes");

            var reloaded:uint = syncOtbItems(items, false, recalculateHashes, progressLabel);

            Log.info(Resources.getString("logReloadedItems", reloaded));

            // Mark OTB as changed to enable Compile
            if (reloaded > 0)
            {
                _items.invalidate();
                sendClientInfo();
            }

            // Refresh the thing list preserving selection
            var targetId:uint = selectedId > 0 ? selectedId : ThingTypeStorage.MIN_ITEM_ID;
            sendThingList(Vector.<uint>([targetId]), ThingCategory.ITEM);
        }

        private function syncOtbItems(items:Array, syncType:Boolean, recalculateHashes:Boolean = false, progressLabel:String = null):uint
        {
            if (!items || items.length == 0)
                return 0;

            var total:uint = items.length;
            var processed:uint = 0;
            var spriteStorageForHash:SpriteStorage = recalculateHashes ? _sprites : null;

            if (!progressLabel)
                progressLabel = Resources.getString("reloadingItemAttributes");
            sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, 0, total, progressLabel));

            for each (var serverItem:ServerItem in items)
            {
                var thing:ThingType = _things.getItemType(serverItem.clientId);
                if (thing)
                {
                    OtbSync.syncFromThingType(serverItem, thing, syncType, _version.value, spriteStorageForHash);
                    processed++;
                }

                if (processed % 500 == 0)
                {
                    sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, processed, total, progressLabel));
                }
            }
            sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, total, total, Resources.getString("done")));
            return processed;
        }

        /**
         * Updates existing OTB rows for this Thing look. Never creates a ServerID.
         * Used for update / move / swap / recategorize of Things that already exist.
         */
        private function syncExistingOtbForThing(thingId:uint, category:String):void
        {
            if (!otbLoaded || !ThingCategory.isItemFamily(category))
                return;

            var thing:ThingType = _things.getThingType(thingId, category);
            if (!thing)
                return;

            _items.updateItemsFromThing(thing, _version.value, _sprites);
        }

        private function syncExistingOtbForThings(ids:Vector.<uint>, category:String):void
        {
            if (!ids || ids.length == 0)
                return;
            for each (var id:uint in ids)
                syncExistingOtbForThing(id, category);
        }

        /**
         * Syncs an item with OTB if it exists, or creates a single entry if missing.
         * Only for genuinely new Things (New Thing, import add, duplicate, migrate-new)
         * when syncOtbOnAdd is on. Do not use on update/move/swap/recategorize.
         */
        private function syncOrCreateItem(thingId:uint, category:String):void
        {
            if (!otbLoaded || !ThingCategory.isItemFamily(category))
                return;

            var thing:ThingType = _things.getThingType(thingId, category);
            if (!thing)
                return;

            var synced:Boolean = _items.updateItemsFromThing(thing, _version.value, _sprites);
            if (!synced && _settings.syncOtbOnAdd)
            {
                var created:ServerItem = _items.createItemForThing(thing, _version.value, _sprites);
                if (created)
                {
                    Log.info(Resources.getString("logCreatedServerItem", created.id, created.clientId));
                    sendClientInfo();
                }
            }
        }

        private function createServerItemCallback(clientId:uint, datCategory:String = null):void
        {
            if (!otbLoaded)
            {
                Log.error(Resources.getString("noOtbLoaded", "create server item"));
                return;
            }

            var cat:String = datCategory && datCategory.length > 0 ? datCategory : ThingCategory.ITEM;
            var thing:ThingType = _things.getThingType(clientId, cat);
            if (!thing)
                return;

            var item:ServerItem = _items.createItemForThing(thing, _version.value, _sprites);
            if (item)
            {
                Log.info(Resources.getString("logCreatedServerItem", item.id, item.clientId));
                sendClientInfo();
                getThingCallback(clientId, cat);
                sendThingList(Vector.<uint>([clientId]), cat, true);
                sendServerItemList(Vector.<uint>([item.id]), true);
            }
        }

        private function reloadServerItemCallback(clientId:uint, datCategory:String = null):void
        {
            if (!otbLoaded)
                return;

            var cat:String = datCategory && datCategory.length > 0 ? datCategory : ThingCategory.ITEM;
            var thing:ThingType = _things.getThingType(clientId, cat);
            if (!thing)
                return;

            if (_items.reloadItemFromThing(thing, _version.value, _sprites))
            {
                var reloaded:ServerItem = _items.getItemByLook(cat, clientId);
                getThingCallback(clientId, cat);
                sendThingList(Vector.<uint>([clientId]), cat, true);
                if (reloaded)
                    sendServerItemList(Vector.<uint>([reloaded.id]), true);
            }
        }

        private function duplicateServerItemCallback(clientId:uint):void
        {
            if (!otbLoaded)
                return;

            var copy:ServerItem = _items.duplicateServerItem(clientId);
            if (copy)
            {
                Log.info(Resources.getString("logDuplicatedServerItem", copy.id, copy.clientId));
                sendClientInfo();
                getThingCallback(clientId, ThingCategory.ITEM);
                sendThingList(Vector.<uint>([clientId]), ThingCategory.ITEM, true);
                sendServerItemList(Vector.<uint>([copy.id]), true);
            }
        }

        private function duplicateServerItemByIdCallback(serverId:uint):void
        {
            if (!otbLoaded || serverId == 0)
                return;

            var copy:ServerItem = _items.duplicateServerItemById(serverId);
            if (copy)
            {
                Log.info(Resources.getString("logDuplicatedServerItem", copy.id, copy.clientId));
                sendClientInfo();
                var dupCat:String = copy.datCategory && copy.datCategory.length > 0 ? copy.datCategory : ThingCategory.ITEM;
                if (copy.clientId > 0 && _things && _things.getThingType(copy.clientId, dupCat))
                    getThingCallback(copy.clientId, dupCat, copy.id);
                sendServerItemList(Vector.<uint>([copy.id]), true);
            }
        }

        private function appendServerItemsCallback(count:uint,
                startId:uint = 0,
                endId:uint = 0,
                category:String = null,
                otherPending:Vector.<ServerItemData> = null):void
        {
            if (!otbLoaded || !_items || !_items.items || count == 0)
                return;
            var ids:Vector.<uint> = _items.items.peekAppendIds(count);
            if (!createPlaceholdersChecked(ids, count, startId, endId, category, otherPending, "append"))
                return;
            Log.info("Created " + ids.length + " server item(s) at end.");
            sendClientInfo();
            sendServerItemList(Vector.<uint>([_items.items.maxId]), true, _serverItemListFilter);
        }

        private function fillServerIdGapsCallback(count:uint,
                startId:uint = 0,
                endId:uint = 0,
                category:String = null,
                otherPending:Vector.<ServerItemData> = null):void
        {
            if (!otbLoaded || !_items || !_items.items || count == 0)
                return;
            var ids:Vector.<uint> = _items.items.peekGapIds(count);
            if (!createPlaceholdersChecked(ids, count, startId, endId, category, otherPending, "fill"))
                return;
            Log.info("Filled missing Server ID gap(s) starting at SID " + ids[0] + ".");
            sendClientInfo();
            sendServerItemList(Vector.<uint>([ids[0]]), true, _serverItemListFilter);
        }

        /**
         * Validates an optional client-id range, then creates every peeked id.
         * A short peek creates nothing.
         */
        private function createPlaceholdersChecked(ids:Vector.<uint>,
                count:uint,
                startId:uint,
                endId:uint,
                category:String,
                otherPending:Vector.<ServerItemData>,
                mode:String):Boolean
        {
            if (!ids || ids.length != count)
            {
                refuseClientRange(mode == "fill"
                        ? "Not enough Server ID gaps for that quantity. Nothing was created."
                        : "Not enough free server ids. Nothing was created.");
                return false;
            }
            var useRange:Boolean = startId > 0 || endId > 0;
            if (useRange)
            {
                var problem:String = clientRangeProblem(startId, endId, category, otherPending, null, int(count), true);
                if (problem)
                {
                    refuseClientRange(problem);
                    return false;
                }
            }
            var created:uint = _items.items.createPlaceholders(ids, useRange ? startId : 0, category);
            if (created != count)
            {
                refuseClientRange("Could not create every server item. Nothing further was changed.");
                return false;
            }
            _items.invalidate();
            return true;
        }

        private function refuseClientRange(message:String):void
        {
            Log.error(message);
            sendCommand(new SetClientIdRangeResultCommand(false, message, null, null));
        }

        private function findNextOutOfSyncCallback(afterServerId:uint):void
        {
            var next:ServerItem = null;
            if (otbLoaded && _items && _items.items && _things)
            {
                for each (var item:ServerItem in _items.items.toArray())
                {
                    if (item.id <= afterServerId)
                        continue;
                    if (next && item.id >= next.id)
                        continue;
                    var cat:String = item.datCategory && item.datCategory.length > 0
                            ? item.datCategory
                            : ThingCategory.ITEM;
                    var thing:ThingType = item.clientId > 0
                            ? _things.getThingType(item.clientId, cat)
                            : null;
                    if (!thing || OtbSync.flagsMatch(item, thing, _version ? _version.value : 0))
                        continue;
                    next = item;
                }
            }

            if (!next)
            {
                sendCommand(new SetNextOutOfSyncCommand(0, 0, ""));
                return;
            }
            var nextCat:String = next.datCategory && next.datCategory.length > 0
                    ? next.datCategory
                    : ThingCategory.ITEM;
            sendCommand(new SetNextOutOfSyncCommand(next.id, next.clientId, nextCat));
        }

        private function validateClientIdRangeCallback(serverIds:Vector.<uint>,
                startId:uint,
                endId:uint,
                category:String,
                otherPending:Vector.<ServerItemData>):void
        {
            var selectedCount:int = serverIds ? serverIds.length : 0;
            var excluded:Object = {};
            var mark:int = 0;
            while (serverIds && mark < serverIds.length)
            {
                excluded[serverIds[mark]] = true;
                mark++;
            }
            var problem:String = clientRangeProblem(startId, endId, category, otherPending, excluded, selectedCount, false);
            if (problem)
            {
                sendCommand(new SetClientIdRangeResultCommand(false, problem, null, null));
                return;
            }

            var ordered:Vector.<uint> = sortedIds(serverIds);
            var snapshots:Vector.<ServerItemData> = new Vector.<ServerItemData>();
            var previews:Vector.<ServerItemListItem> = new Vector.<ServerItemListItem>();
            var index:int = 0;
            while (index < ordered.length)
            {
                var source:ServerItem = _items.getItem(ordered[index]);
                if (!source)
                {
                    sendCommand(new SetClientIdRangeResultCommand(false,
                            "Server id " + ordered[index] + " was not found. Nothing was changed.",
                            null, null));
                    return;
                }
                var copy:ServerItem = source.clone();
                copy.clientId = startId + index;
                copy.datCategory = category;
                var data:ServerItemData = ServerItemData.fromServerItem(copy, false);
                var thing:ThingType = _things.getThingType(copy.clientId, category);
                if (thing)
                    data.outOfSync = !OtbSync.flagsMatch(copy, thing, _version ? _version.value : 0);
                snapshots.push(data);
                previews.push(buildServerItemListItem(copy));
                index++;
            }
            sendCommand(new SetClientIdRangeResultCommand(true, "", snapshots, previews));
        }

        /**
         * Shared by Set Client IDs and Create/Complete.
         * quantityWording uses "Quantity is N" instead of "Selected N items".
         * Returns null when the range can be applied.
         */
        private function clientRangeProblem(startId:uint,
                endId:uint,
                category:String,
                otherPending:Vector.<ServerItemData>,
                excluded:Object,
                expectedCount:int,
                quantityWording:Boolean):String
        {
            if (!category || category.length == 0)
                return "Choose a DAT category.";
            if (startId == 0 || endId == 0 || startId > endId)
                return "Start client id is greater than the end client id.";
            var range:int = int(endId - startId + 1);
            if (range != expectedCount)
            {
                if (quantityWording)
                    return "Quantity is " + expectedCount + " but the range has " + range + " client ids.";
                return "Selected " + expectedCount + " items but the range has " + range + " client ids.";
            }
            if (!otbLoaded || !_items || !_things)
                return "No client is loaded.";

            var missing:Vector.<uint> = new Vector.<uint>();
            var cid:uint = startId;
            while (true)
            {
                if (!_things.getThingType(cid, category))
                    missing.push(cid);
                if (cid == endId)
                    break;
                cid++;
            }
            if (missing.length > 0)
                return "These client ids are not in " + category + ": " + joinIds(missing) + ".";

            var pendingById:Object = {};
            var p:int = 0;
            while (otherPending && p < otherPending.length)
            {
                var pending:ServerItemData = otherPending[p];
                if (pending && pending.id > 0 && (!excluded || !excluded[pending.id]))
                    pendingById[pending.id] = pending;
                p++;
            }

            var conflicts:Array = [];
            var all:Array = _items.items ? _items.items.toArray() : [];
            var n:int = 0;
            while (n < all.length)
            {
                var item:ServerItem = all[n] as ServerItem;
                n++;
                if (!item || (excluded && excluded[item.id]))
                    continue;
                var usedId:uint = item.clientId;
                var usedCat:String = item.datCategory && item.datCategory.length > 0
                        ? item.datCategory
                        : ThingCategory.ITEM;
                var cover:ServerItemData = pendingById[item.id] as ServerItemData;
                if (cover)
                {
                    usedId = cover.clientId;
                    usedCat = cover.datCategory && cover.datCategory.length > 0
                            ? cover.datCategory
                            : ThingCategory.ITEM;
                    delete pendingById[item.id];
                }
                if (usedCat == category && usedId >= startId && usedId <= endId)
                    conflicts.push(item.id + " -> " + usedId);
            }
            for (var leftKey:String in pendingById)
            {
                var left:ServerItemData = pendingById[leftKey] as ServerItemData;
                if (!left || (excluded && excluded[left.id]))
                    continue;
                var leftCat:String = left.datCategory && left.datCategory.length > 0
                        ? left.datCategory
                        : ThingCategory.ITEM;
                if (leftCat == category && left.clientId >= startId && left.clientId <= endId)
                    conflicts.push(left.id + " -> " + left.clientId);
            }
            if (conflicts.length > 0)
                return "These client ids are already used: " + joinText(conflicts) + ".";
            return null;
        }

        private function sortedIds(serverIds:Vector.<uint>):Vector.<uint>
        {
            var ordered:Vector.<uint> = new Vector.<uint>();
            var i:int = 0;
            while (serverIds && i < serverIds.length)
            {
                ordered.push(serverIds[i]);
                i++;
            }
            var a:int = 0;
            while (a < ordered.length)
            {
                var b:int = a + 1;
                while (b < ordered.length)
                {
                    if (ordered[b] < ordered[a])
                    {
                        var swap:uint = ordered[a];
                        ordered[a] = ordered[b];
                        ordered[b] = swap;
                    }
                    b++;
                }
                a++;
            }
            return ordered;
        }

        private function joinIds(ids:Vector.<uint>):String
        {
            var parts:Array = [];
            var limit:int = ids.length < 8 ? ids.length : 8;
            var i:int = 0;
            while (i < limit)
            {
                parts.push(String(ids[i]));
                i++;
            }
            var text:String = parts.join(", ");
            if (ids.length > limit)
                text += " and " + (ids.length - limit) + " more";
            return text;
        }

        private function joinText(parts:Array):String
        {
            var limit:int = parts.length < 8 ? parts.length : 8;
            var shown:Array = [];
            var i:int = 0;
            while (i < limit)
            {
                shown.push(String(parts[i]));
                i++;
            }
            var text:String = shown.join(", ");
            if (parts.length > limit)
                text += " and " + (parts.length - limit) + " more";
            return text;
        }

        private function getServerItemSnapshotsCallback(serverIds:Vector.<uint>):void
        {
            var out:Vector.<ServerItemData> = new Vector.<ServerItemData>();
            if (serverIds && otbLoaded && _items)
            {
                var i:int = 0;
                while (i < serverIds.length)
                {
                    var item:ServerItem = _items.getItem(serverIds[i]);
                    if (item)
                    {
                        var cat:String = item.datCategory && item.datCategory.length > 0
                                ? item.datCategory
                                : ThingCategory.ITEM;
                        var thing:ThingType = item.clientId > 0 && _things
                                ? _things.getThingType(item.clientId, cat)
                                : null;
                        var data:ServerItemData = thing
                                ? buildServerItemData(thing, item)
                                : ServerItemData.fromServerItem(item, false);
                        if (data)
                            out.push(data);
                    }
                    i++;
                }
            }
            sendCommand(new SetServerItemSnapshotsCommand(out));
        }

        private function applyPendingServerItemsCallback(items:Vector.<ServerItemData>, focusServerId:uint = 0):void
        {
            applyPendingServerItems(items, focusServerId, true);
        }

        private function previewDatServerItemCallback(serverId:uint):void
        {
            if (!otbLoaded || !_items || serverId == 0)
                return;

            var existing:ServerItem = _items.getItem(serverId);
            if (!existing)
            {
                Log.error("Server id " + serverId + " was not found. Nothing was written.");
                return;
            }

            var cat:String = existing.datCategory && existing.datCategory.length > 0
                    ? existing.datCategory
                    : ThingCategory.ITEM;
            var thing:ThingType = existing.clientId > 0 && _things
                    ? _things.getThingType(existing.clientId, cat)
                    : null;
            if (!thing)
            {
                Log.error("Server id " + serverId + " has no DAT thing to reload.");
                return;
            }

            var copy:ServerItem = existing.clone();
            OtbSync.syncFromThingType(copy, thing, true, _version ? _version.value : 0, _sprites);
            var data:ServerItemData = ServerItemData.fromServerItem(copy, false);
            data.spriteHashMatch = true;
            sendCommand(new SetDatPreviewCommand(data));
        }

        /**
         * Validates every clone before writing. One failure leaves the OTB unchanged.
         * @return false when nothing was written
         */
        private function applyPendingServerItems(items:Vector.<ServerItemData>, focusServerId:uint, saveNow:Boolean):Boolean
        {
            if (!otbLoaded || !_items || !items || items.length == 0)
            {
                sendCommand(new SetPendingApplyResultCommand(false, 0));
                return false;
            }

            var index:int = 0;
            while (index < items.length)
            {
                var pending:ServerItemData = items[index];
                if (!pending || !pending.hasEntry || !_items.getItem(pending.id))
                {
                    var failedId:uint = pending ? pending.id : 0;
                    Log.error("Server id " + failedId + " could not be applied. Nothing was written.");
                    sendCommand(new SetPendingApplyResultCommand(false, failedId));
                    return false;
                }
                index++;
            }

            index = 0;
            while (index < items.length)
            {
                var data:ServerItemData = items[index];
                var existing:ServerItem = _items.getItem(data.id);
                var oldClientId:uint = existing ? existing.clientId : 0;
                var oldCat:String = (existing && existing.datCategory && existing.datCategory.length > 0)
                        ? existing.datCategory
                        : ThingCategory.ITEM;

                if (!_items.updateServerItemData(data))
                {
                    Log.error("Server id " + data.id + " could not be applied. Nothing was written.");
                    sendCommand(new SetPendingApplyResultCommand(false, data.id));
                    return false;
                }

                var updated:ServerItem = _items.getItem(data.id);
                if (updated && updated.clientId != oldClientId)
                {
                    var mappedCat:String = updated.datCategory ? updated.datCategory : ThingCategory.ITEM;
                    var mappedThing:ThingType = _things.getThingType(updated.clientId, mappedCat);
                    if (mappedThing)
                    {
                        updated.spriteHash = _sprites.getSpriteHash(mappedThing);
                        updated.spriteAssigned = true;
                    }
                }

                if (updated)
                    sendCommand(new SetServerItemRowCommand(buildServerItemListItem(updated)));

                var viewCat:String = (updated && updated.datCategory)
                        ? updated.datCategory
                        : (data.datCategory ? data.datCategory : ThingCategory.ITEM);
                var viewClientId:uint = updated ? updated.clientId : data.clientId;
                if (viewClientId != oldClientId || viewCat != oldCat)
                {
                    var listIds:Vector.<uint> = new Vector.<uint>();
                    if (oldClientId > 0)
                        listIds.push(oldClientId);
                    if (viewClientId > 0 && viewClientId != oldClientId)
                        listIds.push(viewClientId);
                    if (listIds.length > 0)
                        sendThingList(listIds, viewCat, true);
                }
                index++;
            }

            if (saveNow)
                saveAppliedServerItems();

            if (focusServerId > 0)
            {
                var focus:ServerItem = _items.getItem(focusServerId);
                if (focus && focus.clientId > 0)
                {
                    var focusCat:String = focus.datCategory && focus.datCategory.length > 0
                            ? focus.datCategory
                            : ThingCategory.ITEM;
                    if (_things.getThingType(focus.clientId, focusCat))
                        getThingCallback(focus.clientId, focusCat, focusServerId);
                }
            }

            sendCommand(new SetPendingApplyResultCommand(true, 0));
            return true;
        }

        private function updateServerItemCallback(data:ServerItemData, refreshClientId:uint = 0):void
        {
            if (!otbLoaded || !data)
                return;

            var existing:ServerItem = _items.getItem(data.id);
            var oldClientId:uint = existing ? existing.clientId : 0;
            var oldCat:String = (existing && existing.datCategory && existing.datCategory.length > 0)
                    ? existing.datCategory
                    : ThingCategory.ITEM;

            if (_items.updateServerItemData(data))
            {
                var updated:ServerItem = _items.getItem(data.id);
                if (updated && updated.clientId != oldClientId)
                {
                    var mappedCat:String = updated.datCategory ? updated.datCategory : ThingCategory.ITEM;
                    var mappedThing:ThingType = _things.getThingType(updated.clientId, mappedCat);
                    if (mappedThing)
                    {
                        updated.spriteHash = _sprites.getSpriteHash(mappedThing);
                        updated.spriteAssigned = true;
                    }
                }

                // Refresh the open form from the saved slot. The list row is patched
                // in place; the objects list is sent only when the look changed.
                var viewClientId:uint = (updated && updated.clientId > 0)
                        ? updated.clientId
                        : (data.clientId > 0 ? data.clientId : refreshClientId);
                var viewServerId:uint = data.id;
                var viewCat:String = (updated && updated.datCategory)
                        ? updated.datCategory
                        : (data.datCategory ? data.datCategory : ThingCategory.ITEM);

                if (updated)
                    sendCommand(new SetServerItemRowCommand(buildServerItemListItem(updated)));

                if (viewClientId != oldClientId || viewCat != oldCat)
                {
                    var listIds:Vector.<uint> = new Vector.<uint>();
                    if (oldClientId > 0)
                        listIds.push(oldClientId);
                    if (viewClientId > 0 && viewClientId != oldClientId)
                        listIds.push(viewClientId);
                    if (listIds.length == 0 && viewClientId > 0)
                        listIds.push(viewClientId);
                    if (listIds.length > 0)
                        sendThingList(listIds, viewCat, true);
                }

                if (viewClientId > 0 && _things.getThingType(viewClientId, viewCat))
                    getThingCallback(viewClientId, viewCat, viewServerId);
                else if (viewClientId > 0)
                    Log.error(Resources.getString("thingNotFound", Resources.getString(viewCat), viewClientId));

                saveAppliedServerItems();
            }
        }

        private function saveAppliedServerItems():void
        {
            if (!otbLoaded || !_items || !_items.loaded || !_items.file)
            {
                Log.error("Cannot save items.lua / items.otb: server items are not loaded.");
                return;
            }

            var itemsDir:File = _items.file.parent;
            if (!itemsDir)
            {
                Log.error("Cannot save items.lua / items.otb: items directory is missing.");
                return;
            }

            var peer:String = _items.binaryFormat || OTFormat.OTB;
            if (!_items.saveServerItemsWithBackup(itemsDir, peer))
                Log.error("Failed to save items.lua / items.otb after Apply.");
            else
                Log.info("Saved items.lua and items.otb.");
        }

        private function findSpriteCandidatesCallback(clientId:uint, maxResults:uint):void
        {
            if (!otbLoaded || maxResults == 0)
            {
                sendCommand(new SetSpriteCandidatesCommand([]));
                return;
            }

            var thing:ThingType = _things.getThingType(clientId, ThingCategory.ITEM);
            if (!thing)
            {
                sendCommand(new SetSpriteCandidatesCommand([]));
                return;
            }

            var candidates:Array = SpriteSimilarity.findCandidates(
                    thing, _things, _sprites, clientId, maxResults);
            sendCommand(new SetSpriteCandidatesCommand(candidates));
        }

        private function buildServerItemData(thing:ThingType, serverItem:ServerItem = null):ServerItemData
        {
            if (!otbLoaded || !thing || !ThingCategory.isItemFamily(thing.category))
                return ServerItemData.fromServerItem(null);

            if (!serverItem)
                serverItem = _items.getItemByLook(thing.category, thing.id);
            if (!serverItem)
                return ServerItemData.fromServerItem(null);

            var outOfSync:Boolean = !OtbSync.flagsMatch(serverItem, thing, _version ? _version.value : 0);
            var data:ServerItemData = ServerItemData.fromServerItem(serverItem, outOfSync);
            if (outOfSync)
                data.mismatchFields = OtbSync.fieldMismatches(serverItem, thing, _version.value, _sprites);

            if (serverItem.spriteHash && serverItem.spriteHash.length > 0)
            {
                var expectedHash:flash.utils.ByteArray = _sprites.getSpriteHash(thing);
                data.spriteHashMatch = bytesEqual(serverItem.spriteHash, expectedHash);
            }
            else
            {
                data.spriteHashMatch = true;
            }

            return data;
        }

        private function bytesEqual(a:flash.utils.ByteArray, b:flash.utils.ByteArray):Boolean
        {
            if (!a || !b || a.length != b.length)
                return false;
            for (var i:uint = 0; i < a.length; i++)
            {
                if (a[i] != b[i])
                    return false;
            }
            return true;
        }

        private function populateThingListItemOtb(listItem:ThingListItem, thing:ThingType, category:String):void
        {
            listItem.otbLoaded = false;
            listItem.hasOtbEntry = false;
            listItem.otbOutOfSync = false;
            listItem.serverId = 0;

            if (!otbLoaded || !ThingCategory.isItemFamily(category))
                return;

            listItem.otbLoaded = true;
            var serverItem:ServerItem = _items.getItemByLook(category, thing.id);
            if (serverItem)
            {
                listItem.serverId = serverItem.id;
                listItem.hasOtbEntry = true;
                listItem.otbOutOfSync = !OtbSync.flagsMatch(serverItem, thing, _version ? _version.value : 0);
                thing.name = serverItem.getDisplayName();
            }
        }

        private function newThingCallback(category:String, targetId:uint = 0, count:uint = 1):void
        {
            if (!ThingCategory.getCategory(category))
            {
                throw new Error(Resources.getString("invalidCategory"));
            }

            if (count < 1)
                count = 1;

            var createdIds:Vector.<uint> = new Vector.<uint>();
            var firstId:uint = 0;
            var lastId:uint = 0;
            var i:uint;
            for (i = 0; i < count; i++)
            {
                var thing:ThingType = ThingType.create(0, category, _features.frameGroups, _settings.getDefaultDuration(category));
                var result:ChangeResult = (i == 0 && targetId > 0)
                        ? _things.addThingAt(thing, category, targetId)
                        : _things.addThing(thing, category);
                if (!result.done)
                {
                    Log.error(result.message);
                    if (createdIds.length == 0)
                        return;
                    break;
                }
                // New empties stay unbound: never invent ServerID/OTB on create.
                createdIds.push(thing.id);
                if (firstId == 0)
                    firstId = thing.id;
                lastId = thing.id;
            }

            if (createdIds.length == 0)
                return;

            sendClientInfo();
            sendCommand(new SetCreatedThingIdsCommand(createdIds, category));
            getThingCallback(lastId, category);
            setSelectedThingIds(createdIds, category);

            if (createdIds.length == 1)
            {
                Log.info(Resources.getString("logAdded", toLocale(category), lastId));
            }
            else
            {
                Log.info(Resources.getString(
                        "logAddedMultiple",
                        createdIds.length,
                        toLocale(category),
                        firstId,
                        lastId));
            }
        }

        private function updateThingCallback(thingData:ThingData, replaceSprites:Boolean):void
        {
            if (!thingData)
            {
                throw new NullArgumentError("thingData");
            }

            var result:ChangeResult;
            var thing:ThingType = thingData.thing;

            if (!_things.hasThingType(thing.category, thing.id))
            {
                throw new Error(Resources.getString(
                            "thingNotFound",
                            toLocale(thing.category),
                            thing.id));
            }

            // ============================================================================
            // Update sprites

            var spritesIds:Vector.<uint> = new Vector.<uint>();
            var addedSpriteList:Array = [];
            var spriteRefsChanged:Boolean = false;
            var currentThing:ThingType = _things.getThingType(thing.id, thing.category);

            var sprites:Dictionary = new Dictionary();
            sprites = thingData.sprites;

            for (var groupType:uint = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                var frameGroup:FrameGroup = thing.getFrameGroup(groupType);
                if (!frameGroup)
                    continue;

                var currentFrameGroup:FrameGroup = currentThing.getFrameGroup(groupType);
                if (!currentFrameGroup)
                    continue;

                if (!sprites[groupType])
                    continue;
                var length:uint = sprites[groupType].length;
                for (var i:uint = 0; i < length; i++)
                {
                    var spriteData:SpriteData = sprites[groupType][i];
                    var id:uint = frameGroup.spriteIndex[i];

                    if (id == uint.MAX_VALUE)
                    {
                        if (spriteData.isEmpty())
                        {
                            frameGroup.spriteIndex[i] = 0;
                        }
                        else
                        {

                            if (replaceSprites && i < currentFrameGroup.spriteIndex.length && currentFrameGroup.spriteIndex[i] != 0)
                            {
                                result = _sprites.replaceSprite(currentFrameGroup.spriteIndex[i], spriteData.pixels);
                            }
                            else
                            {
                                result = _sprites.addSprite(spriteData.pixels);
                            }

                            if (!result.done)
                            {
                                Log.error(result.message);
                                return;
                            }

                            spriteData = result.list[0];
                            frameGroup.spriteIndex[i] = spriteData.id;
                            spritesIds[spritesIds.length] = spriteData.id;
                            addedSpriteList[addedSpriteList.length] = spriteData;
                        }
                    }
                    else
                    {
                        if (!_sprites.hasSpriteId(id))
                        {
                            Log.error(Resources.getString("spriteNotFound", id));
                            return;
                        }
                        // Check if sprite reference changed from current
                        if (i < currentFrameGroup.spriteIndex.length && currentFrameGroup.spriteIndex[i] != id)
                        {
                            spriteRefsChanged = true;
                        }
                    }
                }
            }

            // ============================================================================
            // Update thing

            result = _things.replaceThing(thing, thing.category, thing.id);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            // ============================================================================
            // Send changes

            var message:String;

            // Sprites change message
            if (spritesIds.length > 0)
            {
                message = Resources.getString(
                        replaceSprites ? "logReplaced" : "logAdded",
                        toLocale("sprite", spritesIds.length > 1),
                        spritesIds);

                Log.info(message);

                setSelectedSpriteIds(spritesIds);
            }

            // Sync flags on existing OTB only â€” never invent a ServerID for an unbound Thing.
            syncExistingOtbForThing(thing.id, thingData.category);

            // Sync XML attributes to ServerItem (from Attributes tab edits)
            if (otbLoaded && ThingCategory.isItemFamily(thingData.category) && thingData.xmlAttributes)
            {
                var serverItem:ServerItem = _items.getItemByLook(thingData.category, thing.id);
                if (serverItem)
                {
                    serverItem.setXmlAttributesFromObject(thingData.xmlAttributes);
                    _items.invalidate();
                }
            }

            // Refresh thing data (preview) when sprites changed
            if (replaceSprites || spritesIds.length > 0 || spriteRefsChanged)
            {
                getThingCallback(thingData.id, thingData.category);
            }
            else
            {
                sendCommand(new UpdateThingPropertiesCommand(thing.clone()));
            }

            sendThingList(Vector.<uint>([thingData.id]), thingData.category, true);

            message = Resources.getString(
                    "logChanged",
                    toLocale(thing.category),
                    thing.id);

            Log.info(message);
        }

        private function exportThingCallback(list:Vector.<PathHelper>,
                category:String,
                obdVersion:uint,
                clientVersion:Version,
                spriteSheetFlag:uint,
                transparentBackground:Boolean,
                jpegQuality:uint):void
        {
            if (!list || list.length == 0 || !ThingCategory.getCategory(category) || !clientVersion)
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                Log.error("Export things: invalid arguments");
                return;
            }

            var length:uint = list.length;

            // For large exports, use batched processing
            if (length > _batchSize)
            {
                exportThingsBatched(list, category, obdVersion, clientVersion, spriteSheetFlag, transparentBackground, jpegQuality);
            }
            else
            {
                exportThingsDirect(list, category, obdVersion, clientVersion, spriteSheetFlag, transparentBackground, jpegQuality);
            }
        }

        private function exportThingsDirect(list:Vector.<PathHelper>,
                category:String,
                obdVersion:uint,
                clientVersion:Version,
                spriteSheetFlag:uint,
                transparentBackground:Boolean,
                jpegQuality:uint):void
        {
            var length:uint = list.length;
            var label:String = Resources.getString("exportingObjects");
            var encoder:OBDEncoder = new OBDEncoder(_settings);
            var helper:SaveHelper = new SaveHelper();
            var backgoundColor:uint = (_features.transparency || transparentBackground) ? 0x00FF00FF : 0xFFFF00FF;
            var exportedCount:uint = 0;
            for (var i:uint = 0; i < length; i++)
            {
                try
                {
                    addFileToSaveHelper(helper, encoder, list[i], category, obdVersion, clientVersion, spriteSheetFlag, backgoundColor, jpegQuality);
                    exportedCount++;
                }
                catch (error:Error)
                {
                    Log.error("Failed to export thing " + list[i].id.toString() + ": " + error.message);
                }
            }
            if (exportedCount == 0)
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                return;
            }
            helper.addEventListener(flash.events.ProgressEvent.PROGRESS, progressHandler);
            helper.addEventListener(Event.COMPLETE, completeHandler);
            helper.save();

            function progressHandler(event:flash.events.ProgressEvent):void
            {
                sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, event.bytesLoaded, event.bytesTotal, label));
            }

            function completeHandler(event:Event):void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));

                var ids:Vector.<uint> = new Vector.<uint>(length, true);
                for (var j:uint = 0; j < length; j++)
                {
                    ids[j] = list[j].id;
                }
                var message:String = Resources.getString(
                        "logExported",
                        toLocale(category, length > 1),
                        ids);
                Log.info(message);
            }
        }

        private function exportThingsBatched(list:Vector.<PathHelper>,
                category:String,
                obdVersion:uint,
                clientVersion:Version,
                spriteSheetFlag:uint,
                transparentBackground:Boolean,
                jpegQuality:uint):void
        {
            var length:uint = list.length;
            var totalBatches:uint = Math.ceil(length / _batchSize);
            var currentBatch:uint = 0;
            var allExportedIds:Vector.<uint> = new Vector.<uint>();

            var label:String = Resources.getString("exportingObjects");
            sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, 0, length, label));

            processNextBatch();

            function processNextBatch():void
            {
                var startIdx:uint = currentBatch * _batchSize;
                var endIdx:uint = Math.min(startIdx + _batchSize, length);

                var encoder:OBDEncoder = new OBDEncoder(_settings);
                var helper:SaveHelper = new SaveHelper();
                var backgoundColor:uint = (_features.transparency || transparentBackground) ? 0x00FF00FF : 0xFFFF00FF;

                var batchExportedCount:uint = 0;
                for (var i:uint = startIdx; i < endIdx; i++)
                {
                    var pathHelper:PathHelper = list[i];
                    try
                    {
                        addFileToSaveHelper(helper, encoder, pathHelper, category, obdVersion, clientVersion, spriteSheetFlag, backgoundColor, jpegQuality);
                        allExportedIds.push(pathHelper.id);
                        batchExportedCount++;
                    }
                    catch (error:Error)
                    {
                        Log.error("Failed to export thing " + pathHelper.id.toString() + ": " + error.message);
                    }
                }

                if (batchExportedCount == 0)
                {
                    sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, endIdx, length, label));
                    currentBatch++;
                    if (currentBatch < totalBatches)
                    {
                        System.gc();
                        setTimeout(processNextBatch, 50);
                    }
                    else
                    {
                        finalizeBatchedExport();
                    }
                    return;
                }
                helper.addEventListener(Event.COMPLETE, batchCompleteHandler);
                helper.save();

                function batchCompleteHandler(event:Event):void
                {
                    sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, endIdx, length, label));

                    currentBatch++;

                    if (currentBatch < totalBatches)
                    {
                        System.gc();
                        setTimeout(processNextBatch, 50);
                    }
                    else
                    {
                        finalizeBatchedExport();
                    }
                }
            }

            function finalizeBatchedExport():void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));

                var message:String = Resources.getString(
                        "logExported",
                        toLocale(category, allExportedIds.length > 1),
                        allExportedIds);
                Log.info(message);
            }
        }

        private function replaceThingsCallback(list:Vector.<ThingData>):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            var denyIds:Dictionary = new Dictionary();
            var length:uint = list.length;
            if (length == 0)
                return;

            // ============================================================================
            // Add sprites

            var result:ChangeResult;
            var spritesIds:Vector.<uint> = new Vector.<uint>();

            result = processThingDataDataList(list, spritesIds);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            // ============================================================================
            // Replace things

            var thingsToReplace:Vector.<ThingType> = new Vector.<ThingType>();
            var thingsIds:Vector.<uint> = new Vector.<uint>();
            for (var i:uint = 0; i < length; i++)
            {
                if (!denyIds[i])
                {
                    thingsToReplace[thingsToReplace.length] = list[i].thing;
                    thingsIds[thingsIds.length] = list[i].id;
                }
            }

            if (thingsToReplace.length == 0)
                return;

            result = _things.replaceThings(thingsToReplace);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            // ============================================================================
            // Send changes

            var message:String;

            // Added sprites message
            if (spritesIds.length > 0)
            {
                sendSpriteList(Vector.<uint>([_sprites.spritesCount]));

                message = Resources.getString(
                        "logAdded",
                        toLocale("sprite", spritesIds.length > 1),
                        spritesIds);

                Log.info(message);
            }

            var category:String = list[0].thing.category;

            // Replace updates existing Things â€” do not create OTB for unbound looks.
            syncExistingOtbForThings(thingsIds, category);

            // Now send updated list to UI
            sendClientInfo();
            getThingCallback(thingsIds[0], category);
            sendThingList(thingsIds, category, true);

            message = Resources.getString(
                    "logReplaced",
                    toLocale(category, thingsIds.length > 1),
                    thingsIds);

            Log.info(message);
        }

        private function replaceThingsFromFilesCallback(list:Vector.<PathHelper>, targetCategory:String):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            var length:uint = list.length;
            if (length == 0)
                return;

            // ============================================================================
            // Load things

            var loader:ThingDataLoader = new ThingDataLoader(_settings);
            loader.addEventListener(ProgressEvent.PROGRESS, progressHandler);
            loader.addEventListener(Event.COMPLETE, completeHandler);
            loader.addEventListener(ErrorEvent.ERROR, errorHandler);
            loader.loadFiles(list);

            var label:String = Resources.getString("loading");

            function progressHandler(event:ProgressEvent):void
            {
                sendCommand(new ProgressCommand(event.id, event.loaded, event.total, label));
            }

            function completeHandler(event:Event):void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                if (!applyLoadedThingsCategory(loader.thingDataList, targetCategory))
                    return;
                replaceThingsCallback(loader.thingDataList);
            }

            function errorHandler(event:ErrorEvent):void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                Log.error(event.text);
            }
        }

        private function importThingsCallback(list:Vector.<ThingData>):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            var length:uint = list.length;
            if (length == 0)
                return;

            // For large imports, use batched processing to prevent memory crashes
            if (length > _batchSize)
            {
                importThingsBatched(list);
            }
            else
            {
                importThingsDirect(list);
            }
        }

        private function importThingsBatched(list:Vector.<ThingData>):void
        {
            var length:uint = list.length;
            var category:String = list[0].thing.category;
            var totalBatches:uint = Math.ceil(length / _batchSize);
            var currentBatch:uint = 0;
            var allAddedThingIds:Vector.<uint> = new Vector.<uint>();
            var allSpritesIds:Vector.<uint> = new Vector.<uint>();

            // Show progress
            var label:String = Resources.getString("importingObjects");
            sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, 0, length, label));

            processNextBatch();

            function processNextBatch():void
            {
                var startIdx:uint = currentBatch * _batchSize;
                var endIdx:uint = Math.min(startIdx + _batchSize, length);

                // Process sprites for this batch
                var result:ChangeResult;

                var batchList:Vector.<ThingData> = list.slice(startIdx, endIdx);
                result = processThingDataDataList(batchList, allSpritesIds);
                if (!result.done)
                {
                    Log.error(result.message);
                    sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                    return;
                }

                // Add things for this batch
                var thingsToAdd:Vector.<ThingType> = new Vector.<ThingType>();
                for (var i:uint = startIdx; i < endIdx; i++)
                {
                    thingsToAdd[thingsToAdd.length] = list[i].thing;
                }

                if (thingsToAdd.length > 0)
                {
                    result = _things.addThings(thingsToAdd);
                    if (!result.done)
                    {
                        Log.error(result.message);
                        sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                        return;
                    }

                    var addedThings:Array = result.list;
                    for (var j:uint = 0; j < addedThings.length; j++)
                    {
                        allAddedThingIds[allAddedThingIds.length] = addedThings[j].id;
                    }
                }

                // Update progress
                sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, endIdx, length, label));

                currentBatch++;

                if (currentBatch < totalBatches)
                {
                    System.gc();
                    setTimeout(processNextBatch, 50);
                }
                else
                {
                    finalizeBatchedImport();
                }
            }

            function finalizeBatchedImport():void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));

                var message:String;

                if (allSpritesIds.length > 0)
                {
                    sendSpriteList(Vector.<uint>([_sprites.spritesCount]));

                    message = Resources.getString(
                            "logAdded",
                            toLocale("sprite", allSpritesIds.length > 1),
                            allSpritesIds);

                    Log.info(message);
                }

                // Create OTB entries for imported items
                if (otbLoaded && ThingCategory.isItemFamily(category) && allAddedThingIds.length > 0 && _settings.syncOtbOnAdd)
                {
                    for each (var addedId:uint in allAddedThingIds)
                    {
                        syncOrCreateItem(addedId, category);
                    }
                }

                setSelectedThingIds(allAddedThingIds, category);

                message = Resources.getString(
                        "logAdded",
                        toLocale(category, allAddedThingIds.length > 1),
                        allAddedThingIds);

                Log.info(message);
            }
        }

        private function importThingsDirect(list:Vector.<ThingData>):void
        {
            var denyIds:Dictionary = new Dictionary();
            var length:uint = list.length;

            // ============================================================================
            // Add sprites

            var result:ChangeResult;
            var spritesIds:Vector.<uint> = new Vector.<uint>();

            result = processThingDataDataList(list, spritesIds);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            // ============================================================================
            // Add things

            var thingsToAdd:Vector.<ThingType> = new Vector.<ThingType>();
            for (var i:uint = 0; i < length; i++)
            {
                if (!denyIds[i])
                    thingsToAdd[thingsToAdd.length] = list[i].thing;
            }

            if (thingsToAdd.length == 0)
                return;

            result = _things.addThings(thingsToAdd);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            var addedThings:Array = result.list;

            // ============================================================================
            // Send changes

            var message:String;

            if (spritesIds.length > 0)
            {
                sendSpriteList(Vector.<uint>([_sprites.spritesCount]));

                message = Resources.getString(
                        "logAdded",
                        toLocale("sprite", spritesIds.length > 1),
                        spritesIds);

                Log.info(message);
            }

            var thingsIds:Vector.<uint> = new Vector.<uint>(length, true);
            for (i = 0; i < length; i++)
            {
                thingsIds[i] = addedThings[i].id;
            }

            var category:String = list[0].thing.category;

            // Sync with OTB first (before sending list to UI)
            syncItemsHelper(thingsIds, category);

            // Now send updated list to UI
            sendClientInfo();
            setSelectedThingIds(thingsIds, category);

            message = Resources.getString(
                    "logAdded",
                    toLocale(category, thingsIds.length > 1),
                    thingsIds);

            Log.info(message);
        }

        private function importThingsFromFilesCallback(list:Vector.<PathHelper>, targetCategory:String):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            var length:uint = list.length;
            if (length == 0)
                return;

            // ============================================================================
            // Load things

            var loader:ThingDataLoader = new ThingDataLoader(_settings);
            loader.addEventListener(ProgressEvent.PROGRESS, progressHandler);
            loader.addEventListener(Event.COMPLETE, completeHandler);
            loader.addEventListener(ErrorEvent.ERROR, errorHandler);
            loader.loadFiles(list);

            var label:String = Resources.getString("loading");

            function progressHandler(event:ProgressEvent):void
            {
                sendCommand(new ProgressCommand(event.id, event.loaded, event.total, label));
            }

            function completeHandler(event:Event):void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                if (!applyLoadedThingsCategory(loader.thingDataList, targetCategory))
                    return;
                importThingsCallback(loader.thingDataList);
            }

            function errorHandler(event:ErrorEvent):void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                Log.error(event.text);
            }
        }

        private function duplicateThingCallback(list:Vector.<uint>, category:String):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            if (!ThingCategory.getCategory(category))
            {
                throw new Error(Resources.getString("invalidCategory"));
            }

            var length:uint = list.length;
            if (length == 0)
                return;

            // ============================================================================
            // Duplicate things

            list.sort(Array.NUMERIC);

            // Should we deep-clone source ServerItems (preserves XML + OTB attrs)?
            var deepCloneServerItem:Boolean = otbLoaded
                    && ThingCategory.isItemFamily(category)
                    && _settings.duplicateCopiesServerItem;

            // Capture source ServerItems BEFORE addThings() is called.
            // Parallel to `list[i]`. Null entries fall back to default sync.
            var sourceServerItems:Vector.<ServerItem> = null;
            if (deepCloneServerItem)
            {
                sourceServerItems = new Vector.<ServerItem>(length, true);
                for (var i:uint = 0; i < length; i++)
                    sourceServerItems[i] = _items.getItemByLook(category, list[i]);
            }

            var thingsCopyList:Vector.<ThingType> = new Vector.<ThingType>();

            for (i = 0; i < length; i++)
            {
                var thing:ThingType = _things.getThingType(list[i], category);
                if (!thing)
                {
                    throw new Error(Resources.getString(
                                "thingNotFound",
                                Resources.getString(category),
                                list[i]));
                }
                thingsCopyList[i] = thing.clone();
            }

            var result:ChangeResult = _things.addThings(thingsCopyList);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            var addedThings:Array = result.list;

            // ============================================================================
            // Send changes

            length = addedThings.length;
            var thingIds:Vector.<uint> = new Vector.<uint>(length, true);
            for (i = 0; i < length; i++)
            {
                thingIds[i] = addedThings[i].id;
            }

            // ============================================================================
            // OTB sync
            if (deepCloneServerItem)
            {
                // Deep-clone source ServerItem (XML attrs + OTB attrs + user-edited
                // binary fields like name/tradeAs). Bumps server ID per item.
                var anyAdded:Boolean = false;
                for (i = 0; i < length; i++)
                {
                    var newClientId:uint = addedThings[i].id;
                    var srcItem:ServerItem = sourceServerItems[i];

                    if (srcItem)
                    {
                        var newServerItem:ServerItem = srcItem.clone();
                        newServerItem.id = _items.getNextAvailableServerId();
                        newServerItem.clientId = newClientId;
                        newServerItem.isCustomCreated = true;
                        _items.items.add(newServerItem);  // updates _maxId; next iter gets +1
                        anyAdded = true;
                    }
                    else
                    {
                        // No source ServerItem (rare â€” e.g. duplicating an item that was
                        // added via New Thing while syncOtbOnAdd was off). Force-create
                        // a fresh ServerItem from the new ThingType. This honors the user's
                        // explicit opt-in (`duplicateCopiesServerItem`) and bypasses the
                        // `syncOtbOnAdd` gate, which is the broader auto-sync setting.
                        var newThing:ThingType = addedThings[i] as ThingType;
                        if (newThing)
                        {
                            var freshItem:ServerItem = OtbSync.createFromThingType(
                                    newThing, _items.getNextAvailableServerId(), _version.value, _sprites);
                            _items.items.add(freshItem);
                            anyAdded = true;
                        }
                    }
                }
                if (anyAdded)
                    _items.invalidate();
            }
            else
            {
                // Setting OFF or non-ITEM/no OTB â€” legacy sync (creates fresh from DAT
                // when syncOtbOnAdd allows; no-op for non-ITEM categories).
                syncItemsHelper(thingIds, category);
            }

            thingIds.sort(Array.NUMERIC);

            // Now send updated list to UI
            sendClientInfo();
            sendCommand(new SetCreatedThingIdsCommand(thingIds, category));
            setSelectedThingIds(thingIds, category);

            var message:String = StringUtil.format(Resources.getString(
                        "logDuplicated"),
                    toLocale(category, thingIds.length > 1),
                    list);

            Log.info(message);
        }

        private function changeThingCategoryCallback(ids:Vector.<uint>, sourceCategory:String, targetCategory:String, targetIds:Vector.<uint> = null):void
        {
            try
            {
                if (!ids)
                    throw new NullArgumentError("ids");

                if (!ThingCategory.getCategory(sourceCategory) || !ThingCategory.getCategory(targetCategory))
                    throw new Error(Resources.getString("invalidCategory"));

                var length:uint = ids.length;
                if (length == 0)
                {
                    Log.error(Resources.getString("changeCategoryLogAbortedNoSelection"));
                    return;
                }

                if (sourceCategory == targetCategory)
                {
                    Log.error(Resources.getString("changeCategorySameTarget"));
                    return;
                }

                Log.info(StringUtil.format(
                        Resources.getString("changeCategoryStarting"),
                        length,
                        toLocale(sourceCategory, length > 1),
                        toLocale(targetCategory, length > 1)));

                var deepCloneServerItem:Boolean = otbLoaded
                        && targetCategory == ThingCategory.ITEM
                        && !ThingCategory.isItemFamily(sourceCategory)
                        && _settings.duplicateCopiesServerItem;

                var sourceServerItems:Vector.<ServerItem> = null;
                if (deepCloneServerItem)
                {
                    sourceServerItems = new Vector.<ServerItem>(length, true);
                    for (var i:uint = 0; i < length; i++)
                        sourceServerItems[i] = _items.getItemByLook(sourceCategory, ids[i]);
                }

                var result:ChangeResult = _things.moveThingsToCategory(ids, sourceCategory, targetCategory, targetIds);
                if (!result.done)
                {
                    Log.error(result.message);
                    return;
                }

                var addedThings:Array = result.list;
                length = addedThings.length;
                var remappedSids:Vector.<uint> = new Vector.<uint>();
                var remappedItemFamilyLooks:Boolean = false;

                if (otbLoaded && ThingCategory.isItemFamily(sourceCategory) && ThingCategory.isItemFamily(targetCategory))
                {
                    var orderedSourceIds:Vector.<uint> = ids.slice();
                    orderedSourceIds.sort(Array.NUMERIC);
                    for (i = 0; i < length; i++)
                    {
                        var destLookId:uint = addedThings[i].id;
                        var srcLookId:uint = i < orderedSourceIds.length ? orderedSourceIds[i] : ids[i];
                        var looked:Array = _items.getItemsByLook(sourceCategory, srcLookId);
                        _items.remapLook(sourceCategory, srcLookId, targetCategory, destLookId);
                        if (looked)
                        {
                            for each (var remapped:ServerItem in looked)
                            {
                                if (remapped)
                                    remappedSids.push(remapped.id);
                            }
                        }
                    }
                    remappedItemFamilyLooks = true;
                    if (remappedSids.length > 0)
                        _items.invalidate();
                }
                else if (otbLoaded && sourceCategory == ThingCategory.ITEM)
                {
                    for (i = 0; i < length; i++)
                    {
                        var oldClientId:uint = ids[i];
                        var serverItems:Array = _items.getItemsByLook(ThingCategory.ITEM, oldClientId);
                        if (serverItems && serverItems.length > 0)
                        {
                            var itemsToRemove:Array = serverItems.slice();
                            for each (var serverItem:ServerItem in itemsToRemove)
                                _items.removeItem(serverItem.id);
                        }
                    }
                    _items.invalidate();
                }

                var addedIds:Vector.<uint> = new Vector.<uint>(length, true);
                for (i = 0; i < length; i++)
                    addedIds[i] = addedThings[i].id;

                if (deepCloneServerItem)
                {
                    var anyAdded:Boolean = false;
                    for (i = 0; i < length; i++)
                    {
                        var newClientId:uint = addedThings[i].id;
                        var srcItem:ServerItem = sourceServerItems[i];

                        if (srcItem)
                        {
                            var newServerItem:ServerItem = srcItem.clone();
                            newServerItem.id = _items.items.maxId + 1;
                            newServerItem.clientId = newClientId;
                            newServerItem.isCustomCreated = true;
                            _items.items.add(newServerItem);
                            anyAdded = true;
                        }
                        // No source ServerItem: recategorize must not invent an empty OTB row.
                    }
                    if (anyAdded)
                        _items.invalidate();
                }
                else if (!remappedItemFamilyLooks)
                {
                    // Item-family leaf moves already remapped existing looks.
                    // Other recategorizes only touch OTB that already existed.
                    syncExistingOtbForThings(addedIds, targetCategory);
                }

                sendClientInfo();
                refreshListedThings(sourceCategory, 0, ids);
                if (remappedSids.length > 0)
                {
                    sendServerItemList(remappedSids, true);
                    for (i = 0; i < remappedSids.length; i++)
                        getServerItemCallback(remappedSids[i]);
                }

                var mappingParts:Array = [];
                for (i = 0; i < length; i++)
                    mappingParts.push(ids[i] + "->" + addedIds[i]);

                var message:String = StringUtil.format(
                        Resources.getString("changeCategoryDone"),
                        length,
                        toLocale(targetCategory, length > 1),
                        mappingParts.join(", "));

                Log.info(message);
                var crumb:String = ThingCategory.breadcrumb(targetCategory);
                var statusText:String = length == 1
                        ? StringUtil.format(Resources.getString("moveStayOne"), ids[0], crumb, addedIds[0])
                        : StringUtil.format(Resources.getString("moveStayMany"), length, crumb);
                sendCommand(new SetStatusTextCommand(statusText));
            }
            catch (error:Error)
            {
                Log.error(Resources.getString("changeCategoryLogError", error.message));
                if (error.getStackTrace())
                    Log.error(error.getStackTrace());
            }
        }

        private function snapshotOtbLooks(category:String, clientId:uint):Array
        {
            var snaps:Array = [];
            if (!otbLoaded || !_items)
                return snaps;
            var items:Array = _items.getItemsByLook(category, clientId);
            if (!items)
                return snaps;
            for (var i:int = 0; i < items.length; i++)
            {
                var item:ServerItem = items[i] as ServerItem;
                if (!item)
                    continue;
                snaps.push({
                    item: item,
                    id: item.id,
                    clientId: item.clientId,
                    datCategory: item.datCategory
                });
            }
            return snaps;
        }

        private function applyOtbLooks(snaps:Array, category:String, clientId:uint, remappedSids:Vector.<uint>):void
        {
            if (!snaps || !otbLoaded || !_items)
                return;
            for (var i:int = 0; i < snaps.length; i++)
            {
                var item:ServerItem = snaps[i].item as ServerItem;
                if (!item)
                    continue;
                _items.setItemLook(item, category, clientId);
                remappedSids.push(item.id);
            }
        }

        private function restoreOtbLooks(snaps:Array, remappedSids:Vector.<uint>):void
        {
            if (!snaps || !otbLoaded || !_items)
                return;
            for (var i:int = 0; i < snaps.length; i++)
            {
                var rec:Object = snaps[i];
                var item:ServerItem = rec.item as ServerItem;
                if (!item)
                    item = _items.getItem(uint(rec.id));
                if (!item)
                    continue;
                _items.setItemLook(item, String(rec.datCategory), uint(rec.clientId));
                remappedSids.push(item.id);
            }
        }

        private function finishSwapOrMove(selectCategory:String, selectId:uint, remappedSids:Vector.<uint>, logKey:String, args:Array, statusText:String = null):void
        {
            sendClientInfo();
            refreshListedThings(selectCategory, selectId);
            if (remappedSids && remappedSids.length > 0)
            {
                _items.invalidate();
                sendServerItemList(remappedSids, true);
                for (var i:uint = 0; i < remappedSids.length; i++)
                    getServerItemCallback(remappedSids[i]);
            }
            Log.info(StringUtil.format(Resources.getString(logKey), args[0], args[1], args[2], args[3]));
            if (statusText && statusText.length > 0)
                sendCommand(new SetStatusTextCommand(statusText));
        }

        /**
         * Reload the category the user is looking at and select the slot that
         * remains after a removal, matching removeThingsCallback.
         */
        private function refreshListedThings(actionCategory:String, actionId:uint, removedIds:Vector.<uint> = null):void
        {
            var category:String = (_listedCategory && _listedCategory.length > 0) ? _listedCategory : actionCategory;
            var selectId:uint = actionId;
            if (removedIds && removedIds.length > 0 && category == actionCategory)
                selectId = idAfterRemoval(category, removedIds);
            else if (category != actionCategory)
                selectId = _listedAnchorId > 0 ? _listedAnchorId : actionId;
            if (selectId == 0 && _things)
                selectId = _things.getMinId(category);
            setSelectedThingIds(Vector.<uint>([selectId]), category, true);
        }

        private function idAfterRemoval(category:String, removedIds:Vector.<uint>):uint
        {
            var sorted:Vector.<uint> = removedIds.slice();
            sorted.sort(Array.NUMERIC);
            var minRemovedId:uint = sorted[0];
            var maxRemovedId:uint = sorted[sorted.length - 1];
            var maxIdInList:uint = _things.getMaxId(category);
            if (maxRemovedId >= maxIdInList)
                return minRemovedId > 1 ? minRemovedId - 1 : 1;
            return minRemovedId;
        }

        private function swapOrMoveThingCallback(sourceCategory:String, sourceId:uint, targetCategory:String, targetId:uint):void
        {
            try
            {
                if (!clientLoaded || !_things)
                    return;
                if (!ClientVersion.isPokeMythDatSignature(_things.signature))
                {
                    Log.error(Resources.getString("swapWithIdClassicBlocked"));
                    return;
                }
                if (!ThingCategory.sameFamily(sourceCategory, targetCategory))
                {
                    Log.error(Resources.getString("swapWithIdCrossFamily"));
                    return;
                }

                var sourceSnaps:Array = snapshotOtbLooks(sourceCategory, sourceId);
                var targetSnaps:Array = snapshotOtbLooks(targetCategory, targetId);
                _otbSwapUndo = sourceSnaps.concat(targetSnaps);

                var targetBefore:ThingType = _things.getThingType(targetId, targetCategory);
                var swapped:Boolean = targetBefore != null && !targetBefore.isEmpty();

                var result:ChangeResult = _things.swapOrMoveThing(sourceCategory, sourceId, targetCategory, targetId);
                if (!result.done)
                {
                    _otbSwapUndo = null;
                    Log.error(result.message);
                    return;
                }

                var remapped:Vector.<uint> = new Vector.<uint>();
                // Retarget existing OTB rows only. Unbound Things stay unbound
                // (do not create empty ServerID / placeholder OTB entries).
                applyOtbLooks(sourceSnaps, targetCategory, targetId, remapped);
                applyOtbLooks(targetSnaps, sourceCategory, sourceId, remapped);

                // Stay on the listed category after Swap with ID.
                var swapCrumb:String = ThingCategory.breadcrumb(targetCategory);
                var swapStatus:String = swapped
                        ? StringUtil.format(Resources.getString("swapStaySwapped"), sourceId, swapCrumb, targetId)
                        : StringUtil.format(Resources.getString("swapStayMoved"), sourceId, swapCrumb, targetId);
                finishSwapOrMove(
                        sourceCategory,
                        sourceId,
                        remapped,
                        swapped ? "swapWithIdSwapped" : "swapWithIdMoved",
                        [sourceCategory, sourceId, targetCategory, targetId],
                        swapStatus);
            }
            catch (error:Error)
            {
                Log.error(error.message);
                if (error.getStackTrace())
                    Log.error(error.getStackTrace());
            }
        }


        private function swapOrMoveThingsBatchCallback(sourceCategories:Array,
                sourceIds:Vector.<uint>,
                targetCategories:Array,
                targetIds:Vector.<uint>):void
        {
            try
            {
                if (!clientLoaded || !_things)
                    return;
                if (!ClientVersion.isPokeMythDatSignature(_things.signature))
                {
                    Log.error(Resources.getString("swapWithIdClassicBlocked"));
                    return;
                }
                if (!sourceIds || sourceIds.length == 0)
                {
                    Log.error(Resources.getString("swapWithIdBatchNothing"));
                    return;
                }

                var n:int = sourceIds.length;
                var i:int;
                var preSnaps:Object = {};
                var sourceKeySet:Object = {};
                for (i = 0; i < n; i++)
                {
                    var sCat:String = String(sourceCategories[i]);
                    var tCat:String = String(targetCategories[i]);
                    var sId:uint = sourceIds[i];
                    var tId:uint = targetIds[i];
                    var sKey:String = sCat + ":" + sId;
                    var tKey:String = tCat + ":" + tId;
                    sourceKeySet[sKey] = true;
                    if (!preSnaps[sKey])
                        preSnaps[sKey] = snapshotOtbLooks(sCat, sId);
                    if (!preSnaps[tKey])
                        preSnaps[tKey] = snapshotOtbLooks(tCat, tId);
                }

                var undoSnaps:Array = [];
                for (var pk:String in preSnaps)
                {
                    var arr:Array = preSnaps[pk] as Array;
                    if (arr && arr.length > 0)
                        undoSnaps = undoSnaps.concat(arr);
                }
                _otbSwapUndo = undoSnaps;

                var result:ChangeResult = _things.swapOrMoveThingsBatch(
                        sourceCategories, sourceIds, targetCategories, targetIds);
                if (!result.done)
                {
                    _otbSwapUndo = null;
                    Log.error(result.message);
                    return;
                }

                var remapped:Vector.<uint> = new Vector.<uint>();
                for (i = 0; i < n; i++)
                {
                    sCat = String(sourceCategories[i]);
                    tCat = String(targetCategories[i]);
                    sId = sourceIds[i];
                    tId = targetIds[i];
                    sKey = sCat + ":" + sId;
                    tKey = tCat + ":" + tId;
                    applyOtbLooks(preSnaps[sKey] as Array, tCat, tId, remapped);
                    if (!sourceKeySet[tKey])
                        applyOtbLooks(preSnaps[tKey] as Array, sCat, sId, remapped);
                }

                // Stay on the listed category after a batch swap.
                var selectCat:String = String(sourceCategories[0]);
                var selectId:uint = sourceIds[0];
                finishSwapOrMove(
                        selectCat,
                        selectId,
                        remapped,
                        "swapWithIdBatchDone",
                        [n, "", "", ""],
                        StringUtil.format(Resources.getString("swapStayBatch"), n));
            }
            catch (error:Error)
            {
                Log.error(error.message);
                if (error.getStackTrace())
                    Log.error(error.getStackTrace());
            }
        }

        private function undoSwapOrMoveThingCallback():void
        {
            try
            {
                if (!clientLoaded || !_things || !_things.hasSwapOrMoveUndo)
                {
                    Log.error(Resources.getString("swapWithIdNothingToUndo"));
                    return;
                }
                var result:ChangeResult = _things.undoLastSwapOrMove();
                if (!result.done)
                {
                    Log.error(result.message);
                    return;
                }
                var remapped:Vector.<uint> = new Vector.<uint>();
                restoreOtbLooks(_otbSwapUndo, remapped);
                _otbSwapUndo = null;
                var restored:ThingType = result.list && result.list.length > 0 ? result.list[0] as ThingType : null;
                var cat:String = restored ? restored.category : ThingCategory.ITEM;
                var id:uint = restored ? restored.id : 0;
                finishSwapOrMove(cat, id, remapped, "swapWithIdUndone", [cat, id, "", ""],
                        Resources.getString("swapStayUndone"));
            }
            catch (error:Error)
            {
                Log.error(error.message);
                if (error.getStackTrace())
                    Log.error(error.getStackTrace());
            }
        }

        private function bulkUpdateThingsCallback(ids:Vector.<uint>, category:String, properties:Array):void
        {
            if (!ids)
            {
                throw new NullArgumentError("ids");
            }

            if (!ThingCategory.getCategory(category))
            {
                throw new Error(Resources.getString("invalidCategory"));
            }

            var length:uint = ids.length;
            if (length == 0 || !properties || properties.length == 0)
                return;

            // ============================================================================
            // Bulk update things

            var updatedCount:uint = 0;
            for (var i:uint = 0; i < length; i++)
            {
                var thing:ThingType = _things.getThingType(ids[i], category);
                if (!thing)
                    continue;

                // Apply each property change
                for each (var propChange:Object in properties)
                {
                    var propName:String = propChange.property;
                    var propValue:* = propChange.value;

                    switch (propName)
                    {
                        case "_bulkDuration":
                            var min:uint = propChange.minDuration;
                            var max:uint = propChange.maxDuration;
                            var groupTarget:int = propChange.hasOwnProperty("frameGroupTarget") ? propChange.frameGroupTarget : -1;
                            applyBulkDuration(thing, min, max, groupTarget);
                            break;

                        case "_bulkAnimationMode":
                            applyBulkAnimationMode(thing, propChange.animationMode);
                            break;

                        case "_bulkFrameStrategy":
                            var loopCount:int = (propChange.frameStrategy == 0) ? 0 : -1;
                            applyBulkFrameStrategy(thing, loopCount);
                            break;

                        case "_bulkClearAttributes":
                            if (ThingCategory.isItemFamily(category))
                            {
                                applyBulkClearAttributes(thing.id, category, propValue === true);
                            }
                            break;

                        case "_bulkAttributes":
                            if (ThingCategory.isItemFamily(category))
                            {
                                applyBulkAttributes(thing.id, category, propValue as Object);
                            }
                            break;

                        default:
                            if (thing.hasOwnProperty(propName))
                            {
                                thing[propName] = propValue;
                            }
                            break;
                    }
                }

                // Replace the thing with updated properties
                var result:ChangeResult = _things.replaceThing(thing, category, thing.id);
                if (result.done)
                {
                    updatedCount++;
                    // Sync ThingType flags to existing ServerItem (OTB) only.
                    syncExistingOtbForThing(ids[i], category);
                }
            }

            // ============================================================================
            // Send changes

            if (updatedCount > 0)
            {
                // Fallback: ensure OTB storage is marked changed for item-family DAT
                if (ThingCategory.isItemFamily(category) && otbLoaded)
                {
                    _items.invalidate();
                }

                sendClientInfo();
                setSelectedThingIds(ids, category, true);

                var message:String = Resources.getString(
                        "logChanged",
                        toLocale(category, updatedCount > 1),
                        ids);

                Log.info(message);
            }
        }


        private function applyBulkDuration(thing:ThingType, min:uint, max:uint, targetGroup:int):void
        {
            for (var groupType:uint = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                if (targetGroup >= 0 && groupType != targetGroup)
                    continue;

                var frameGroup:FrameGroup = thing.getFrameGroup(groupType);
                if (frameGroup && frameGroup.frames > 1)
                {
                    for (var f:uint = 0; f < frameGroup.frames; f++)
                    {
                        frameGroup.frameDurations[f] = new FrameDuration(min, max);
                    }
                }
            }
        }

        private function applyBulkAnimationMode(thing:ThingType, animationMode:int):void
        {
            for (var groupType:uint = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                var frameGroup:FrameGroup = thing.getFrameGroup(groupType);
                if (frameGroup && frameGroup.frames > 1)
                {
                    frameGroup.animationMode = animationMode;
                }
            }
        }

        private function applyBulkFrameStrategy(thing:ThingType, loopCount:int):void
        {
            for (var groupType:uint = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                var frameGroup:FrameGroup = thing.getFrameGroup(groupType);
                if (frameGroup && frameGroup.frames > 1)
                {
                    frameGroup.loopCount = loopCount;
                }
            }
        }

        private function applyBulkClearAttributes(id:uint, category:String, preserveNamePlural:Boolean):void
        {
            if (otbLoaded)
            {
                var item:ServerItem = _items.getItemByLook(category, id);
                if (item)
                {
                    var savedName:String = null;
                    var savedPlural:String = null;

                    if (preserveNamePlural)
                    {
                        savedName = item.getXmlAttribute("name") as String;
                        savedPlural = item.getXmlAttribute("plural") as String;
                    }

                    item.clearAllXmlAttributes();

                    if (savedName)
                        item.setXmlAttribute("name", savedName);
                    if (savedPlural)
                        item.setXmlAttribute("plural", savedPlural);
                }
            }
        }

        private function applyBulkAttributes(id:uint, category:String, attributes:Object):void
        {
            if (otbLoaded && attributes)
            {
                var item:ServerItem = _items.getItemByLook(category, id);
                if (item)
                {
                    for (var key:String in attributes)
                    {
                        item.setXmlAttribute(key, attributes[key]);
                    }
                }
            }
        }

        private function processThingDataDataList(list:Vector.<ThingData>, spritesIds:Vector.<uint>):ChangeResult
        {
            var result:ChangeResult;
            var length:uint = list.length;
            for (var i:uint = 0; i < length; i++)
            {
                var thingData:ThingData = list[i];
                processThingDataConversion(thingData);

                result = processThingDataSprites(thingData, spritesIds);
                if (!result.done)
                {
                    return result;
                }
            }
            return new ChangeResult(null, true);
        }

        private function syncItemsHelper(ids:Vector.<uint>, category:String):void
        {
            if (otbLoaded && ThingCategory.isItemFamily(category) && ids.length > 0)
            {
                for each (var id:uint in ids)
                {
                    syncOrCreateItem(id, category);
                }
            }
        }

        private function checkThingMatch(thing:ThingType,
                propertiesWithoutName:Vector.<ThingProperty>,
                nameSearchTerm:String,
                searchNoName:Boolean,
                searchAttribute:String,
                serverIdExact:uint = 0,
                serverIdFrom:uint = 0,
                serverIdTo:uint = 0,
                filterNoOtb:Boolean = false,
                filterOutOfSync:Boolean = false):Boolean
        {
            // Check other properties first
            for each (var otherProp:ThingProperty in propertiesWithoutName)
            {
                if (otherProp.property != null)
                {
                    if (otherProp.property == "groups")
                    {
                        if (otherProp.value != thing.frameGroups.length)
                        {
                            return false;
                        }
                    }
                    else if (thing.hasOwnProperty(otherProp.property))
                    {
                        if (otherProp.value != thing[otherProp.property])
                        {
                            return false;
                        }
                    }
                    else
                    {
                        var matchesProperty:Boolean = false;
                        var frameGroup:FrameGroup = thing.getFrameGroup(FrameGroupType.DEFAULT);
                        if (frameGroup && frameGroup.hasOwnProperty(otherProp.property))
                        {
                            if (otherProp.value == frameGroup[otherProp.property])
                            {
                                matchesProperty = true;
                            }
                        }

                        if (!matchesProperty)
                        {
                            frameGroup = thing.getFrameGroup(FrameGroupType.WALKING);
                            if (frameGroup && frameGroup.hasOwnProperty(otherProp.property))
                            {
                                if (otherProp.value == frameGroup[otherProp.property])
                                {
                                    matchesProperty = true;
                                }
                            }
                        }

                        if (!matchesProperty)
                        {
                            return false;
                        }
                    }
                }
            }

            // Get server item for name and attribute checks
            var serverItem:ServerItem = null;
            if (_items && _items.loaded)
            {
                serverItem = _items.getItemByLook(thing.category, thing.id);
            }

            // Check noName filter - find items with no name at all
            if (searchNoName)
            {
                var hasAnyName:Boolean = false;

                // Check DAT marketName
                if (thing.marketName != null && thing.marketName.length > 0)
                    hasAnyName = true;

                // Check server item name
                if (!hasAnyName && serverItem != null && serverItem.nameXml != null && serverItem.nameXml.length > 0)
                    hasAnyName = true;

                if (hasAnyName)
                    return false; // Skip items that have a name
            }

            // Check hasAttribute filter - find items that have a specific XML attribute
            if (searchAttribute != null && searchAttribute.length > 0)
            {
                if (!serverItem || !serverItem.hasXmlAttribute(searchAttribute))
                    return false; // Skip items without the attribute
            }

            // Check name search term if provided
            if (nameSearchTerm != null)
            {
                var nameMatched:Boolean = false;

                // Check DAT marketName
                if (thing.marketName != null)
                {
                    var datName:String = StringUtil.toKeyString(thing.marketName);
                    if (datName.indexOf(nameSearchTerm) != -1)
                    {
                        nameMatched = true;
                    }
                }

                // Check server item name if not matched by DAT name
                if (!nameMatched && serverItem != null && serverItem.nameXml != null)
                {
                    var serverName:String = StringUtil.toKeyString(serverItem.nameXml);
                    if (serverName.indexOf(nameSearchTerm) != -1)
                    {
                        nameMatched = true;
                    }
                }

                if (!nameMatched)
                    return false; // Skip items that don't match name search
            }

            if (serverIdExact > 0)
            {
                if (!serverItem || serverItem.id != serverIdExact)
                    return false;
            }

            if (serverIdFrom > 0)
            {
                if (!serverItem || serverItem.id < serverIdFrom)
                    return false;
            }

            if (serverIdTo > 0)
            {
                if (!serverItem || serverItem.id > serverIdTo)
                    return false;
            }

            if (filterNoOtb && serverItem != null)
                return false;

            if (filterOutOfSync)
            {
                if (!serverItem || OtbSync.flagsMatch(serverItem, thing, _version ? _version.value : 0))
                    return false;
            }

            return true;
        }

        /**
         * Unified callback for pasting thing data (properties, patterns, or attributes).
         * @param targetId The target thing ID.
         * @param category The thing category.
         * @param sourceThingType The source ThingType to copy from.
         * @param pasteType PasteDataType enum (PROPERTIES, PATTERNS, or ATTRIBUTES).
         */
        private function pasteThingDataCallback(targetId:uint, category:String, sourceThingType:ThingType, pasteType:String):void
        {
            if (!sourceThingType)
            {
                throw new NullArgumentError("sourceThingType");
            }

            if (!ThingCategory.getCategory(category))
            {
                throw new Error(Resources.getString("invalidCategory"));
            }

            var targetThing:ThingType = _things.getThingType(targetId, category);
            if (!targetThing)
                return;

            switch (pasteType)
            {
                case ThingListEvent.PASTE_PROPERTIES:
                    // Copy only properties (flags), NOT frameGroups/patterns/animation
                    targetThing.copyPropertiesFrom(sourceThingType);
                    break;
                case ThingListEvent.PASTE_PATTERNS:
                    // Copy only patterns/animation (frameGroups), NOT properties
                    targetThing.copyPatternsFrom(sourceThingType);
                    break;
                case ThingListEvent.PASTE_ATTRIBUTES:
                    if (ThingCategory.isItemFamily(category) && otbLoaded)
                    {
                        var sourceItem:ServerItem = _items.getItemByLook(sourceThingType.category, sourceThingType.id);
                        var targetItem:ServerItem = _items.getItemByLook(category, targetId);
                        if (sourceItem && targetItem)
                        {
                            // Deep copy â€” handles nested Canary-style <attribute> dictionaries
                            // without shared references between source and target.
                            targetItem.copyXmlAttributesFrom(sourceItem);
                            _items.invalidate();
                        }
                    }
                    break;
            }

            // Mark as changed
            _things.invalidate();

            // Sync existing OTB only (paste must not create a blank ServerID).
            syncExistingOtbForThing(targetId, category);

            // Notify UI
            sendClientInfo();
            getThingCallback(targetId, category);
            sendThingList(Vector.<uint>([targetId]), category, true);

            var message:String = Resources.getString(
                    "logChanged",
                    toLocale(category),
                    targetId);

            Log.info(message);
        }

        private function removeThingsCallback(list:Vector.<uint>, category:String, removeSprites:Boolean):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            if (!ThingCategory.getCategory(category))
            {
                throw new ArgumentError(Resources.getString("invalidCategory"));
            }

            var length:uint = list.length;
            if (length == 0)
                return;

            // ============================================================================
            // Remove things

            var result:ChangeResult = _things.removeThings(list, category);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            var removedThingList:Array = result.list;

            // Remove matching OTB entries for this DAT look (category + clientId)
            if (otbLoaded && ThingCategory.isItemFamily(category))
            {
                for (var j:uint = 0; j < removedThingList.length; j++)
                {
                    var clientId:uint = removedThingList[j].id;
                    var serverItems:Array = _items.getItemsByLook(category, clientId);
                    if (serverItems && serverItems.length > 0)
                    {
                        // Create copy of array since we're modifying during iteration
                        var itemsToRemove:Array = serverItems.slice();
                        for each (var serverItem:ServerItem in itemsToRemove)
                        {
                            _items.removeItem(serverItem.id);
                        }
                    }
                }
                _items.invalidate();
            }

            // Remove sprites
            var removedSpriteList:Array;

            if (removeSprites)
            {
                var sprites:Object = {};
                var id:uint;

                length = removedThingList.length;
                for (var i:uint = 0; i < length; i++)
                {
                    var spriteIndex:Vector.<uint> = removedThingList[i].spriteIndex;
                    var len:uint = spriteIndex.length;
                    for (var k:uint = 0; k < len; k++)
                    {
                        id = spriteIndex[k];
                        if (id != 0)
                        {
                            sprites[id] = id;
                        }
                    }
                }

                var spriteIds:Vector.<uint> = new Vector.<uint>();
                for each (id in sprites)
                {
                    spriteIds[spriteIds.length] = id;
                }

                result = _sprites.removeSprites(spriteIds);
                if (!result.done)
                {
                    Log.error(result.message);
                    return;
                }

                removedSpriteList = result.list;
            }

            // ============================================================================
            // Send changes

            var message:String;

            length = removedThingList.length;
            var thingIds:Vector.<uint> = new Vector.<uint>(length, true);
            for (i = 0; i < length; i++)
            {
                thingIds[i] = removedThingList[i].id;
            }

            // Select the previous item (min removed ID - 1) instead of removed items
            thingIds.sort(Array.NUMERIC);
            var minRemovedId:uint = thingIds[0];
            var maxRemovedId:uint = thingIds[thingIds.length - 1];

            // Get the max ID in the list for this category
            var maxIdInList:uint = _things.getMaxId(category);

            // If we deleted the last item(s), select the previous one
            // Otherwise, select the same position (which will be the next item after deletion)
            var selectId:uint;
            if (maxRemovedId >= maxIdInList)
            {
                // Deleted the last item(s) - select previous
                selectId = minRemovedId > 1 ? minRemovedId - 1 : 1;
            }
            else
            {
                // Not the last - select the same position (next item will be there)
                selectId = minRemovedId;
            }
            setSelectedThingIds(Vector.<uint>([selectId]), category);

            thingIds.sort(Array.NUMERIC);
            message = Resources.getString(
                    "logRemoved",
                    toLocale(category, thingIds.length > 1),
                    thingIds);

            Log.info(message);

            // Sprites changes
            if (removeSprites && spriteIds.length != 0)
            {
                spriteIds.sort(Array.NUMERIC);
                var minRemovedSprite:uint = spriteIds[0];
                var maxRemovedSprite:uint = spriteIds[spriteIds.length - 1];

                // Get the max sprite ID
                var maxSpriteInList:uint = _sprites.spritesCount;

                // If we deleted the last sprite(s), select the previous one
                // Otherwise, select the same position
                var selectSpriteId:uint;
                if (maxRemovedSprite >= maxSpriteInList)
                {
                    selectSpriteId = minRemovedSprite > 1 ? minRemovedSprite - 1 : 1;
                }
                else
                {
                    selectSpriteId = minRemovedSprite;
                }
                sendSpriteList(Vector.<uint>([selectSpriteId]));

                message = Resources.getString(
                        "logRemoved",
                        toLocale("sprite", spriteIds.length > 1),
                        spriteIds);

                Log.info(message);
            }
        }

        private function getThingListCallback(targetId:uint,
                category:String,
                pageSize:uint = 0,
                filterMode:uint = 0,
                filterIds:Vector.<uint> = null):void
        {
            if (isNullOrEmpty(category))
                throw new NullOrEmptyArgumentError("category");

            _thingListPageSize = pageSize;
            _thingListFilterMode = filterMode;
            _thingListFilterIds = filterIds;
            _listedCategory = category;
            _listedAnchorId = targetId;
            sendThingList(Vector.<uint>([targetId]), category);
        }

        private function getRefThingCallback(id:uint, category:String):void
        {
            sendRefThingData(id, category);
        }

        private function getRefThingListCallback(targetId:uint,
                category:String,
                pageSize:uint = 0,
                filterMode:uint = 0,
                filterIds:Vector.<uint> = null):void
        {
            if (isNullOrEmpty(category))
                throw new NullOrEmptyArgumentError("category");

            _refThingListFilterMode = filterMode;
            _refThingListFilterIds = filterIds;
            _refThingListPageSize = pageSize;
            _refThingListCategory = category;
            sendRefThingList(Vector.<uint>([targetId]), category);
        }

        private function migrateReplaceCallback(sourceId:uint,
                sourceCategory:String,
                destId:uint,
                destCategory:String):void
        {
            if (!referenceLoaded || !clientLoaded)
            {
                Log.error("Reference and destination must both be loaded to migrate.");
                return;
            }

            if (!ThingCategory.getCategory(sourceCategory) || !ThingCategory.getCategory(destCategory))
            {
                Log.error(Resources.getString("invalidCategory"));
                return;
            }

            var sourceThing:ThingType = _refThings.getThingType(sourceId, sourceCategory);
            if (!sourceThing)
            {
                Log.error(Resources.getString("thingNotFound", Resources.getString(sourceCategory), sourceId));
                return;
            }

            try
            {
                var result:ChangeResult = ThingMigrator.replace(
                        sourceThing, _refSprites, _things, _sprites, destCategory, destId);
                if (!result.done)
                {
                    Log.error(result.message || "Migrate replace failed.");
                    return;
                }

                syncExistingOtbForThing(destId, destCategory);
                markRefMigrated(sourceCategory, [sourceId]);
                sendClientInfo();
                setSelectedThingIds(Vector.<uint>([destId]), destCategory, true);
                Log.info("Migrated " + sourceCategory + " " + sourceId +
                        " â†’ replaced " + destCategory + " " + destId);
            }
            catch (error:Error)
            {
                Log.error("Migrate replace failed: " + error.message);
            }
        }

        private function migrateNewCallback(sourceIds:Array, sourceCategory:String, destCategory:String):void
        {
            if (!referenceLoaded || !clientLoaded)
            {
                Log.error("Reference and destination must both be loaded to migrate.");
                return;
            }

            if (!sourceIds || sourceIds.length == 0)
                return;

            if (!ThingCategory.getCategory(sourceCategory) || !ThingCategory.getCategory(destCategory))
            {
                Log.error(Resources.getString("invalidCategory"));
                return;
            }

            var total:uint = sourceIds.length;
            var added:uint = 0;
            var lastId:uint = 0;
            var createdIds:Vector.<uint> = new Vector.<uint>();
            var migratedSourceIds:Array = [];

            sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, 0, total, "Migrating..."));

            try
            {
                for (var i:uint = 0; i < total; i++)
                {
                    var sourceId:uint = uint(sourceIds[i]);
                    sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, i, total,
                            "Migrating " + sourceId + "..."));

                    var sourceThing:ThingType = _refThings.getThingType(sourceId, sourceCategory);
                    if (!sourceThing)
                        continue;

                    var result:ChangeResult = ThingMigrator.addNew(
                            sourceThing, _refSprites, _things, _sprites, destCategory);
                    if (result.done)
                    {
                        added++;
                        migratedSourceIds.push(sourceId);
                        if (result.list && result.list.length > 0)
                        {
                            var createdThing:ThingType = result.list[0] as ThingType;
                            if (createdThing)
                            {
                                lastId = createdThing.id;
                                createdIds.push(lastId);
                                syncOrCreateItem(lastId, destCategory);
                            }
                        }
                    }
                    else if (result.message)
                    {
                        Log.error(result.message);
                    }
                }
            }
            catch (error:Error)
            {
                Log.error("Migrate new failed: " + error.message);
            }

            sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));

            if (added > 0)
            {
                markRefMigrated(sourceCategory, migratedSourceIds);
                sendClientInfo();
                if (createdIds.length > 0)
                    sendCommand(new SetCreatedThingIdsCommand(createdIds, destCategory));
                if (lastId > 0)
                    setSelectedThingIds(Vector.<uint>([lastId]), destCategory, true);
                Log.info("Migrated " + added + " object(s) as new " + destCategory);
            }
        }

        private function getServerItemListCallback(targetServerId:uint, filterText:String = null, filterCategory:String = null):void
        {
            sendServerItemList(Vector.<uint>([targetServerId]), false, filterText, filterCategory);
        }

        /**
         * Returns ServerItemData for any OTB slot, including clientId 0 (no DAT thing).
         */
        private function getServerItemCallback(serverId:uint):void
        {
            if (!otbLoaded || !_items || serverId == 0)
            {
                sendCommand(new SetServerItemDataCommand(ServerItemData.fromServerItem(null)));
                return;
            }

            var serverItem:ServerItem = _items.getItem(serverId);
            if (!serverItem)
            {
                sendCommand(new SetServerItemDataCommand(ServerItemData.fromServerItem(null)));
                return;
            }

            var thing:ThingType = (serverItem.clientId > 0)
                    ? _things.getThingType(serverItem.clientId, serverItem.datCategory ? serverItem.datCategory : ThingCategory.ITEM)
                    : null;
            var outOfSync:Boolean = false;
            if (thing)
                outOfSync = !OtbSync.flagsMatch(serverItem, thing, _version ? _version.value : 0);

            var data:ServerItemData = ServerItemData.fromServerItem(serverItem, outOfSync);
            if (outOfSync && thing)
                data.mismatchFields = OtbSync.fieldMismatches(serverItem, thing, _version.value, _sprites);
            if (thing && _sprites)
            {
                try
                {
                    var hash:ByteArray = _sprites.getSpriteHash(thing);
                    data.spriteHashMatch = (serverItem.spriteHash != null && hash != null
                            && serverItem.spriteHash.length == hash.length);
                }
                catch (e:Error)
                {
                    data.spriteHashMatch = false;
                }
            }
            else
            {
                data.spriteHashMatch = false;
            }

            sendCommand(new SetServerItemDataCommand(data));
        }

        private function removeServerItemCallback(serverIds:Vector.<uint>):void
        {
            if (!otbLoaded || !serverIds || serverIds.length == 0)
                return;

            // Keep at least one item (SID 100 placeholder if emptied)
            if (_items.items.count <= serverIds.length)
            {
                Log.error("Cannot remove all server items. Keep at least one OTB entry.");
                return;
            }

            var removed:uint = _items.removeItems(serverIds);
            if (removed > 0)
            {
                Log.info("Removed " + removed + " server item(s).");
                sendClientInfo();
                var stay:uint = pickServerIdAfterRemove(serverIds);
                sendServerItemList(Vector.<uint>([stay]), true, _serverItemListFilter);
            }
        }

        /**
         * After removing SIDs, keep list focus near the deleted range:
         * prefer first remaining SID > maxRemoved, else last remaining < minRemoved, else minId.
         */
        private function pickServerIdAfterRemove(removedIds:Vector.<uint>):uint
        {
            if (!_items || !_items.items || _items.items.count == 0)
                return 100;

            var minRemoved:uint = removedIds[0];
            var maxRemoved:uint = removedIds[0];
            for each (var rid:uint in removedIds)
            {
                if (rid < minRemoved)
                    minRemoved = rid;
                if (rid > maxRemoved)
                    maxRemoved = rid;
            }

            var remaining:Array = _items.items.toArray();
            var pred:uint = 0;
            for each (var item:ServerItem in remaining)
            {
                if (item.id > maxRemoved)
                    return item.id;
                if (item.id < minRemoved)
                    pred = item.id;
            }

            if (pred > 0)
                return pred;

            return _items.items.minId;
        }

        private var _serverItemListFilter:String = "";
        private var _serverItemListCategoryFilter:String = "";

        private function buildServerItemListItem(serverItem:ServerItem):ServerItemListItem
        {
            var listItem:ServerItemListItem = new ServerItemListItem();
            listItem.serverId = serverItem.id;
            listItem.clientId = serverItem.clientId;
            listItem.name = serverItem.getDisplayName();

            var cat:String = serverItem.datCategory && serverItem.datCategory.length > 0
                    ? serverItem.datCategory
                    : ThingCategory.ITEM;
            listItem.datCategory = cat;
            var thing:ThingType = _things.getThingType(serverItem.clientId, cat);
            if (thing)
            {
                listItem.thing = thing;
                listItem.frameGroup = thing.getFrameGroup(FrameGroupType.DEFAULT);
                listItem.pixels = getBitmapPixels(thing);
                listItem.outOfSync = !OtbSync.flagsMatch(serverItem, thing, _version ? _version.value : 0);
            }

            return listItem;
        }

        private function matchesServerItemFilter(item:ServerItem, filter:String, categoryFilter:String = null):Boolean
        {
            if (categoryFilter && categoryFilter.length > 0)
            {
                var cat:String = item.datCategory && item.datCategory.length > 0 ? item.datCategory : ThingCategory.ITEM;
                if (cat != categoryFilter)
                    return false;
            }
            if (!filter || filter.length == 0)
                return true;
            var f:String = filter.toLowerCase();
            if (String(item.id).indexOf(f) != -1)
                return true;
            if (String(item.clientId).indexOf(f) != -1)
                return true;
            var display:String = item.getDisplayName();
            if (display && display.toLowerCase().indexOf(f) != -1)
                return true;
            if (item.name && item.name.toLowerCase().indexOf(f) != -1)
                return true;
            if (item.nameXml && item.nameXml.toLowerCase().indexOf(f) != -1)
                return true;
            return false;
        }

        private function sendServerItemList(selectedIds:Vector.<uint>, forceUpdate:Boolean = false, filterText:String = null, filterCategory:String = null):void
        {
            if (filterText !== null)
                _serverItemListFilter = filterText || "";
            if (filterCategory !== null)
                _serverItemListCategoryFilter = filterCategory || "";

            if (!otbLoaded || !_items || !_items.items)
            {
                sendCommand(new SetServerItemListCommand(new Vector.<uint>(), new Vector.<ServerItemListItem>(),
                        forceUpdate, -1, -1));
                return;
            }

            var allRaw:Array = _items.items.toArray();
            var allItems:Array = [];
            var filter:String = _serverItemListFilter || "";
            var catFilter:String = _serverItemListCategoryFilter || "";
            for each (var raw:ServerItem in allRaw)
            {
                if (matchesServerItemFilter(raw, filter, catFilter))
                    allItems.push(raw);
            }

            var total:uint = allItems.length;
            if (total == 0)
            {
                sendCommand(new SetServerItemListCommand(new Vector.<uint>(), new Vector.<ServerItemListItem>(),
                        forceUpdate, -1, -1));
                return;
            }

            var itemsNeeded:uint = _thingListAmount > 0 ? _thingListAmount : 100;
            var target:uint = selectedIds.length > 0 ? selectedIds[0] : (allItems[0] as ServerItem).id;

            var targetIndex:int = 0;
            for (var findIdx:int = 0; findIdx < total; findIdx++)
            {
                if ((allItems[findIdx] as ServerItem).id >= target)
                {
                    targetIndex = findIdx;
                    break;
                }
                if (findIdx == total - 1)
                    targetIndex = findIdx;
            }

            var page:Object = computeAlignedPageWindow(total, targetIndex, itemsNeeded);
            var startIndex:int = page.startIndex;
            var prevPageId:int = page.prevIndex >= 0 ? (allItems[page.prevIndex] as ServerItem).id : -1;
            var nextPageId:int = page.nextIndex >= 0 ? (allItems[page.nextIndex] as ServerItem).id : -1;

            var list:Vector.<ServerItemListItem> = new Vector.<ServerItemListItem>();
            var count:uint = 0;
            for (var i:int = startIndex; i < total && count < itemsNeeded; i++)
            {
                list.push(buildServerItemListItem(allItems[i] as ServerItem));
                count++;
            }

            if (list.length > 0 && target <= (allItems[0] as ServerItem).id)
                selectedIds = Vector.<uint>([list[0].serverId]);
            else if (target >= (allItems[total - 1] as ServerItem).id && list.length > 0)
                selectedIds = Vector.<uint>([list[list.length - 1].serverId]);

            sendCommand(new SetServerItemListCommand(selectedIds, list, forceUpdate, prevPageId, nextPageId));
        }

        /**
         * Aligns an index to a page boundary and returns prev/next page start indices.
         * Shared by OTB slot list pagination (and usable by filtered thing lists).
         */
        private function computeAlignedPageWindow(total:uint, targetIndex:int, pageSize:uint):Object
        {
            if (total == 0 || pageSize == 0)
                return { startIndex: 0, prevIndex: -1, nextIndex: -1 };

            if (targetIndex < 0)
                targetIndex = 0;
            if (targetIndex >= int(total))
                targetIndex = int(total) - 1;

            var startIndex:int = Math.floor(targetIndex / pageSize) * pageSize;
            var prevIndex:int = (startIndex - int(pageSize) >= 0) ? startIndex - int(pageSize) : -1;
            var nextIndex:int = (startIndex + int(pageSize) < int(total)) ? startIndex + int(pageSize) : -1;
            return { startIndex: startIndex, prevIndex: prevIndex, nextIndex: nextIndex };
        }

        private function findThingCallback(category:String, properties:Vector.<ThingProperty>):void
        {
            if (!ThingCategory.getCategory(category))
            {
                throw new ArgumentError(Resources.getString("invalidCategory"));
            }

            if (!properties)
            {
                throw new NullArgumentError("properties");
            }

            // Extract special search properties
            var nameSearchTerm:String = null;
            var searchNoName:Boolean = false;
            var searchAttribute:String = null;
            var serverIdExact:uint = 0;
            var serverIdFrom:uint = 0;
            var serverIdTo:uint = 0;
            var filterNoOtb:Boolean = false;
            var filterOutOfSync:Boolean = false;
            var propertiesWithoutName:Vector.<ThingProperty> = new Vector.<ThingProperty>();
            for each (var prop:ThingProperty in properties)
            {
                if (prop.property == "searchName" && prop.value != null)
                {
                    nameSearchTerm = StringUtil.toKeyString(String(prop.value));
                }
                else if (prop.property == "noName" && prop.value == true)
                {
                    searchNoName = true;
                }
                else if (prop.property == "hasAttribute" && prop.value != null)
                {
                    searchAttribute = String(prop.value);
                }
                else if (prop.property == "serverId" && prop.value != null)
                {
                    serverIdExact = uint(prop.value);
                }
                else if (prop.property == "serverIdFrom" && prop.value != null)
                {
                    serverIdFrom = uint(prop.value);
                }
                else if (prop.property == "serverIdTo" && prop.value != null)
                {
                    serverIdTo = uint(prop.value);
                }
                else if (prop.property == "noOtbEntry" && prop.value == true)
                {
                    filterNoOtb = true;
                }
                else if (prop.property == "otbOutOfSync" && prop.value == true)
                {
                    filterOutOfSync = true;
                }
                else
                {
                    propertiesWithoutName.push(prop);
                }
            }

            var hasServerFilters:Boolean = serverIdExact > 0 || serverIdFrom > 0 || serverIdTo > 0 ||
                    filterNoOtb || filterOutOfSync;

            var list:Array = [];
            var things:Array = [];
            var searchCategories:Vector.<String> = Vector.<String>([category]);
            if (category == ThingCategory.ITEM)
            {
                searchCategories = new Vector.<String>();
                searchCategories.push(ThingCategory.ITEM);
                var leaves:Vector.<String> = CategoryRegistry.itemFamilyLeafKeys(DatProfile.POKEMYTH_333);
                for (var li:uint = 0; li < leaves.length; li++)
                    searchCategories.push(leaves[li]);
            }

            var customSearch:Boolean = nameSearchTerm != null || searchNoName || searchAttribute != null || hasServerFilters;
            if (customSearch && searchCategories.length > 0)
            {
                for (var ci:uint = 0; ci < searchCategories.length; ci++)
                {
                    var searchCat:String = searchCategories[ci];
                    var minId:uint = _things.getMinId(searchCat);
                    var maxId:uint = _things.getMaxId(searchCat);
                    if (maxId < minId)
                        continue;
                    var total:uint = maxId - minId;
                    for (var id:uint = minId; id <= maxId; id++)
                    {
                        var thing:ThingType = _things.getThingType(id, searchCat);
                        if (!thing)
                            continue;
                        if (checkThingMatch(thing, propertiesWithoutName, nameSearchTerm, searchNoName, searchAttribute,
                                serverIdExact, serverIdFrom, serverIdTo, filterNoOtb, filterOutOfSync))
                            things.push(thing);
                        if (id % 100 == 0)
                            sendCommand(new ProgressCommand(ProgressBarID.FIND, id - minId, total, "Searching"));
                    }
                }
            }
            else if (searchCategories.length > 1)
            {
                for (ci = 0; ci < searchCategories.length; ci++)
                {
                    var found:Array = _things.findThingTypeByProperties(searchCategories[ci], properties);
                    if (found)
                        things = things.concat(found);
                }
            }
            else
            {
                things = _things.findThingTypeByProperties(category, properties);
            }

            var length:uint = things.length;

            for (var i:uint = 0; i < length; i++)
            {
                var listItem:ThingListItem = new ThingListItem();
                listItem.thing = things[i];
                listItem.frameGroup = things[i].getFrameGroup(FrameGroupType.DEFAULT);
                listItem.pixels = getBitmapPixels(listItem.thing);

                if (otbLoaded && ThingCategory.isItemFamily(things[i].category))
                    populateThingListItemOtb(listItem, things[i], things[i].category);

                list[i] = listItem;
            }
            sendCommand(new FindResultCommand(FindResultCommand.THINGS, list));
        }

        private function replaceSpritesCallback(sprites:Vector.<SpriteData>):void
        {
            if (!sprites)
            {
                throw new NullArgumentError("sprites");
            }

            var length:uint = sprites.length;
            if (length == 0)
                return;

            // ============================================================================
            // Replace sprites

            var result:ChangeResult = _sprites.replaceSprites(sprites);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            // ============================================================================
            // Send changes

            var spriteIds:Vector.<uint> = new Vector.<uint>(length, true);
            for (var i:uint = 0; i < length; i++)
            {
                spriteIds[i] = sprites[i].id;
            }

            setSelectedSpriteIds(spriteIds, true);

            var message:String = Resources.getString(
                    "logReplaced",
                    toLocale("sprite", sprites.length > 1),
                    spriteIds);

            Log.info(message);
        }

        private function replaceSpritesFromFilesCallback(list:Vector.<PathHelper>):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            if (list.length == 0)
                return;

            // ============================================================================
            // Load sprites

            var loader:SpriteDataLoader = new SpriteDataLoader();
            loader.addEventListener(Event.COMPLETE, completeHandler);
            loader.addEventListener(ProgressEvent.PROGRESS, progressHandler);
            loader.loadFiles(list);

            var label:String = Resources.getString("loading");

            function progressHandler(event:ProgressEvent):void
            {
                sendCommand(new ProgressCommand(event.id, event.loaded, event.total, label));
            }

            function completeHandler(event:Event):void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                replaceSpritesCallback(loader.spriteDataList);
            }
        }

        private function addSpritesCallback(sprites:Vector.<ByteArray>):void
        {
            if (!sprites)
            {
                throw new NullArgumentError("sprites");
            }

            if (sprites.length == 0)
                return;

            // ============================================================================
            // Add sprites

            var result:ChangeResult = _sprites.addSprites(sprites);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            var spriteAddedList:Array = result.list;

            // ============================================================================
            // Send changes to application

            var ids:Array = [];
            var length:uint = spriteAddedList.length;
            for (var i:uint = 0; i < length; i++)
            {
                ids[i] = spriteAddedList[i].id;
            }

            sendSpriteList(Vector.<uint>([ids[0]]));

            ids.sort(Array.NUMERIC);
            var message:String = Resources.getString(
                    "logAdded",
                    toLocale("sprite", ids.length > 1),
                    ids);

            Log.info(message);
        }

        private function importSpritesFromFilesCallback(list:Vector.<PathHelper>):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            if (list.length == 0)
                return;

            // ============================================================================
            // Load sprites

            var loader:SpriteDataLoader = new SpriteDataLoader();
            loader.addEventListener(ProgressEvent.PROGRESS, progressHandler);
            loader.addEventListener(Event.COMPLETE, completeHandler);
            loader.addEventListener(ErrorEvent.ERROR, errorHandler);
            loader.loadFiles(list);

            var label:String = Resources.getString("loading");

            function progressHandler(event:ProgressEvent):void
            {
                sendCommand(new ProgressCommand(event.id, event.loaded, event.total, label));
            }

            function completeHandler(event:Event):void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));

                var spriteDataList:Vector.<SpriteData> = loader.spriteDataList;
                var length:uint = spriteDataList.length;
                var sprites:Vector.<ByteArray> = new Vector.<ByteArray>(length, true);

                VectorUtils.sortOn(spriteDataList, "id", Array.NUMERIC | Array.DESCENDING);

                for (var i:uint = 0; i < length; i++)
                {
                    sprites[i] = spriteDataList[i].pixels;
                }

                addSpritesCallback(sprites);
            }

            function errorHandler(event:ErrorEvent):void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));
                Log.error(event.text);
            }
        }

        private function exportSpritesCallback(list:Vector.<PathHelper>,
                transparentBackground:Boolean,
                jpegQuality:uint):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            var length:uint = list.length;
            if (length == 0)
                return;

            // ============================================================================
            // Save sprites

            var label:String = Resources.getString("exportingSprites");
            var helper:SaveHelper = new SaveHelper();

            for (var i:uint = 0; i < length; i++)
            {
                var pathHelper:PathHelper = list[i];
                var file:File = new File(pathHelper.nativePath);
                var name:String = FileUtil.getName(file);
                var format:String = file.extension;

                if (ImageFormat.hasImageFormat(format) && pathHelper.id != 0)
                {
                    var bitmap:BitmapData = _sprites.getBitmap(pathHelper.id, transparentBackground);
                    if (bitmap)
                    {
                        var bytes:ByteArray = ImageCodec.encode(bitmap, format, jpegQuality);
                        helper.addFile(bytes, name, format, file);
                    }
                }
            }
            helper.addEventListener(flash.events.ProgressEvent.PROGRESS, progressHandler);
            helper.addEventListener(Event.COMPLETE, completeHandler);
            helper.save();

            function progressHandler(event:flash.events.ProgressEvent):void
            {
                sendCommand(new ProgressCommand(ProgressBarID.DEFAULT, event.bytesLoaded, event.bytesTotal, label));
            }

            function completeHandler(event:Event):void
            {
                sendCommand(new HideProgressBarCommand(ProgressBarID.DEFAULT));

                var ids:Vector.<uint> = new Vector.<uint>(length, true);
                for (var j:uint = 0; j < length; j++)
                {
                    ids[j] = list[j].id;
                }
                var message:String = Resources.getString(
                        "logExported",
                        toLocale("sprite", length > 1),
                        ids);
                Log.info(message);
            }
        }

        private function newSpriteCallback():void
        {
            if (_sprites.isFull)
            {
                Log.error(Resources.getString("spritesLimitReached"));
                return;
            }

            // ============================================================================
            // Add sprite

            var rect:Rectangle = new Rectangle(0, 0, SpriteExtent.DEFAULT_SIZE, SpriteExtent.DEFAULT_SIZE);
            var tempBitmap:BitmapData = new BitmapData(rect.width, rect.height, true, 0);
            var pixels:ByteArray = tempBitmap.getPixels(rect);
            tempBitmap.dispose();
            var result:ChangeResult = _sprites.addSprite(pixels);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            // ============================================================================
            // Send changes

            sendSpriteList(Vector.<uint>([_sprites.spritesCount]));

            var message:String = Resources.getString(
                    "logAdded",
                    Resources.getString("sprite"),
                    _sprites.spritesCount);
            Log.info(message);
        }

        private function removeSpritesCallback(list:Vector.<uint>):void
        {
            if (!list)
            {
                throw new NullArgumentError("list");
            }

            // ============================================================================
            // Removes sprites

            var result:ChangeResult = _sprites.removeSprites(list);
            if (!result.done)
            {
                Log.error(result.message);
                return;
            }

            // ============================================================================
            // Send changes

            // Select sprites
            setSelectedSpriteIds(list);

            // Send message to log
            var message:String = Resources.getString(
                    "logRemoved",
                    toLocale("sprite", list.length > 1),
                    list);

            Log.info(message);
        }

        private function getSpriteListCallback(targetId:uint, pageSize:uint = 0):void
        {
            _spriteListPageSize = pageSize;
            sendSpriteList(Vector.<uint>([targetId]));
        }

        private function needToReloadCallback(features:ClientFeatures):void
        {
            var currentOtbPath:String = _items && _items.file ? _items.file.nativePath : null;
            loadFilesInternal(_datFile ? _datFile.nativePath : null,
                    _sprFile.nativePath,
                    _version,
                    currentOtbPath,
                    features,
                    _knownAttributeKeys,
                    _dualLoadInProgress || referenceLoaded);
        }

        private function findSpritesCallback(unusedSprites:Boolean, emptySprites:Boolean):void
        {
            var finder:SpritesFinder = new SpritesFinder(_things, _sprites);
            finder.addEventListener(ProgressEvent.PROGRESS, progressHandler);
            finder.addEventListener(Event.COMPLETE, completeHandler);
            finder.start(unusedSprites, emptySprites);

            function progressHandler(event:ProgressEvent):void
            {
                sendCommand(new ProgressCommand(ProgressBarID.FIND, event.loaded, event.total));
            }

            function completeHandler(event:Event):void
            {
                sendCommand(new FindResultCommand(FindResultCommand.SPRITES, finder.foundList));
            }
        }

        private function optimizeSpritesCallback():void
        {
            try
            {
                var optimizer:SpritesOptimizer = new SpritesOptimizer(_things, _sprites);
                optimizer.addEventListener(ProgressEvent.PROGRESS, progressHandler);
                optimizer.addEventListener(Event.COMPLETE, completeHandler);
                optimizer.start();
            }
            catch (error:Error)
            {
                Log.error("Sprites Optimizer failed: " + error.message);
                if (error.getStackTrace())
                    Log.error(error.getStackTrace());
                sendCommand(new OptimizeSpritesResultCommand(0, 0, 0));
                return;
            }

            function progressHandler(event:ProgressEvent):void
            {
                sendCommand(new ProgressCommand(ProgressBarID.OPTIMIZE, event.loaded, event.total, event.label));
            }

            function completeHandler(event:Event):void
            {
                // Remove listeners to allow GC of optimizer
                optimizer.removeEventListener(ProgressEvent.PROGRESS, progressHandler);
                optimizer.removeEventListener(Event.COMPLETE, completeHandler);

                if (optimizer.removedCount > 0)
                {
                    // Sprite IDs changed - need to recalculate OTB hashes
                    if (otbLoaded)
                    {
                        reloadItemAttributesCallback(0, true);
                    }

                    sendClientInfo();
                    sendSpriteList(Vector.<uint>([0]));
                    sendThingList(Vector.<uint>([ThingTypeStorage.MIN_ITEM_ID]), ThingCategory.ITEM);
                }

                sendCommand(new OptimizeSpritesResultCommand(optimizer.removedCount, optimizer.oldCount, optimizer.newCount));

                if (optimizer.removedCount > 0)
                {
                    Log.info(Resources.getString("logOptimizedSprites", optimizer.removedCount, optimizer.oldCount, optimizer.newCount));
                }
            }
        }


        private function clientLoadComplete():void
        {
            if (!_dualLoadInProgress)
                sendCommand(new HideProgressBarCommand(ProgressBarID.METADATA));
            sendClientInfo();

            if (otbLoaded)
            {
                try
                {
                    sendServerItemList(Vector.<uint>([_items.items.minId]));
                }
                catch (serverListError:Error)
                {
                    Log.error("Failed to send server item list: " + serverListError.message, serverListError.getStackTrace());
                }
            }

            try
            {
                sendSpriteList(Vector.<uint>([0]));
            }
            catch (spriteListError:Error)
            {
                Log.error("Failed to send sprite list: " + spriteListError.message, spriteListError.getStackTrace());
            }

            Log.info(Resources.getString("loadComplete"));

            // Atomic dual mode: continue with Client 1 only after Client 2 is ready.
            if (_dualLoadInProgress && _pendingRefLoad)
            {
                Log.info("Client 2 (Destination) complete; loading Client 1 (Reference).");
                startPendingReferenceLoad();
            }
        }

        private function clientCompileComplete():void
        {
            if (_dupUndo && _dupUndo.target == DuplicateFinder.DESTINATION)
                _dupUndo = null;
            sendClientInfo();
            sendCommand(new HideProgressBarCommand(ProgressBarID.METADATA));
            Log.info(Resources.getString("compileComplete"));
        }

        public function sendClientInfo():void
        {
            var info:ClientInfo = new ClientInfo();
            info.loaded = clientLoaded;

            if (info.loaded)
            {
                info.clientVersion = _version.value;
                info.clientVersionStr = _version.valueStr;
                info.datSignature = _things.signature;
                info.minItemId = ThingTypeStorage.MIN_ITEM_ID;
                info.maxItemId = _things.itemsCount;
                info.minOutfitId = ThingTypeStorage.MIN_OUTFIT_ID;
                info.maxOutfitId = _things.outfitsCount;
                info.minNpcId = ThingTypeStorage.MIN_NPC_ID;
                info.maxNpcId = _things.npcsCount;
                info.minPokemonId = ThingTypeStorage.MIN_POKEMON_ID;
                info.maxPokemonId = _things.pokemonsCount;
                info.minPokemonAddonId = ThingTypeStorage.MIN_POKEMON_ADDON_ID;
                info.maxPokemonAddonId = _things.pokemonAddonsCount;
                info.minPokemonAbilityId = ThingTypeStorage.MIN_POKEMON_ABILITY_ID;
                info.maxPokemonAbilityId = _things.pokemonAbilitiesCount;
                info.minEffectId = ThingTypeStorage.MIN_EFFECT_ID;
                info.maxEffectId = _things.effectsCount;
                info.minMissileId = ThingTypeStorage.MIN_MISSILE_ID;
                info.maxMissileId = _things.missilesCount;
                info.sprSignature = _sprites.signature;
                info.minSpriteId = 0;
                info.maxSpriteId = _sprites.spritesCount;
                info.features = _features;
                info.changed = clientChanged;
                info.isTemporary = clientIsTemporary;
                info.otbLoaded = otbLoaded;
                info.luaSections = [];

                // Add OTB version info if loaded
                if (info.otbLoaded && _items.items)
                {
                    info.otbMajorVersion = _items.items.majorVersion;
                    info.otbMinorVersion = _items.items.minorVersion;
                    info.otbItemsCount = _items.items.count;
                    info.minServerId = _items.items.minId;
                    info.maxServerId = _items.items.maxId;
                    info.luaSections = _items.items.luaSections;
                }

                info.categoryMaxIds = _things.getCategoryMaxIds();
                info.categoryThingCounts = _things.getCategoryThingCounts();
                info.convertedFromPrevious68 = _things.convertedFromPrevious68;

                if (_datFile)
                {
                    info.loadedFileName = _datFile.name;
                }
            }

            sendCommand(new SetClientInfoCommand(info));
        }

        private function collectThingIds(storage:ThingTypeStorage,
                category:String,
                first:uint,
                last:uint,
                hideEmpty:Boolean):Vector.<uint>
        {
            var ids:Vector.<uint> = new Vector.<uint>();
            if (last < first)
                return ids;
            var span:uint = last - first + 1;
            if (span > 100000)
                span = 100000;
            var seen:uint = 0;
            for (var j:uint = first; j <= last && seen < span; j++, seen++)
            {
                var t:ThingType = storage.getThingType(j, category);
                if (!t)
                    continue;
                if (hideEmpty && t.isEmpty())
                    continue;
                ids.push(j);
            }
            return ids;
        }

        private function applyVisualIdFilter(ids:Vector.<uint>, mode:uint, filterIds:Vector.<uint>):Vector.<uint>
        {
            if (!ids || mode == 0)
                return ids;
            if (!filterIds)
                filterIds = new Vector.<uint>();

            var lookup:Object = {};
            for (var i:uint = 0; i < filterIds.length; i++)
                lookup[filterIds[i]] = true;

            var result:Vector.<uint> = new Vector.<uint>();
            if (mode == 1)
            {
                var sorted:Vector.<uint> = filterIds.concat();
                sorted.sort(Array.NUMERIC);
                var present:Object = {};
                for (i = 0; i < ids.length; i++)
                    present[ids[i]] = true;
                for (i = 0; i < sorted.length; i++)
                {
                    if (present[sorted[i]])
                        result.push(sorted[i]);
                }
                return result;
            }

            for (i = 0; i < ids.length; i++)
            {
                if (!lookup[ids[i]])
                    result.push(ids[i]);
            }
            return result;
        }

        private function sliceFilteredThingPage(filteredIds:Vector.<uint>,
                target:uint,
                itemsNeeded:uint,
                last:uint):Object
        {
            var page:Object = {
                ids: new Vector.<uint>(),
                prevPageId: -1,
                nextPageId: -1,
                selectedIds: null
            };
            var len:uint = filteredIds.length;
            if (len == 0 || itemsNeeded == 0)
                return page;

            var targetIndex:int = 0;
            if (target <= filteredIds[0])
                targetIndex = 0;
            else if (target >= filteredIds[len - 1])
                targetIndex = len - 1;
            else
            {
                for (var idx:int = 0; idx < len; idx++)
                {
                    if (filteredIds[idx] >= target)
                    {
                        targetIndex = idx;
                        break;
                    }
                }
            }
            targetIndex = int(Math.floor(targetIndex / itemsNeeded) * itemsNeeded);

            if (targetIndex - int(itemsNeeded) >= 0)
                page.prevPageId = filteredIds[targetIndex - itemsNeeded];
            if (targetIndex + int(itemsNeeded) < int(len))
                page.nextPageId = filteredIds[targetIndex + itemsNeeded];

            var count:uint = 0;
            for (var k:int = targetIndex; k < len && count < itemsNeeded; k++)
            {
                page.ids.push(filteredIds[k]);
                count++;
            }

            if (page.ids.length > 0 && target <= filteredIds[0])
                page.selectedIds = Vector.<uint>([page.ids[0]]);
            else if (target >= last && page.ids.length > 0)
                page.selectedIds = Vector.<uint>([page.ids[page.ids.length - 1]]);
            return page;
        }

        private function buildThingListItems(storage:ThingTypeStorage,
                sprites:SpriteStorage,
                category:String,
                ids:Vector.<uint>,
                includeOtb:Boolean):Vector.<ThingListItem>
        {
            var list:Vector.<ThingListItem> = new Vector.<ThingListItem>();
            if (!ids)
                return list;
            for (var i:uint = 0; i < ids.length; i++)
            {
                var thing:ThingType = storage.getThingType(ids[i], category);
                if (!thing)
                    continue;
                try
                {
                    var listItem:ThingListItem = new ThingListItem();
                    listItem.thing = thing;
                    listItem.frameGroup = thing.getFrameGroup(FrameGroupType.DEFAULT);
                    listItem.pixels = getBitmapPixels(thing, sprites);
                    if (includeOtb && otbLoaded && ThingCategory.isItemFamily(category))
                        populateThingListItemOtb(listItem, thing, category);
                    list.push(listItem);
                }
                catch (itemError:Error)
                {
                    Log.error("Thing list item failed id=" + ids[i] + " category=" + category + " " + itemError.message);
                }
            }
            return list;
        }

        private function sendThingList(selectedIds:Vector.<uint>, category:String, forceUpdate:Boolean = false):void
        {
            var started:int = getTimer();
            var traceId:uint = (selectedIds && selectedIds.length > 0) ? selectedIds[0] : 0;
            var pageSize:uint = resolveThingListPageSize();
            try
            {
                sendThingListBody(selectedIds, category, forceUpdate);
            }
            catch (error:Error)
            {
                Log.error("Worker thing list failed category=" + category + " id=" + traceId + " " + error.message);
                throw error;
            }
            finally
            {
                var elapsed:int = getTimer() - started;
                var now:int = getTimer();
                if (elapsed > 500 || now - _thingListLogAt >= 200)
                {
                    _thingListLogAt = now;
                    Log.info("Worker thing list start category=" + category + " id=" + traceId + " pageSize=" + pageSize);
                    Log.info("Worker thing list done category=" + category + " id=" + traceId + " pageSize=" + pageSize + " elapsed=" + elapsed + "ms");
                }
                if (elapsed > 2000)
                    Log.warn("Worker thing list slow category=" + category + " id=" + traceId + " elapsed=" + elapsed + "ms");
            }
        }

        private function sendThingListBody(selectedIds:Vector.<uint>, category:String, forceUpdate:Boolean = false):void
        {
            if (!_things || !_things.loaded)
            {
                throw new Error(Resources.getString("metadataNotLoaded"));
            }

            var first:uint = _things.getMinId(category);
            var last:uint = _things.getMaxId(category);
            if (last < first)
            {
                sendCommand(new SetThingListCommand(new Vector.<uint>(), new Vector.<ThingListItem>(), forceUpdate, -1, -1, int(first), int(last)));
                return;
            }

            var length:uint = selectedIds.length;

            if (length > 1)
            {
                selectedIds.sort(Array.NUMERIC | Array.DESCENDING);
                if (selectedIds[length - 1] > last)
                {
                    selectedIds = Vector.<uint>([last]);
                }
            }

            var target:uint = length == 0 ? first : selectedIds[0];
            var hideEmpty:Boolean = _settings && _settings.hideEmptyObjects;
            var itemsNeeded:uint = resolveThingListPageSize();
            var prevPageId:int = -1;
            var nextPageId:int = -1;
            var navFirstId:int = int(first);
            var navLastId:int = int(last);
            var list:Vector.<ThingListItem> = new Vector.<ThingListItem>();
            var useFiltered:Boolean = hideEmpty || _thingListFilterMode != 0;

            if (useFiltered)
            {
                var filteredIds:Vector.<uint> = collectThingIds(_things, category, first, last, hideEmpty);
                filteredIds = applyVisualIdFilter(filteredIds, _thingListFilterMode, _thingListFilterIds);
                if (filteredIds && filteredIds.length > 0)
                {
                    navFirstId = int(filteredIds[0]);
                    navLastId = int(filteredIds[filteredIds.length - 1]);
                }
                var page:Object = sliceFilteredThingPage(filteredIds, target, itemsNeeded, last);
                prevPageId = page.prevPageId;
                nextPageId = page.nextPageId;
                list = buildThingListItems(_things, _sprites, category, page.ids as Vector.<uint>, true);
                if (page.selectedIds)
                    selectedIds = page.selectedIds as Vector.<uint>;
            }
            else
            {
                var min:uint = first + Math.floor((target - first) / itemsNeeded) * itemsNeeded;

                if (min > first)
                {
                    prevPageId = min - itemsNeeded;
                    if (prevPageId < first)
                        prevPageId = first;
                }

                if (min + itemsNeeded <= last)
                    nextPageId = min + itemsNeeded;

                var pageIds:Vector.<uint> = new Vector.<uint>();
                for (var i:uint = min; i <= last && pageIds.length < itemsNeeded; i++)
                {
                    if (_things.getThingType(i, category))
                        pageIds.push(i);
                }
                list = buildThingListItems(_things, _sprites, category, pageIds, true);

                if (target >= last && list.length > 0)
                    selectedIds = Vector.<uint>([list[list.length - 1].thing.id]);
            }

            sendCommand(new SetThingListCommand(selectedIds, list, forceUpdate, prevPageId, nextPageId, navFirstId, navLastId));
        }


        private function bindMigratedHidePair():void
        {
            if (!referenceLoaded || !clientLoaded || !_refSprFile || !_sprFile)
            {
                MigratedHideStore.getInstance().unbind();
                return;
            }

            if (!_sprFile.parent)
            {
                MigratedHideStore.getInstance().unbind();
                Log.error("Migrated-hide store has no destination folder.");
                return;
            }

            try
            {
                var key:String = ClientSideFingerprint.referenceKey(_refDatFile, _refSprFile);
                MigratedHideStore.getInstance().bind(_sprFile.parent, key);
                var problem:String = MigratedHideStore.getInstance().takeLoadError();
                if (problem)
                    Log.error(problem);
            }
            catch (error:Error)
            {
                MigratedHideStore.getInstance().unbind();
                Log.error("Migrated-hide pair bind failed: " + error.message);
            }
        }

        private function markRefMigrated(category:String, ids:Array):void
        {
            if (!ids || ids.length == 0)
                return;
            if (!MigratedHideStore.getInstance().isBound)
                bindMigratedHidePair();
            var added:uint = MigratedHideStore.getInstance().markMany(category, ids);
            if (added > 0 || MigratedHideStore.getInstance().isBound)
                refreshRefThingListAfterMigrate(category, uint(ids[0]));
        }

        private function refreshRefThingListAfterMigrate(category:String, preferId:uint):void
        {
            if (!_refThings || !_refThings.loaded)
                return;
            _refThingListCategory = category;
            var target:uint = preferId;
            if (target == 0)
                target = _refThings.getMinId(category);
            try
            {
                sendRefThingList(Vector.<uint>([target]), category, true);
            }
            catch (error:Error)
            {
                Log.error("Failed to refresh reference list after migrate: " + error.message);
            }
        }

        private function applyMigratedHideFilter(ids:Vector.<uint>, category:String):Vector.<uint>
        {
            if (!ids)
                return ids;
            var store:MigratedHideStore = MigratedHideStore.getInstance();
            if (!store.isBound)
                return ids;

            if (_refShowMigrated)
            {
                var only:Vector.<uint> = new Vector.<uint>();
                for (var i:uint = 0; i < ids.length; i++)
                {
                    if (store.isMigrated(category, ids[i]))
                        only.push(ids[i]);
                }
                return only;
            }

            if (!store.hasMigratedInCategory(category))
                return ids;

            var kept:Vector.<uint> = new Vector.<uint>();
            for (i = 0; i < ids.length; i++)
            {
                if (!store.isMigrated(category, ids[i]))
                    kept.push(ids[i]);
            }
            return kept;
        }

        private function unmarkMigratedCallback(ids:Array, category:String):void
        {
            if (!MigratedHideStore.getInstance().isBound)
            {
                if (MigratedHideStore.getInstance().readOnly)
                    Log.error(Resources.getString("migratedHideUnreadable",
                            MigratedHideStore.getInstance().filePath,
                            MigratedHideStore.getInstance().loadError));
                else
                    Log.warn("No Dual pair bound for unmark migrated.");
                return;
            }
            if (!ids || ids.length == 0 || !category)
                return;
            var removed:uint = MigratedHideStore.getInstance().unmarkMany(category, ids);
            Log.info("Unmarked " + removed + " migrated " + category + " object(s).");
            refreshRefThingListAfterMigrate(category, ids.length > 0 ? uint(ids[0]) : 0);
        }

        private function detectMigratedCallback(includeRealigned:Boolean):void
        {
            if (_detector)
            {
                sendCommand(new DetectMigratedResultCommand(Resources.getString("detectMigratedBusy")));
                return;
            }

            if (!referenceLoaded || !clientLoaded)
            {
                sendCommand(new DetectMigratedResultCommand(Resources.getString("detectMigratedNeedDual")));
                return;
            }

            bindMigratedHidePair();
            var store:MigratedHideStore = MigratedHideStore.getInstance();
            if (store.readOnly)
            {
                sendCommand(new DetectMigratedResultCommand(
                        Resources.getString("migratedHideUnreadable", store.filePath, store.loadError)));
                return;
            }
            if (!store.isBound)
            {
                sendCommand(new DetectMigratedResultCommand(Resources.getString("detectMigratedNeedDual")));
                return;
            }

            _detector = new MigratedDetector(_refThings, _refSprites, _refVersion.value,
                    _things, _sprites, _version.value, store, includeRealigned);
            sendDetectMigratedProgress();
            setTimeout(detectMigratedStep, 1);
        }

        private function cancelDetectMigratedCallback():void
        {
            if (_detector)
                _detector.cancelled = true;
        }

        private function detectMigratedStep():void
        {
            if (!_detector)
                return;

            if (_detector.cancelled)
            {
                finishDetectMigrated(null);
                return;
            }

            try
            {
                _detector.step(getTimer() + DETECT_MIGRATED_STEP_MS);
            }
            catch (error:Error)
            {
                finishDetectMigrated("Detect migrated failed: " + error.message);
                return;
            }

            if (_detector.done || _detector.cancelled)
            {
                finishDetectMigrated(null);
                return;
            }

            sendDetectMigratedProgress();
            setTimeout(detectMigratedStep, 1);
        }

        private function sendDetectMigratedProgress():void
        {
            sendCommand(new ProgressCommand(ProgressBarID.DETECT_MIGRATED,
                    _detector.processed, _detector.total, _detector.progressLabel));
        }

        private function finishDetectMigrated(error:String):void
        {
            var detector:MigratedDetector = _detector;
            _detector = null;

            var store:MigratedHideStore = MigratedHideStore.getInstance();
            var added:uint = 0;
            if (detector.matchCount > 0)
            {
                if (referenceLoaded && clientLoaded && store.isBound && detector.usesSources(_refThings, _things))
                    added = detector.commit();
                else if (!error)
                    error = Resources.getString("detectMigratedSourcesChanged");
            }

            var summary:String = detector.summary(added, error);
            if (added > 0)
                Log.info(Resources.getString("detectMigratedDone", added, detector.categoryDetails()));
            else if (!error && !detector.cancelled)
                Log.info(Resources.getString("detectMigratedNone"));
            detector.dispose();

            if (added > 0)
            {
                var category:String = _refThingListCategory;
                if (!category)
                    category = ThingCategory.ITEM;
                refreshRefThingListAfterMigrate(category, 0);
            }
            sendCommand(new DetectMigratedResultCommand(summary));
        }

        private function duplicateThings(target:String):ThingTypeStorage
        {
            if (target == DuplicateFinder.REFERENCE)
                return referenceLoaded ? _refThings : null;
            return clientLoaded ? _things : null;
        }

        private function duplicateSprites(target:String):SpriteStorage
        {
            return target == DuplicateFinder.REFERENCE ? _refSprites : _sprites;
        }

        private function duplicateVersion(target:String):uint
        {
            if (target == DuplicateFinder.REFERENCE)
                return _refVersion ? _refVersion.value : 0;
            return _version ? _version.value : 0;
        }

        private function findDuplicatesCallback(target:String, category:String, spritesOnly:Boolean):void
        {
            if (_dupFinder)
            {
                sendFindDuplicatesError(target, category, Resources.getString("findDuplicatesBusy"));
                return;
            }

            var things:ThingTypeStorage = duplicateThings(target);
            if (!things)
            {
                sendFindDuplicatesError(target, category, Resources.getString("findDuplicatesNotLoaded"));
                return;
            }

            if (ThingCategory.getCategoriesForVersion(duplicateVersion(target)).indexOf(category) < 0)
            {
                sendFindDuplicatesError(target, category, Resources.getString("invalidCategory"));
                return;
            }

            _dupTarget = target;
            _dupFinder = new DuplicateFinder(things, duplicateSprites(target), category, spritesOnly);
            sendFindDuplicatesProgress();
            setTimeout(findDuplicatesStep, 1);
        }

        private function cancelFindDuplicatesCallback():void
        {
            if (_dupFinder)
                _dupFinder.cancelled = true;
        }

        private function findDuplicatesStep():void
        {
            if (!_dupFinder)
                return;

            try
            {
                _dupFinder.step(getTimer() + DETECT_MIGRATED_STEP_MS);
            }
            catch (error:Error)
            {
                finishFindDuplicates("Find duplicates failed: " + error.message);
                return;
            }

            if (_dupFinder.done || _dupFinder.cancelled)
            {
                finishFindDuplicates(null);
                return;
            }

            sendFindDuplicatesProgress();
            setTimeout(findDuplicatesStep, 1);
        }

        private function sendFindDuplicatesProgress():void
        {
            sendCommand(new ProgressCommand(ProgressBarID.FIND_DUPLICATES,
                    _dupFinder.processed, _dupFinder.total, _dupFinder.progressLabel));
        }

        private function sendFindDuplicatesError(target:String, category:String, message:String):void
        {
            sendCommand(new FindDuplicatesResultCommand({ target: target, category: category, error: message, groups: [] }));
        }

        private function finishFindDuplicates(error:String):void
        {
            var finder:DuplicateFinder = _dupFinder;
            var target:String = _dupTarget;
            _dupFinder = null;

            var category:String = finder.category;
            var itemFamily:Boolean = ThingCategory.isItemFamily(category);
            var repoint:Boolean = itemFamily && target == DuplicateFinder.DESTINATION && otbLoaded;
            var result:Object = {
                target: target,
                category: category,
                spritesOnly: finder.spritesOnly,
                itemFamily: itemFamily,
                otbNote: itemFamily && !repoint ? Resources.getString(target == DuplicateFinder.REFERENCE
                        ? "findDuplicatesNoOtbReference" : "findDuplicatesNoOtb") : null,
                scanned: finder.scanned,
                skippedEmpty: finder.skippedEmpty,
                cancelled: finder.cancelled,
                error: error,
                groups: []
            };

            var things:ThingTypeStorage = duplicateThings(target);
            if (!error && !finder.cancelled)
            {
                if (!things || !finder.usesSource(things))
                {
                    result.error = Resources.getString("findDuplicatesSourcesChanged");
                }
                else
                {
                    var groups:Array = finder.groups();
                    if (repoint)
                    {
                        var rows:Object = otbRowsByClientId(category);
                        for (var g:uint = 0; g < groups.length; g++)
                        {
                            var count:uint = 0;
                            for each (var id:uint in groups[g].ids)
                                count += uint(rows[id]);
                            groups[g].otbRows = count;
                        }
                    }
                    result.groups = groups;
                }
            }

            finder.dispose();
            sendCommand(new FindDuplicatesResultCommand(result));
        }

        private static function otbLookCategory(item:ServerItem):String
        {
            return item.datCategory && item.datCategory.length > 0 ? item.datCategory : ThingCategory.ITEM;
        }

        private function otbRowsByClientId(category:String):Object
        {
            var rows:Object = {};
            _items.items.forEachItem(function(item:ServerItem):void
            {
                if (otbLookCategory(item) == category)
                    rows[item.clientId] = uint(rows[item.clientId]) + 1;
            });
            return rows;
        }

        /**
         * Blanks the ticked duplicates after checking that every kept and blanked object still
         * has the key found by the scan. Chained groups (a sprites-only group whose blanked id
         * is the kept id of a strict group) resolve to the lowest kept id.
         */
        private function applyDuplicatesCallback(target:String, category:String, groups:Array):void
        {
            var result:Object = { target: target, category: category, summary: "", mapping: "", canUndo: false };
            var things:ThingTypeStorage = duplicateThings(target);
            if (_dupFinder || _detector || !things || !groups)
            {
                result.summary = Resources.getString(_dupFinder || _detector ? "findDuplicatesBusy" : "findDuplicatesNotLoaded");
                sendCommand(new DuplicatesAppliedCommand(result));
                return;
            }

            var keptOf:Object = {};
            var modeOf:Object = {};
            var ids:Vector.<uint> = new Vector.<uint>();
            var skipped:uint = 0;
            var cache:SpriteHashCache = new SpriteHashCache(duplicateSprites(target));
            try
            {
                for (var g:uint = 0; g < groups.length; g++)
                {
                    var group:Object = groups[g];
                    var mode:String = String(group.mode);
                    var key:String = String(group.key);
                    var kept:uint = uint(group.kept);
                    var list:Array = group.ids as Array;
                    if (!list)
                        continue;
                    if (DuplicateFinder.keyFor(things.getThingType(kept, category), mode, cache) != key)
                    {
                        skipped += list.length;
                        continue;
                    }
                    for (var n:uint = 0; n < list.length; n++)
                    {
                        var id:uint = uint(list[n]);
                        if (id <= kept || keptOf[id] !== undefined
                                || DuplicateFinder.keyFor(things.getThingType(id, category), mode, cache) != key)
                        {
                            skipped++;
                            continue;
                        }
                        keptOf[id] = kept;
                        modeOf[id] = mode;
                        ids.push(id);
                    }
                }
            }
            finally
            {
                cache.dispose();
            }

            if (ids.length == 0)
            {
                result.summary = Resources.getString("findDuplicatesNothingApplied", skipped);
                sendCommand(new DuplicatesAppliedCommand(result));
                return;
            }

            ids.sort(Array.NUMERIC);
            var finalOf:Object = {};
            var i:uint;
            for (i = 0; i < ids.length; i++)
            {
                var to:uint = uint(keptOf[ids[i]]);
                while (keptOf[to] !== undefined)
                    to = uint(keptOf[to]);
                finalOf[ids[i]] = to;
            }

            var change:ChangeResult = things.blankThings(ids, category);
            if (!change.done)
            {
                result.summary = change.message;
                sendCommand(new DuplicatesAppliedCommand(result));
                return;
            }

            var entries:Array = [];
            var lines:Array = [];
            for (i = 0; i < ids.length; i++)
            {
                entries.push({ id: ids[i], original: change.list[i], blank: things.getThingType(ids[i], category) });
                lines.push(category + ":" + ids[i] + " -> " + category + ":" + finalOf[ids[i]]
                        + (modeOf[ids[i]] == DuplicateFinder.SPRITES ? " (" + Resources.getString("findDuplicatesSpritesTag") + ")" : ""));
            }

            var notes:Array = [];
            var otbSnaps:Array = [];
            var remapped:Vector.<uint> = new Vector.<uint>();
            if (target == DuplicateFinder.DESTINATION && ThingCategory.isItemFamily(category))
            {
                if (otbLoaded)
                {
                    _items.items.forEachItem(function(item:ServerItem):void
                    {
                        if (otbLookCategory(item) == category && finalOf[item.clientId] !== undefined)
                            otbSnaps.push({ item: item, id: item.id, clientId: item.clientId,
                                    datCategory: item.datCategory, newClientId: uint(finalOf[item.clientId]) });
                    });
                    for (i = 0; i < otbSnaps.length; i++)
                    {
                        _items.setItemLook(otbSnaps[i].item, category, otbSnaps[i].newClientId);
                        remapped.push(otbSnaps[i].id);
                    }
                    notes.push(Resources.getString("findDuplicatesOtbRepointed", otbSnaps.length));
                }
                else
                {
                    notes.push(Resources.getString("findDuplicatesNoOtb"));
                }
            }

            var markRecords:Array = [];
            var markKey:String = null;
            if (target == DuplicateFinder.REFERENCE)
            {
                var store:MigratedHideStore = MigratedHideStore.getInstance();
                if (!store.isBound)
                    bindMigratedHidePair();
                if (store.isBound)
                {
                    var moves:Array = [];
                    for (i = 0; i < ids.length; i++)
                        moves.push({ from: ids[i], to: finalOf[ids[i]] });
                    markRecords = store.transferMarks(category, moves);
                    markKey = store.pairKey;
                    notes.push(Resources.getString("findDuplicatesMarksMoved", markRecords.length));
                }
                else
                {
                    notes.push(Resources.getString("findDuplicatesMarksUnavailable"));
                }
                notes.push(Resources.getString("findDuplicatesReferenceInMemory"));
            }

            _dupUndo = {
                target: target,
                things: things,
                items: _items,
                category: category,
                entries: entries,
                otb: otbSnaps,
                marks: markRecords,
                markKey: markKey
            };

            refreshAfterDuplicates(target, category, uint(finalOf[ids[0]]), remapped);
            Log.info(Resources.getString("findDuplicatesApplied", ids.length, category));

            result.summary = [Resources.getString("findDuplicatesAppliedSummary", ids.length, skipped)].concat(notes).join("\n");
            result.mapping = lines.join("\n");
            result.canUndo = true;
            sendCommand(new DuplicatesAppliedCommand(result));
        }

        private function undoDuplicatesCallback():void
        {
            var rec:Object = _dupUndo;
            _dupUndo = null;
            var result:Object = { target: rec ? rec.target : "", category: rec ? rec.category : "", summary: "", mapping: "", canUndo: false, undone: true };
            if (!rec || duplicateThings(rec.target) !== rec.things)
            {
                result.summary = Resources.getString("findDuplicatesUndoUnavailable");
                sendCommand(new DuplicatesAppliedCommand(result));
                return;
            }

            var things:ThingTypeStorage = rec.things;
            var category:String = rec.category;
            var restore:Vector.<ThingType> = new Vector.<ThingType>();
            var skipped:uint = 0;
            var i:uint;
            for (i = 0; i < rec.entries.length; i++)
            {
                var entry:Object = rec.entries[i];
                if (things.getThingType(entry.id, category) === entry.blank)
                    restore.push(entry.original);
                else
                    skipped++;
            }

            if (restore.length > 0)
            {
                var change:ChangeResult = things.replaceThings(restore);
                if (!change.done)
                {
                    result.summary = change.message;
                    sendCommand(new DuplicatesAppliedCommand(result));
                    return;
                }
            }

            var notes:Array = [];
            var remapped:Vector.<uint> = new Vector.<uint>();
            if (rec.otb.length > 0)
            {
                var otbSkipped:uint = 0;
                for (i = 0; i < rec.otb.length; i++)
                {
                    var snap:Object = rec.otb[i];
                    var item:ServerItem = snap.item as ServerItem;
                    if (rec.items === _items && otbLoaded && _items.items.getItemById(snap.id) === item
                            && item.clientId == snap.newClientId && otbLookCategory(item) == category)
                    {
                        _items.setItemLook(item, snap.datCategory, snap.clientId);
                        remapped.push(item.id);
                    }
                    else
                    {
                        otbSkipped++;
                    }
                }
                notes.push(Resources.getString("findDuplicatesOtbRestored", remapped.length, otbSkipped));
            }

            if (rec.marks.length > 0)
            {
                var store:MigratedHideStore = MigratedHideStore.getInstance();
                if (store.isBound && store.pairKey == rec.markKey)
                {
                    store.restoreTransfers(category, rec.marks);
                    notes.push(Resources.getString("findDuplicatesMarksRestored", rec.marks.length));
                }
                else
                {
                    notes.push(Resources.getString("findDuplicatesMarksNotRestored"));
                }
            }

            refreshAfterDuplicates(rec.target, category, rec.entries[0].id, remapped);
            Log.info(Resources.getString("findDuplicatesUndone", restore.length, category));
            result.summary = [Resources.getString("findDuplicatesUndoSummary", restore.length, skipped)].concat(notes).join("\n");
            sendCommand(new DuplicatesAppliedCommand(result));
        }

        private function refreshAfterDuplicates(target:String, category:String, selectId:uint, remapped:Vector.<uint>):void
        {
            if (target == DuplicateFinder.REFERENCE)
            {
                refreshRefThingListAfterMigrate(category, selectId);
                return;
            }

            sendClientInfo();
            setSelectedThingIds(Vector.<uint>([selectId]), category, true);
            if (remapped.length > 0)
            {
                _items.invalidate();
                sendServerItemList(remapped, true);
            }
        }

        /**
         * Writes the Dual reference DAT in its own format (SPR is never touched). The
         * migrated-hides marks of the old reference fingerprint are copied to the new one
         * before the DAT is replaced, and the old pair is removed once the new DAT is in place.
         */
        private function saveReferenceCallback():void
        {
            if (!referenceLoaded || !_refDatFile)
            {
                sendCommand(new SaveReferenceResultCommand(false, Resources.getString("saveReferenceNotLoaded")));
                return;
            }
            if (_refSprites.changed)
            {
                sendCommand(new SaveReferenceResultCommand(false, Resources.getString("saveReferenceSpritesChanged")));
                return;
            }
            if (!_refThings.changed)
            {
                sendCommand(new SaveReferenceResultCommand(false, Resources.getString("saveReferenceNoChanges")));
                return;
            }

            var store:MigratedHideStore = MigratedHideStore.getInstance();
            bindMigratedHidePair();
            if (store.readOnly)
            {
                sendCommand(new SaveReferenceResultCommand(false,
                        Resources.getString("saveReferenceStoreUnreadable", store.filePath, store.loadError)));
                return;
            }

            var oldKey:String = store.isBound ? store.pairKey : null;
            var newKey:String = null;
            var error:String = _refThings.saveInOriginalFormat(function(tmpFile:File):Boolean
            {
                if (!oldKey)
                    return true;
                newKey = ClientSideFingerprint.referenceKey(tmpFile, _refSprFile);
                return store.copyPair(oldKey, newKey);
            });

            if (error)
            {
                if (newKey && newKey != oldKey)
                    store.removePair(newKey);
                Log.error(error);
                sendCommand(new SaveReferenceResultCommand(false, error));
                return;
            }

            var marksNote:String = "";
            if (oldKey)
            {
                var savedKey:String = ClientSideFingerprint.referenceKey(_refDatFile, _refSprFile);
                if (savedKey != oldKey)
                {
                    if (savedKey != newKey && store.copyPair(newKey, savedKey))
                        store.removePair(newKey);
                    store.removePair(oldKey);
                }
                bindMigratedHidePair();
                marksNote = Resources.getString(store.pairKey == savedKey ? "saveReferenceMarksKept" : "saveReferenceMarksProblem");
            }

            if (_dupUndo && _dupUndo.target == DuplicateFinder.REFERENCE)
                _dupUndo = null;

            sendRefClientInfo();
            refreshRefThingListAfterMigrate(_refThingListCategory ? _refThingListCategory : ThingCategory.ITEM, 0);
            var message:String = Resources.getString("saveReferenceDone", _refDatFile.nativePath) + (marksNote ? "\n" + marksNote : "");
            Log.info(message);
            sendCommand(new SaveReferenceResultCommand(true, message));
        }

        private function clearMigratedCallback():void
        {
            if (!MigratedHideStore.getInstance().isBound)
            {
                if (MigratedHideStore.getInstance().readOnly)
                    Log.error(Resources.getString("migratedHideUnreadable",
                            MigratedHideStore.getInstance().filePath,
                            MigratedHideStore.getInstance().loadError));
                else
                    Log.warn("No Dual pair bound for clear migrated.");
                return;
            }
            var cleared:uint = MigratedHideStore.getInstance().clearCurrentPair();
            Log.info("Cleared " + cleared + " migrated hide(s) for current Dual pair.");
            var cat:String = _refThingListCategory;
            if (!cat)
                cat = ThingCategory.ITEM;
            refreshRefThingListAfterMigrate(cat, 0);
        }

        private function setRefShowMigratedCallback(show:Boolean):void
        {
            _refShowMigrated = show;
            var cat:String = _refThingListCategory;
            if (!cat)
                cat = ThingCategory.ITEM;
            refreshRefThingListAfterMigrate(cat, 0);
        }

        private function sendRefThingList(selectedIds:Vector.<uint>, category:String, forceUpdate:Boolean = false):void
        {
            if (!_refThings || !_refThings.loaded)
            {
                throw new Error(Resources.getString("metadataNotLoaded"));
            }

            var first:uint = _refThings.getMinId(category);
            var last:uint = _refThings.getMaxId(category);
            if (last < first)
            {
                sendCommand(new SetRefThingListCommand(new Vector.<uint>(), new Vector.<ThingListItem>(), forceUpdate, -1, -1, int(first), int(last)));
                return;
            }
            var length:uint = selectedIds.length;

            if (length > 1)
            {
                selectedIds.sort(Array.NUMERIC | Array.DESCENDING);
                if (selectedIds[length - 1] > last)
                    selectedIds = Vector.<uint>([last]);
            }

            var target:uint = length == 0 ? first : selectedIds[0];
            var hideEmpty:Boolean = _settings && _settings.hideEmptyObjects;
            var itemsNeeded:uint = resolveRefThingListPageSize();
            var prevPageId:int = -1;
            var nextPageId:int = -1;
            var navFirstId:int = int(first);
            var navLastId:int = int(last);
            var list:Vector.<ThingListItem> = new Vector.<ThingListItem>();
            var store:MigratedHideStore = MigratedHideStore.getInstance();
            var migratedFilterActive:Boolean = store.isBound && (store.hasMigratedInCategory(category) || _refShowMigrated);
            var useFiltered:Boolean = hideEmpty || _refThingListFilterMode != 0 || migratedFilterActive;

            if (useFiltered)
            {
                var filteredIds:Vector.<uint> = collectThingIds(_refThings, category, first, last, hideEmpty);
                filteredIds = applyVisualIdFilter(filteredIds, _refThingListFilterMode, _refThingListFilterIds);
                filteredIds = applyMigratedHideFilter(filteredIds, category);
                if (filteredIds && filteredIds.length > 0)
                {
                    navFirstId = int(filteredIds[0]);
                    navLastId = int(filteredIds[filteredIds.length - 1]);
                }
                var page:Object = sliceFilteredThingPage(filteredIds, target, itemsNeeded, last);
                prevPageId = page.prevPageId;
                nextPageId = page.nextPageId;
                list = buildThingListItems(_refThings, _refSprites, category, page.ids as Vector.<uint>, false);
                if (page.selectedIds)
                    selectedIds = page.selectedIds as Vector.<uint>;
            }
            else
            {
                var min:uint = first + Math.floor((target - first) / itemsNeeded) * itemsNeeded;
                if (min > first)
                {
                    prevPageId = min - itemsNeeded;
                    if (prevPageId < first)
                        prevPageId = first;
                }
                if (min + itemsNeeded <= last)
                    nextPageId = min + itemsNeeded;

                var pageIds:Vector.<uint> = new Vector.<uint>();
                for (var i:uint = min; i <= last && pageIds.length < itemsNeeded; i++)
                {
                    if (_refThings.getThingType(i, category))
                        pageIds.push(i);
                }
                list = buildThingListItems(_refThings, _refSprites, category, pageIds, false);

                if (target >= last && list.length > 0)
                    selectedIds = Vector.<uint>([list[list.length - 1].thing.id]);
            }

            sendCommand(new SetRefThingListCommand(selectedIds, list, forceUpdate, prevPageId, nextPageId, navFirstId, navLastId));
        }

        private function sendThingData(id:uint, category:String, serverId:uint = 0):void
        {
            var thingData:ThingData = getThingData(id, category, OBDVersions.OBD_VERSION_3, ClientVersion.CURRENT, serverId);
            if (thingData)
                sendCommand(new SetThingDataCommand(thingData));
        }

        private function sendRefThingData(id:uint, category:String):void
        {
            var thingData:ThingData = getThingDataFrom(_refThings, _refSprites, id, category,
                    OBDVersions.OBD_VERSION_3, ClientVersion.CURRENT, false);
            if (thingData)
                sendCommand(new SetRefThingDataCommand(thingData));
        }

        private function sendRefClientInfo():void
        {
            var info:ClientInfo = new ClientInfo();
            info.loaded = referenceLoaded;

            if (info.loaded)
            {
                info.clientVersion = _refVersion.value;
                info.clientVersionStr = _refVersion.valueStr;
                info.datSignature = _refThings.signature;
                info.minItemId = ThingTypeStorage.MIN_ITEM_ID;
                info.maxItemId = _refThings.itemsCount;
                info.minOutfitId = ThingTypeStorage.MIN_OUTFIT_ID;
                info.maxOutfitId = _refThings.outfitsCount;
                info.minNpcId = ThingTypeStorage.MIN_NPC_ID;
                info.maxNpcId = _refThings.npcsCount;
                info.minPokemonId = ThingTypeStorage.MIN_POKEMON_ID;
                info.maxPokemonId = _refThings.pokemonsCount;
                info.minPokemonAddonId = ThingTypeStorage.MIN_POKEMON_ADDON_ID;
                info.maxPokemonAddonId = _refThings.pokemonAddonsCount;
                info.minPokemonAbilityId = ThingTypeStorage.MIN_POKEMON_ABILITY_ID;
                info.maxPokemonAbilityId = _refThings.pokemonAbilitiesCount;
                info.minEffectId = ThingTypeStorage.MIN_EFFECT_ID;
                info.maxEffectId = _refThings.effectsCount;
                info.minMissileId = ThingTypeStorage.MIN_MISSILE_ID;
                info.maxMissileId = _refThings.missilesCount;
                info.sprSignature = _refSprites.signature;
                info.minSpriteId = 0;
                info.maxSpriteId = _refSprites.spritesCount;
                info.features = _refFeatures;
                info.changed = false;
                info.isTemporary = false;
                info.otbLoaded = false;
                info.spriteSize = SpriteExtent.DEFAULT_SIZE;
                info.spriteDataSize = SpriteExtent.DEFAULT_DATA_SIZE;
                info.categoryMaxIds = _refThings.getCategoryMaxIds();
                if (_refDatFile)
                    info.loadedFileName = _refDatFile.name;
                else if (_refSprFile)
                    info.loadedFileName = _refSprFile.name;
            }

            sendCommand(new SetRefClientInfoCommand(info));
        }

        private function sendSpriteList(selectedIds:Vector.<uint>, forceUpdate:Boolean = false):void
        {
            if (!selectedIds)
            {
                throw new NullArgumentError("selectedIds");
            }

            if (!_sprites || !_sprites.loaded)
            {
                throw new Error(Resources.getString("spritesNotLoaded"));
            }

            var length:uint = selectedIds.length;
            if (length > 1)
            {
                selectedIds.sort(Array.NUMERIC | Array.DESCENDING);
                if (selectedIds[length - 1] > _sprites.spritesCount)
                {
                    selectedIds = Vector.<uint>([_sprites.spritesCount]);
                }
            }

            var pageAmount:uint = resolveSpriteListPageSize();
            var target:uint = length == 0 ? 0 : selectedIds[0];
            var first:uint = 0;
            var last:uint = _sprites.spritesCount;
            if (pageAmount < 1)
                pageAmount = 1;
            var min:uint = first + uint(Math.floor((target - first) / pageAmount) * pageAmount);
            var max:uint = Math.min(min + (pageAmount - 1), last);
            var list:Vector.<SpriteData> = new Vector.<SpriteData>();

            for (var i:uint = min; i <= max; i++)
            {
                var pixels:ByteArray = _sprites.getPixels(i);
                if (!pixels)
                {
                    Log.error(Resources.getString("spriteNotFound", i));
                    pixels = _sprites.alertSprite ? _sprites.alertSprite.getPixels() : null;
                    if (!pixels)
                        continue;
                }

                var spriteData:SpriteData = new SpriteData();
                spriteData.id = i;
                spriteData.pixels = pixels;
                list.push(spriteData);
            }

            sendCommand(new SetSpriteListCommand(selectedIds, list, forceUpdate));
        }

        private function getBitmapPixels(thing:ThingType, sprites:SpriteStorage = null):ByteArray
        {
            if (!sprites)
                sprites = _sprites;

            var size:uint = SpriteExtent.DEFAULT_SIZE;
            var frameGroup:FrameGroup = thing.getFrameGroup(FrameGroupType.DEFAULT);
            if (!frameGroup)
                return null;

            var width:uint = frameGroup.width;
            var height:uint = frameGroup.height;
            if (frameGroup.frames < 1 || width < 1 || height < 1 || width > 8 || height > 8)
                return null;
            var layers:uint = frameGroup.layers;
            var bitmapWidth:uint = width * size;
            var bitmapHeight:uint = height * size;
            var requiredSize:uint = Math.max(bitmapWidth, bitmapHeight);
            var x:uint;

            // Reuse static buffer if possible, otherwise create/resize
            if (_renderBuffer == null || _renderBufferSize < requiredSize)
            {
                if (_renderBuffer)
                {
                    _renderBuffer.dispose();
                }
                _renderBufferSize = Math.max(requiredSize, 96); // Min 96 to cover most cases
                // Transparent plate. List, grid, and find thumbnails composite on top of the cell.
                _renderBuffer = new BitmapData(_renderBufferSize, _renderBufferSize, true, 0x00000000);
            }

            // Clear only the region we need
            var renderRect:Rectangle = new Rectangle(0, 0, bitmapWidth, bitmapHeight);
            _renderBuffer.fillRect(renderRect, 0x00000000);

            if (ThingCategory.hasDirectionalSprites(thing.category))
            {
                layers = 1;
                x = frameGroup.patternX > 1 ? 2 : 0;
            }

            for (var l:uint = 0; l < layers; l++)
            {
                for (var w:uint = 0; w < width; w++)
                {
                    for (var h:uint = 0; h < height; h++)
                    {
                        var index:uint = frameGroup.getSpriteIndex(w, h, l, x, 0, 0, 0);
                        var px:int = (width - w - 1) * size;
                        var py:int = (height - h - 1) * size;
                        sprites.copyPixels(frameGroup.spriteIndex[index], _renderBuffer, px, py);
                    }
                }
            }
            return _renderBuffer.getPixels(renderRect);
        }

        private function getThingData(id:uint, category:String, obdVersion:uint, clientVersion:uint, serverId:uint = 0):ThingData
        {
            return getThingDataFrom(_things, _sprites, id, category, obdVersion, clientVersion, true, serverId);
        }

        private function getThingDataFrom(things:ThingTypeStorage,
                spriteStorage:SpriteStorage,
                id:uint,
                category:String,
                obdVersion:uint,
                clientVersion:uint,
                includeOtb:Boolean,
                serverId:uint = 0):ThingData
        {
            if (!ThingCategory.getCategory(category))
            {
                throw new Error(Resources.getString("invalidCategory"));
            }

            var thing:ThingType = things.getThingType(id, category);
            if (!thing)
            {
                Log.warn(Resources.getString(
                        "thingNotFound",
                        Resources.getString(category),
                        id));
                return null;
            }

            var sprites:Dictionary = new Dictionary();
            for (var groupType:uint = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                var frameGroup:FrameGroup = thing.getFrameGroup(groupType);
                if (!frameGroup)
                    continue;

                sprites[groupType] = new Vector.<SpriteData>();

                var spriteIndex:Vector.<uint> = frameGroup.spriteIndex;
                var length:uint = spriteIndex.length;

                for (var i:uint = 0; i < length; i++)
                {
                    var spriteId:uint = spriteIndex[i];
                    var pixels:ByteArray = spriteStorage.getPixels(spriteId);
                    if (!pixels)
                    {
                        Log.error(Resources.getString("spriteNotFound", spriteId));
                        pixels = spriteStorage.alertSprite.getPixels();
                    }

                    var spriteData:SpriteData = new SpriteData();
                    spriteData.id = spriteId;
                    spriteData.pixels = pixels;
                    sprites[groupType][i] = spriteData;
                }
            }

            var thingData:ThingData = ThingData.create(obdVersion, clientVersion, thing, sprites);

            // Add xmlAttributes and server item snapshot from OTB
            if (includeOtb && ThingCategory.isItemFamily(category) && otbLoaded)
            {
                var serverItem:ServerItem = serverId > 0
                        ? _items.getItem(serverId)
                        : _items.getItemByLook(category, id);
                thingData.serverItemData = buildServerItemData(thing, serverItem);
                if (serverItem)
                {
                    var xmlAttrs:flash.utils.Dictionary = serverItem.getXmlAttributes();
                    if (xmlAttrs)
                    {
                        var attrsObj:Object = {};
                        for (var key:String in xmlAttrs)
                        {
                            attrsObj[key] = xmlAttrs[key];
                        }
                        thingData.xmlAttributes = attrsObj;
                    }
                }
            }

            return thingData;
        }

        private function toLocale(bundle:String, plural:Boolean = false):String
        {
            var key:String = bundle + (plural ? "s" : "");
            var value:String = Resources.getString(key);
            if (!value)
                value = Resources.getString(bundle);
            if (!value)
                return bundle;
            return value.toLowerCase();
        }

        // --------------------------------------
        // Event Handlers
        // --------------------------------------

        protected function storageLoadHandler(event:StorageEvent):void
        {
            if (event.target == _things)
            {
                // Log DAT loaded with details
                Log.info("DAT loaded. Signature: 0x" + _things.signature.toString(16).toUpperCase() +
                        ". Items: " + _things.itemsCount +
                        ", Outfits: " + _things.outfitsCount +
                        ", NPCs: " + _things.npcsCount +
                        ", Pokemons: " + _things.pokemonsCount +
                        ", PokemonAddons: " + _things.pokemonAddonsCount +
                        ", PokemonAbilities: " + _things.pokemonAbilitiesCount +
                        ", Effects: " + _things.effectsCount +
                        ", Missiles: " + _things.missilesCount);
            }

            if (event.target == _sprites)
            {
                // Log SPR loaded with details
                Log.info("SPR loaded. Signature: 0x" + _sprites.signature.toString(16).toUpperCase() +
                        ". Sprites: " + _sprites.spritesCount);
            }

            if (event.target == _things || event.target == _sprites)
            {
                if (_things.loaded && _sprites.loaded)
                {
                    promoteDestinationToPokeMyth333();
                    clientLoadComplete();
                }
            }
        }

        protected function refStorageLoadHandler(event:StorageEvent):void
        {
            if (event.target == _refThings)
            {
                Log.info("Reference DAT loaded. Signature: 0x" + _refThings.signature.toString(16).toUpperCase() +
                        ". Items: " + _refThings.itemsCount +
                        ", Outfits: " + _refThings.outfitsCount +
                        ", Effects: " + _refThings.effectsCount +
                        ", Missiles: " + _refThings.missilesCount);
            }

            if (event.target == _refSprites)
            {
                Log.info("Reference SPR loaded. Signature: 0x" + _refSprites.signature.toString(16).toUpperCase() +
                        ". Sprites: " + _refSprites.spritesCount);
            }

            if (_refThings && _refThings.loaded && _refSprites && _refSprites.loaded)
            {
                clearPendingReferenceParams();
                bindMigratedHidePair();
                sendRefClientInfo();
                try
                {
                    sendRefThingList(Vector.<uint>([ThingTypeStorage.MIN_ITEM_ID]), ThingCategory.ITEM);
                    sendRefThingData(ThingTypeStorage.MIN_ITEM_ID, ThingCategory.ITEM);
                }
                catch (error:Error)
                {
                    Log.error("Failed to send reference thing list: " + error.message);
                }
                Log.info("Reference files loaded.");
                completeDualLoad();
            }
        }

        protected function refThingsErrorHandler(event:ErrorEvent):void
        {
            // Probe feature flags that commonly differ between OTFI and version-band defaults.
            if (!_refThings.loaded && !_refImprovedAnimRetried && _refFeatures)
            {
                _refImprovedAnimRetried = true;
                _refFeatures = _refFeatures.clone();
                _refFeatures.improvedAnimations = !_refFeatures.improvedAnimations;
                Log.info("Retrying Client 1 (ReferÃªncia) DAT with improvedAnimations="
                        + _refFeatures.improvedAnimations + "...");
                retryReferenceDatLoad("Loading Reference DAT (improvedAnimations probe)");
                return;
            }

            if (!_refThings.loaded && !_refExtendedRetried && _refFeatures)
            {
                _refExtendedRetried = true;
                _refFeatures = _refFeatures.clone();
                _refFeatures.extended = !_refFeatures.extended;
                Log.info("Retrying Client 1 (ReferÃªncia) DAT with extended="
                        + _refFeatures.extended + "...");
                retryReferenceDatLoad("Loading Reference DAT (extended probe)");
                return;
            }

            if (!_refThings.loaded
                    && !_refFeaturesLegacyRetried
                    && _refVersion
                    && !ClientVersion.isCurrent(_refVersion.value))
            {
                _refFeaturesLegacyRetried = true;
                var preserveTransparency:Boolean = _refFeatures ? _refFeatures.transparency : false;
                _refFeatures = LegacyVersionMigration.featuresForLegacy(_refVersion.value);
                _refFeatures.transparency = preserveTransparency;
                Log.info("Retrying Client 1 (ReferÃªncia) DAT with featuresForLegacy("
                        + _refVersion.value + ")...");
                retryReferenceDatLoad("Loading Reference DAT (legacy features retry)");
                return;
            }

            failReferenceLoad(event.text);
        }

        protected function refSpritesErrorHandler(event:ErrorEvent):void
        {
            failReferenceLoad(event.text);
        }

        protected function storageChangeHandler(event:StorageEvent):void
        {
            sendClientInfo();
        }

        protected function thingsProgressHandler(event:ProgressEvent):void
        {
            sendCommand(new ProgressCommand(event.id, event.loaded, event.total, event.label ? event.label : "Loading DAT"));
        }

        protected function thingsErrorHandler(event:ErrorEvent):void
        {
            // Try load as extended.
            if (_things && !_things.loaded && (_features == null || !_features.extended))
            {
                _errorMessage = event.text;
                var retryFeatures:ClientFeatures = _features ? _features.clone() : new ClientFeatures();
                retryFeatures.extended = true;
                var currentOtbPath2:String = _items && _items.file ? _items.file.nativePath : null;
                // Preserve known attribute keys so items.lua validation does not warn on every key
                loadFilesInternal(_datFile ? _datFile.nativePath : null,
                        _sprFile.nativePath,
                        _version,
                        currentOtbPath2,
                        retryFeatures,
                        _knownAttributeKeys,
                        _dualLoadInProgress || referenceLoaded);
            }
            else
            {
                var detail:String = _errorMessage ? _errorMessage : event.text;
                _errorMessage = null;

                if (_dualLoadInProgress)
                {
                    failDualLoad("Client 2 (Destination) DAT failed: " + detail);
                    return;
                }

                Log.error(detail);
            }
        }

        protected function spritesProgressHandler(event:ProgressEvent):void
        {
            sendCommand(new ProgressCommand(event.id, event.loaded, event.total, event.label ? event.label : "Loading SPR"));
        }

        protected function itemsProgressHandler(event:ProgressEvent):void
        {
            sendCommand(new ProgressCommand(event.id, event.loaded, event.total, event.label ? event.label : "Loading OTB"));
        }

        protected function spritesErrorHandler(event:ErrorEvent):void
        {
            if (_dualLoadInProgress)
            {
                failDualLoad("Client 2 (Destination) SPR failed: " + event.text);
                return;
            }

            Log.error(event.text, "", event.errorID);
        }

        private function applyLoadedThingsCategory(list:Vector.<ThingData>, targetCategory:String):Boolean
        {
            if (!list || list.length == 0)
                return false;

            var category:String = ThingCategory.getCategory(targetCategory);
            if (!category)
            {
                Log.error(Resources.getString("invalidCategory"));
                return false;
            }

            ThingUtils.applyTargetCategoryToList(list, category);
            return true;
        }

        private function processThingDataConversion(thingData:ThingData):void
        {
            if (_features.frameGroups && thingData.obdVersion < OBDVersions.OBD_VERSION_3)
                ThingUtils.convertFrameGroups(thingData, ThingUtils.ADD_FRAME_GROUPS, _features.improvedAnimations, _settings.getDefaultDuration(thingData.category), false);
            else if (!_features.frameGroups && thingData.obdVersion >= OBDVersions.OBD_VERSION_3)
                ThingUtils.convertFrameGroups(thingData, ThingUtils.REMOVE_FRAME_GROUPS, _features.improvedAnimations, _settings.getDefaultDuration(thingData.category), false);
        }

        private function processThingDataSprites(thingData:ThingData, spritesIds:Vector.<uint> = null):ChangeResult
        {
            var result:ChangeResult;
            var thing:ThingType = thingData.thing;
            for (var groupType:uint = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                var frameGroup:FrameGroup = thing.getFrameGroup(groupType);
                if (!frameGroup)
                    continue;

                var sprites:Vector.<SpriteData> = thingData.sprites[groupType];
                if (!sprites)
                    continue;
                var len:uint = sprites.length;

                for (var k:uint = 0; k < len; k++)
                {
                    var spriteData:SpriteData = sprites[k];
                    var id:uint = spriteData.id;
                    if (spriteData.isEmpty())
                    {
                        id = 0;
                    }
                    else if (!_sprites.hasSpriteId(id) || !_sprites.compare(id, spriteData.pixels))
                    {
                        result = _sprites.addSprite(spriteData.pixels);
                        if (!result.done)
                        {
                            return result;
                        }
                        id = _sprites.spritesCount;
                        if (spritesIds)
                            spritesIds.push(id);
                    }
                    frameGroup.spriteIndex[k] = id;
                }
            }
            return new ChangeResult(null, true);
        }
        private function addFileToSaveHelper(helper:SaveHelper,
                encoder:OBDEncoder,
                pathHelper:PathHelper,
                category:String,
                obdVersion:uint,
                clientVersion:Version,
                spriteSheetFlag:uint,
                backgoundColor:uint,
                jpegQuality:uint):void
        {
            var thingData:ThingData = getThingData(pathHelper.id, category, obdVersion, ClientVersion.CURRENT);
            var file:File = new File(pathHelper.nativePath);
            var name:String = FileUtil.getName(file);
            var format:String = file.extension;
            var bytes:ByteArray;
            var bitmap:BitmapData;

            if (ImageFormat.hasImageFormat(format))
            {
                bitmap = thingData.getTotalSpriteSheet(null, backgoundColor);
                bytes = ImageCodec.encode(bitmap, format, jpegQuality);
                bitmap.dispose();
                if (spriteSheetFlag != 0)
                    helper.addFile(OtlibUtils.getPatternsString(thingData.thing, spriteSheetFlag), name, "txt", file);
            }
            else if (format == OTFormat.OBD)
            {
                bytes = encoder.encode(thingData);
            }
            helper.addFile(bytes, name, format, file);
        }

        private function batchPixelAlignCallback(category:String, ids:Vector.<uint>,
                mode:uint, wholeCategory:Boolean, focusId:uint):void
        {
            if (_pixelAlignRunning)
            {
                var busy:PixelAlignReport = new PixelAlignReport();
                busy.error = "Pixel align is already running.";
                sendCommand(new BatchPixelAlignResultCommand(busy));
                return;
            }
            if (!clientLoaded || !_things || !_sprites)
            {
                var missing:PixelAlignReport = new PixelAlignReport();
                missing.error = "Load a DAT and SPR before aligning pixels.";
                sendCommand(new BatchPixelAlignResultCommand(missing));
                return;
            }
            if (!ThingCategory.supportsPixelAlign(category))
            {
                var blocked:PixelAlignReport = new PixelAlignReport();
                blocked.error = Resources.getString("pixelAlignBlockedTip");
                sendCommand(new BatchPixelAlignResultCommand(blocked));
                return;
            }

            _pixelAlignCancel = false;
            _pixelAlignRunning = true;
            _pixelAlignCategory = category;
            _pixelAlignMode = mode;
            _pixelAlignFocusId = focusId;
            _pixelAlignIndex = 0;
            _pixelAlignCounts = new Dictionary();
            _pixelAlignReport = new PixelAlignReport();
            _pixelAlignIds = wholeCategory ? collectCategoryIds(category) : copyIds(ids);
            _pixelAlignDicts = uniqueThingDictionaries();
            _pixelAlignDictPos = 0;
            _pixelAlignKeys = null;
            _pixelAlignKeyPos = 0;
            sendCommand(new ProgressCommand(ProgressBarID.PIXEL_ALIGN, 0,
                    _pixelAlignIds.length, Resources.getString("pixelAlignPreparing")));
            setTimeout(pixelAlignStep, 1);
        }

        private function cancelBatchPixelAlignCallback():void
        {
            _pixelAlignCancel = true;
        }

        private function pixelAlignStep():void
        {
            if (!_pixelAlignRunning)
                return;
            if (_pixelAlignCancel)
            {
                finishPixelAlign(true);
                return;
            }
            if (_pixelAlignDictPos < _pixelAlignDicts.length)
            {
                countSpriteRefsSlice();
                sendCommand(new ProgressCommand(ProgressBarID.PIXEL_ALIGN, 0,
                        _pixelAlignIds.length, Resources.getString("pixelAlignPreparing")));
                setTimeout(pixelAlignStep, 1);
                return;
            }
            if (_pixelAlignIndex >= _pixelAlignIds.length)
            {
                finishPixelAlign(false);
                return;
            }

            var id:uint = _pixelAlignIds[_pixelAlignIndex];
            _pixelAlignIndex++;
            alignOneThing(id);
            if (_pixelAlignReport.error)
            {
                finishPixelAlign(false);
                return;
            }
            var label:String = Resources.getString("pixelAlignProgress", _pixelAlignIndex, _pixelAlignIds.length);
            sendCommand(new ProgressCommand(ProgressBarID.PIXEL_ALIGN, _pixelAlignIndex,
                    _pixelAlignIds.length, label));
            setTimeout(pixelAlignStep, 1);
        }

        private function alignOneThing(id:uint):void
        {
            var thing:ThingType = _things.getThingType(id, _pixelAlignCategory);
            if (!thing)
            {
                _pixelAlignReport.unchangedIds.push(id);
                return;
            }
            var tiles:StoragePixelTiles = new StoragePixelTiles(_sprites, _pixelAlignCounts);
            var transparent:Boolean = _features && _features.transparency;
            var result:PixelAlignResult = PixelAligner.alignMode(
                    _pixelAlignMode,
                    FrameGroupType.WALKING + 1,
                    function(groupType:uint):FrameGroup
                    {
                        return thing.getFrameGroup(groupType);
                    },
                    transparent,
                    tiles);
            if (tiles.error)
            {
                _pixelAlignReport.error = tiles.error;
                return;
            }
            if (result.skippedSets > 0)
            {
                _pixelAlignReport.skippedSets += result.skippedSets;
                _pixelAlignReport.skippedIds.push(id);
            }
            if (!result.changed)
            {
                _pixelAlignReport.unchangedIds.push(id);
                return;
            }
            var replaced:ChangeResult = _things.replaceThing(thing, _pixelAlignCategory, id);
            if (!replaced.done)
            {
                _pixelAlignReport.error = replaced.message;
                return;
            }
            _pixelAlignReport.changedIds.push(id);
        }

        private function finishPixelAlign(cancelled:Boolean):void
        {
            var report:PixelAlignReport = _pixelAlignReport;
            var category:String = _pixelAlignCategory;
            var focusId:uint = _pixelAlignFocusId;
            var ids:Vector.<uint> = _pixelAlignIds;
            var processed:uint = _pixelAlignIndex;
            report.cancelled = cancelled;
            _pixelAlignRunning = false;
            _pixelAlignIds = null;
            _pixelAlignCounts = null;
            _pixelAlignDicts = null;
            _pixelAlignKeys = null;
            _pixelAlignReport = null;
            sendClientInfo();
            var navId:uint = focusId;
            if (navId == 0 && ids && ids.length > 0)
                navId = ids[0];
            if (navId != 0)
                sendThingList(Vector.<uint>([navId]), category, true);
            if (focusId != 0 && ids)
            {
                var reached:uint = processed;
                if (reached > ids.length)
                    reached = ids.length;
                for (var n:uint = 0; n < reached; n++)
                {
                    if (ids[n] == focusId)
                    {
                        getThingCallback(focusId, category);
                        break;
                    }
                }
            }
            sendCommand(new BatchPixelAlignResultCommand(report));
        }

        private function countSpriteRefsSlice():void
        {
            var budget:int = 400;
            while (budget > 0 && _pixelAlignDictPos < _pixelAlignDicts.length)
            {
                if (!_pixelAlignKeys)
                {
                    _pixelAlignKeys = [];
                    var dict:Dictionary = _pixelAlignDicts[_pixelAlignDictPos];
                    for (var key:* in dict)
                        _pixelAlignKeys.push(key);
                    _pixelAlignKeyPos = 0;
                }
                var list:Dictionary = _pixelAlignDicts[_pixelAlignDictPos];
                while (budget > 0 && _pixelAlignKeyPos < _pixelAlignKeys.length)
                {
                    var thing:ThingType = list[_pixelAlignKeys[_pixelAlignKeyPos]] as ThingType;
                    _pixelAlignKeyPos++;
                    budget--;
                    countThingSprites(thing);
                }
                if (_pixelAlignKeyPos >= _pixelAlignKeys.length)
                {
                    _pixelAlignKeys = null;
                    _pixelAlignDictPos++;
                }
            }
        }

        private function countThingSprites(thing:ThingType):void
        {
            if (!thing || !thing.frameGroups)
                return;
            for (var g:uint = FrameGroupType.DEFAULT; g <= FrameGroupType.WALKING; g++)
            {
                var frameGroup:FrameGroup = thing.getFrameGroup(g);
                if (!frameGroup || !frameGroup.spriteIndex)
                    continue;
                var length:uint = frameGroup.spriteIndex.length;
                for (var i:uint = 0; i < length; i++)
                {
                    var spriteId:uint = frameGroup.spriteIndex[i];
                    if (spriteId == 0)
                        continue;
                    _pixelAlignCounts[spriteId] = uint(_pixelAlignCounts[spriteId]) + 1;
                }
            }
        }

        private function uniqueThingDictionaries():Array
        {
            var unique:Array = [];
            var seen:Dictionary = new Dictionary();
            _things.forEachCategoryDictionary(function(category:String, dict:Dictionary):void
            {
                if (dict && !seen[dict])
                {
                    seen[dict] = true;
                    unique.push(dict);
                }
            });
            return unique;
        }

        private function collectCategoryIds(category:String):Vector.<uint>
        {
            var ids:Vector.<uint> = new Vector.<uint>();
            var dict:Dictionary = _things.getCategoryDictionary(category);
            if (!dict)
                return ids;
            for (var key:* in dict)
            {
                var thing:ThingType = dict[key] as ThingType;
                if (thing)
                    ids.push(thing.id);
            }
            ids.sort(Array.NUMERIC);
            return ids;
        }

        private function copyIds(ids:Vector.<uint>):Vector.<uint>
        {
            var copy:Vector.<uint> = new Vector.<uint>();
            if (!ids)
                return copy;
            var seen:Dictionary = new Dictionary();
            for (var i:uint = 0; i < ids.length; i++)
            {
                var id:uint = ids[i];
                if (seen[id])
                    continue;
                seen[id] = true;
                copy.push(id);
            }
            return copy;
        }
    }
}
