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

package otlib.things
{
    import flash.events.ErrorEvent;
    import flash.events.EventDispatcher;
    import flash.filesystem.File;
    import flash.filesystem.FileMode;
    import flash.utils.Dictionary;

    import nail.errors.NullArgumentError;
    import nail.logging.Log;
    import nail.utils.FileUtil;
    import nail.utils.StringUtil;

    import ob.commands.ProgressBarID;

    import otlib.core.Version;
    import otlib.core.ClientVersion;
    import otlib.core.otlib_internal;
    import otlib.core.ClientFeatures;
    import otlib.core.LegacyVersionMigration;
    import otlib.events.ProgressEvent;
    import otlib.resources.Resources;
    import otlib.storages.IStorage;
    import otlib.storages.events.StorageEvent;
    import otlib.utils.ChangeResult;
    import otlib.utils.ThingUtils;
    import otlib.animation.FrameGroup;
    import otlib.things.FrameGroupType;
    import ob.settings.ObjectBuilderSettings;
    import otlib.core.VersionStorage;

    use namespace otlib_internal;

    [Event(name="progress", type="flash.events.ProgressEvent")]
    [Event(name="load", type="otlib.storages.events.StorageEvent")]
    [Event(name="compile", type="otlib.storages.events.StorageEvent")]
    [Event(name="change", type="otlib.storages.events.StorageEvent")]
    [Event(name="convert", type="flash.events.ProgressEvent")]
    [Event(name="unloading", type="otlib.storages.events.StorageEvent")]
    [Event(name="unload", type="otlib.storages.events.StorageEvent")]
    [Event(name="error", type="flash.events.ErrorEvent")]

    public class ThingTypeStorage extends EventDispatcher implements IStorage
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        private var _file:File;
        private var _version:Version;
        private var _signature:uint;
        private var _items:Dictionary;
        private var _itemsCount:uint;
        private var _outfits:Dictionary;
        private var _outfitsCount:uint;
        private var _npcs:Dictionary;
        private var _npcsCount:uint;
        private var _pokemons:Dictionary;
        private var _pokemonsCount:uint;
        private var _pokemonAddons:Dictionary;
        private var _pokemonAddonsCount:uint;
        private var _pokemonAbilities:Dictionary;
        private var _pokemonAbilitiesCount:uint;
        private var _effects:Dictionary;
        private var _effectsCount:uint;
        private var _missiles:Dictionary;
        private var _missilesCount:uint;
        private var _extraSections:Dictionary;
        private var _extraCounts:Dictionary;
        otlib_internal var _changed:Boolean;
        private var _loaded:Boolean;
        private var _settings:ObjectBuilderSettings;
        private var _currentFeatures:ClientFeatures;
        private var _swapUndo:Object;
        private var _convertedFromLegacy65:Boolean;
        private var _missileMoveIdRemap:Dictionary;

        // --------------------------------------
        // Getters / Setters
        // --------------------------------------

        public function get file():File
        {
            return _file;
        }
        public function get version():Version
        {
            return _version;
        }
        public function get signature():uint
        {
            return _signature;
        }
        public function get itemsCount():uint
        {
            return _itemsCount;
        }
        public function get outfitsCount():uint
        {
            return _outfitsCount;
        }
        public function get npcsCount():uint
        {
            return _npcsCount;
        }
        public function get pokemonsCount():uint
        {
            return _pokemonsCount;
        }
        public function get pokemonAddonsCount():uint
        {
            return _pokemonAddonsCount;
        }
        public function get pokemonAbilitiesCount():uint
        {
            return _pokemonAbilitiesCount;
        }
        public function get effectsCount():uint
        {
            return _effectsCount;
        }
        public function get missilesCount():uint
        {
            return _missilesCount;
        }
        public function get convertedFromLegacy65():Boolean
        {
            return _convertedFromLegacy65;
        }

        /**
         * Returns the in-memory dictionary for a ThingCategory string.
         * EFFECT and VISUAL_EFFECT share the same storage.
         */
        public function getCategoryDictionary(category:String):Dictionary
        {
            if (!category)
                return null;

            switch (category)
            {
                case ThingCategory.ITEM:
                    return _items;
                case ThingCategory.OUTFIT:
                    return _outfits;
                case ThingCategory.NPC:
                    return _npcs;
                case ThingCategory.POKEMON:
                    return _pokemons;
                case ThingCategory.POKEMON_ADDON:
                    return _pokemonAddons;
                case ThingCategory.POKEMON_COMBAT:
                case ThingCategory.POKEMON_ABILITY:
                    return _pokemonAbilities;
                case ThingCategory.EFFECT:
                case ThingCategory.VISUAL_EFFECT:
                    return _effects;
                case ThingCategory.MISSILE:
                    return _missiles;
            }
            if (ThingCategory.usesExtraStorage(category))
                return ensureExtraSection(category);
            return null;
        }

        /**
         * Invokes callback(category:String, list:Dictionary) for each category
         * on this catalog. Destination loads are promoted to PokeMyth 333.
         */
        public function forEachCategoryDictionary(callback:Function):void
        {
            if (callback == null)
                return;

            var versionValue:uint = (_version != null) ? _version.value : ClientVersion.CURRENT;
            var categories:Vector.<String> = ClientVersion.isCurrent(versionValue)
                ? ThingCategory.getAuthoringCategories()
                : ThingCategory.getCategoriesForVersion(versionValue);
            for (var i:uint = 0; i < categories.length; i++)
            {
                var category:String = categories[i];
                var dict:Dictionary = getCategoryDictionary(category);
                if (dict)
                    callback(category, dict);
            }
        }

        public function get changed():Boolean
        {
            return _changed;
        }
        public function get isTemporary():Boolean
        {
            return (_loaded && _file == null);
        }
        public function get loaded():Boolean
        {
            return _loaded;
        }

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ThingTypeStorage(settings:ObjectBuilderSettings)
        {
            _settings = settings;
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        // ----------------------------------
        // Public
        // ----------------------------------

        public function load(file:File,
                version:Version,
                features:ClientFeatures):void
        {
            if (!file)
                throw new NullArgumentError("file");

            if (!version)
                throw new NullArgumentError("version");

            if (this.loaded)
                return;

            _version = version;
            _currentFeatures = features.clone();
            // Keep features from Open Assets / OTFI — do not overwrite on load.

            try
            {
                var reader:MetadataReader = LegacyVersionMigration.createReader(version.value);

                reader.settings = _settings;
                reader.open(file, FileMode.READ);
                reader.features = _currentFeatures;
                readBytes(reader);
                reader.close();
            }
            catch (error:Error)
            {
                dispatchEvent(new ErrorEvent(ErrorEvent.ERROR, false, false, error.getStackTrace(), error.errorID));
                return;
            }

            _file = file;
            _changed = false;
            _loaded = true;

            if (_convertedFromLegacy65)
                _changed = true;
            else if (ThingCategory.isPokeMythVersion(_version.value) && ensureItemFamilyLeafPlaceholders())
                _changed = true;

            dispatchEvent(new StorageEvent(StorageEvent.LOAD));
            dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
        }

        public function createNew(version:Version, features:ClientFeatures):void
        {
            if (!version)
                throw new NullArgumentError("version");

            if (this.loaded)
                return;

            _version = version;
            _currentFeatures = features.clone();
            _currentFeatures.applyVersionDefaults(ClientVersion.CURRENT);
            _items = new Dictionary();
            _outfits = new Dictionary();
            _npcs = new Dictionary();
            _pokemons = new Dictionary();
            _pokemonAddons = new Dictionary();
            _pokemonAbilities = new Dictionary();
            _effects = new Dictionary();
            _missiles = new Dictionary();
            resetExtraSections();
            _itemsCount = MIN_ITEM_ID;
            _outfitsCount = MIN_OUTFIT_ID;
            _npcsCount = MIN_NPC_ID;
            _pokemonsCount = MIN_POKEMON_ID;
            _pokemonAddonsCount = MIN_POKEMON_ADDON_ID;
            _pokemonAbilitiesCount = MIN_POKEMON_ABILITY_ID;
            _effectsCount = MIN_EFFECT_ID;
            _missilesCount = MIN_MISSILE_ID;

            _items[_itemsCount] = ThingType.create(_itemsCount, ThingCategory.ITEM, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.ITEM));
            _outfits[_outfitsCount] = ThingType.create(_outfitsCount, ThingCategory.OUTFIT, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.OUTFIT));
            _effects[_effectsCount] = ThingType.create(_effectsCount, ThingCategory.VISUAL_EFFECT, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.VISUAL_EFFECT));
            _missiles[_missilesCount] = ThingType.create(_missilesCount, ThingCategory.MISSILE, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.MISSILE));
            _npcs[_npcsCount] = ThingType.create(_npcsCount, ThingCategory.NPC, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.NPC));
            _pokemons[_pokemonsCount] = ThingType.create(_pokemonsCount, ThingCategory.POKEMON, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.POKEMON));
            _pokemonAddons[_pokemonAddonsCount] = ThingType.create(_pokemonAddonsCount, ThingCategory.POKEMON_ADDON, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.POKEMON_ADDON));
            _pokemonAbilities[_pokemonAbilitiesCount] = ThingType.create(_pokemonAbilitiesCount, ThingCategory.POKEMON_COMBAT, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.POKEMON_COMBAT));
            ensureItemFamilyLeafPlaceholders();
            _signature = ClientVersion.DAT_SIGNATURE;
            _convertedFromLegacy65 = false;
            _missileMoveIdRemap = null;
            if (_version)
            {
                _version.value = ClientVersion.CURRENT;
                _version.valueStr = ClientVersion.CURRENT_STR;
                _version.datSignature = ClientVersion.DAT_SIGNATURE;
                _version.sprSignature = ClientVersion.SPR_SIGNATURE;
                _version.otbVersion = ClientVersion.OTB_VERSION;
                _version.category = ClientVersion.CATEGORY_NEW;
            }
            _changed = false;
            _loaded = true;

            dispatchEvent(new StorageEvent(StorageEvent.LOAD));
        }

        public function addThing(thing:ThingType, category:String):ChangeResult
        {
            if (!thing)
            {
                throw new NullArgumentError("thing");
            }

            if (!ThingCategory.getCategory(category))
            {
                throw new ArgumentError(Resources.getString("invalidCategory"));
            }

            var result:ChangeResult = internalAddThing(thing, category);
            if (result.done)
            {
                _changed = true;
                if (hasEventListener(StorageEvent.CHANGE))
                {
                    dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
                }
            }
            return result;
        }

        public function addThings(things:Vector.<ThingType>):ChangeResult
        {
            if (!things)
            {
                throw new NullArgumentError("things");
            }

            var result:ChangeResult = internalAddThings(things);
            if (result.done)
            {
                _changed = true;
                if (hasEventListener(StorageEvent.CHANGE))
                {
                    dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
                }
            }
            return result;
        }

        public function replaceThing(thing:ThingType, category:String, replaceId:uint):ChangeResult
        {
            if (!thing)
            {
                throw new NullArgumentError("thing");
            }

            if (!ThingCategory.getCategory(category))
            {
                throw new ArgumentError(Resources.getString("invalidCategory"));
            }

            if (!hasThingType(category, replaceId))
            {
                throw new Error(Resources.getString(
                            "thingNotFound",
                            Resources.getString(category),
                            replaceId));
            }

            var result:ChangeResult = internalReplaceThing(thing, category, replaceId);
            if (result.done)
            {
                _changed = true;
                if (hasEventListener(StorageEvent.CHANGE))
                {
                    dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
                }
            }
            return result;
        }

        /**
         * @return The replaced things.
         */
        public function replaceThings(things:Vector.<ThingType>):ChangeResult
        {
            if (!things)
            {
                throw new NullArgumentError("things");
            }

            var result:ChangeResult = internalReplaceThings(things);
            if (result.done)
            {
                _changed = true;
                if (hasEventListener(StorageEvent.CHANGE))
                {
                    dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
                }
            }
            return result;
        }

        public function removeThing(id:uint, category:String):ChangeResult
        {
            if (!ThingCategory.getCategory(category))
            {
                throw new Error(Resources.getString("invalidCategory"));
            }

            if (!hasThingType(category, id))
            {
                throw new Error(Resources.getString(
                            "thingNotFound",
                            Resources.getString(category),
                            id));
            }

            var result:ChangeResult = internalRemoveThing(id, category);
            if (result.done)
            {
                _changed = true;
                if (hasEventListener(StorageEvent.CHANGE))
                {
                    dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
                }
            }
            return result;
        }

        /**
         * @return The property <code>list</code> of ChangeResult is an Array of ThingType.
         */
        public function removeThings(things:Vector.<uint>, category:String):ChangeResult
        {
            if (!things)
            {
                throw new NullArgumentError("things");
            }

            if (!ThingCategory.getCategory(category))
            {
                throw new Error(Resources.getString("invalidCategory"));
            }

            var result:ChangeResult = internalRemoveThings(things, category);
            if (result.done)
            {
                _changed = true;
                if (hasEventListener(StorageEvent.CHANGE))
                {
                    dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
                }
            }
            return result;
        }

        /**
         * Swap or move one Thing between client IDs in the same family.
         * Occupied target → swap full Things. Empty target → move; source becomes an empty hole.
         * Does not compact/renumber the leaf.
         */
        public function swapOrMoveThing(sourceCategory:String, sourceId:uint, targetCategory:String, targetId:uint):ChangeResult
        {
            if (!ThingCategory.getCategory(sourceCategory) || !ThingCategory.getCategory(targetCategory))
                return new ChangeResult().update(null, false, Resources.getString("invalidCategory"));

            if (!ThingCategory.sameFamily(sourceCategory, targetCategory))
                return new ChangeResult().update(null, false, Resources.getString("swapWithIdCrossFamily"));

            if (sourceId == 0 || targetId == 0)
                return new ChangeResult().update(null, false, Resources.getString("swapWithIdInvalidId"));

            if (sourceCategory == targetCategory && sourceId == targetId)
                return new ChangeResult().update(null, false, Resources.getString("swapWithIdSameSlot"));

            var minSource:uint = ThingCategory.getMinId(sourceCategory);
            var minTarget:uint = ThingCategory.getMinId(targetCategory);
            if (sourceId < minSource || targetId < minTarget)
                return new ChangeResult().update(null, false, Resources.getString("swapWithIdInvalidId"));

            var sourceThing:ThingType = getThingType(sourceId, sourceCategory);
            if (!sourceThing || sourceThing.isEmpty())
                return new ChangeResult().update(null, false, Resources.getString(
                        "thingNotFound",
                        Resources.getString(sourceCategory),
                        sourceId));

            var targetThing:ThingType = getThingType(targetId, targetCategory);
            var occupied:Boolean = targetThing != null && !targetThing.isEmpty();

            _swapUndo = {
                sourceCategory: sourceCategory,
                sourceId: sourceId,
                sourceClone: sourceThing.clone(),
                targetCategory: targetCategory,
                targetId: targetId,
                targetClone: targetThing ? targetThing.clone() : null,
                targetExisted: targetThing != null,
                sourceCount: getCategoryCount(sourceCategory),
                targetCount: getCategoryCount(targetCategory),
                swapped: occupied
            };

            var sourceCopy:ThingType = sourceThing.clone();
            var targetCopy:ThingType = occupied ? targetThing.clone() : null;

            var placed:ChangeResult = internalReplaceThing(sourceCopy, targetCategory, targetId, CHANGE_RESULT_HELPER);
            if (!placed.done)
                return new ChangeResult().update(null, false, placed.message);

            if (occupied)
            {
                placed = internalReplaceThing(targetCopy, sourceCategory, sourceId, CHANGE_RESULT_HELPER);
                if (!placed.done)
                    return new ChangeResult().update(null, false, placed.message);
            }
            else
            {
                var empty:ThingType = ThingType.create(
                        sourceId,
                        sourceCategory,
                        _currentFeatures ? _currentFeatures.frameGroups : false,
                        _settings.getDefaultDuration(sourceCategory));
                placed = internalReplaceThing(empty, sourceCategory, sourceId, CHANGE_RESULT_HELPER);
                if (!placed.done)
                    return new ChangeResult().update(null, false, placed.message);
            }

            _changed = true;
            if (hasEventListener(StorageEvent.CHANGE))
                dispatchEvent(new StorageEvent(StorageEvent.CHANGE));

            var moved:ThingType = getThingType(targetId, targetCategory);
            return new ChangeResult().update([moved], true);
        }


        /**
         * Apply several swap/move mappings as one simultaneous permutation.
         * Occupied dest not in the source set swaps into that source (single-swap semantics).
         * Chains/cycles (e.g. A<->B) resolve via snapshots, not sequential swaps.
         * Parallel vectors must share length; caller pre-filters empty/duplicate dests.
         */
        public function swapOrMoveThingsBatch(sourceCategories:Array,
                sourceIds:Vector.<uint>,
                targetCategories:Array,
                targetIds:Vector.<uint>):ChangeResult
        {
            if (!sourceCategories || !sourceIds || !targetCategories || !targetIds)
                return new ChangeResult().update(null, false, Resources.getString("swapWithIdInvalidId"));

            var n:int = sourceIds.length;
            if (sourceCategories.length != n || targetCategories.length != n || targetIds.length != n)
                return new ChangeResult().update(null, false, Resources.getString("swapWithIdInvalidId"));
            if (n == 0)
                return new ChangeResult().update(null, false, Resources.getString("swapWithIdBatchNothing"));

            var i:int;
            var sourceKeys:Object = {};
            var destKeys:Object = {};
            var mappings:Array = [];

            for (i = 0; i < n; i++)
            {
                var sCat:String = String(sourceCategories[i]);
                var tCat:String = String(targetCategories[i]);
                var sId:uint = sourceIds[i];
                var tId:uint = targetIds[i];

                if (!ThingCategory.getCategory(sCat) || !ThingCategory.getCategory(tCat))
                    return new ChangeResult().update(null, false, Resources.getString("invalidCategory"));
                if (!ThingCategory.sameFamily(sCat, tCat))
                    return new ChangeResult().update(null, false, Resources.getString("swapWithIdCrossFamily"));
                if (sId == 0 || tId == 0)
                    return new ChangeResult().update(null, false, Resources.getString("swapWithIdInvalidId"));
                if (sCat == tCat && sId == tId)
                    return new ChangeResult().update(null, false, Resources.getString("swapWithIdSameSlot"));
                if (sId < ThingCategory.getMinId(sCat) || tId < ThingCategory.getMinId(tCat))
                    return new ChangeResult().update(null, false, Resources.getString("swapWithIdInvalidId"));

                var sourceThing:ThingType = getThingType(sId, sCat);
                if (!sourceThing || sourceThing.isEmpty())
                    return new ChangeResult().update(null, false, Resources.getString(
                            "thingNotFound",
                            Resources.getString(sCat),
                            sId));

                var sKey:String = sCat + ":" + sId;
                var tKey:String = tCat + ":" + tId;
                if (sourceKeys[sKey])
                    continue;
                sourceKeys[sKey] = true;
                destKeys[tKey] = true;
                mappings.push({ sCat: sCat, sId: sId, tCat: tCat, tId: tId, sKey: sKey, tKey: tKey });
            }

            if (mappings.length == 0)
                return new ChangeResult().update(null, false, Resources.getString("swapWithIdBatchNothing"));

            var oldClones:Object = {};
            var oldExisted:Object = {};
            var oldCounts:Object = {};
            var involved:Object = {};

            for (i = 0; i < mappings.length; i++)
            {
                involved[mappings[i].sKey] = { category: mappings[i].sCat, id: mappings[i].sId };
                involved[mappings[i].tKey] = { category: mappings[i].tCat, id: mappings[i].tId };
            }

            for (var ik:String in involved)
            {
                var slot:Object = involved[ik];
                var cat:String = String(slot.category);
                var id:uint = uint(slot.id);
                var existing:ThingType = getThingType(id, cat);
                oldExisted[ik] = existing != null;
                oldClones[ik] = existing ? existing.clone() : null;
                if (oldCounts[cat] === undefined)
                    oldCounts[cat] = getCategoryCount(cat);
            }

            var frameGroups:Boolean = _currentFeatures ? _currentFeatures.frameGroups : false;
            var newClones:Object = {};

            for (i = 0; i < mappings.length; i++)
            {
                var m:Object = mappings[i];
                var moving:ThingType = ThingType(oldClones[m.sKey]).clone();
                newClones[m.tKey] = moving;
            }

            for (i = 0; i < mappings.length; i++)
            {
                m = mappings[i];
                if (newClones[m.sKey] !== undefined)
                    continue;

                var destOld:ThingType = oldClones[m.tKey] as ThingType;
                var destOccupied:Boolean = destOld != null && !destOld.isEmpty();
                if (destOccupied && !sourceKeys[m.tKey])
                    newClones[m.sKey] = destOld.clone();
                else
                {
                    newClones[m.sKey] = ThingType.create(
                            uint(m.sId),
                            String(m.sCat),
                            frameGroups,
                            _settings.getDefaultDuration(String(m.sCat)));
                }
            }

            var undoSlots:Array = [];
            for (ik in involved)
            {
                slot = involved[ik];
                undoSlots.push({
                    category: String(slot.category),
                    id: uint(slot.id),
                    clone: oldClones[ik],
                    existed: Boolean(oldExisted[ik]),
                    count: uint(oldCounts[String(slot.category)])
                });
            }
            _swapUndo = { batch: true, slots: undoSlots };

            for (ik in newClones)
            {
                slot = involved[ik];
                var place:ThingType = ThingType(newClones[ik]);
                var placed:ChangeResult = internalReplaceThing(
                        place,
                        String(slot.category),
                        uint(slot.id),
                        CHANGE_RESULT_HELPER);
                if (!placed.done)
                    return new ChangeResult().update(null, false, placed.message);
            }

            _changed = true;
            if (hasEventListener(StorageEvent.CHANGE))
                dispatchEvent(new StorageEvent(StorageEvent.CHANGE));

            var movedList:Array = [];
            for (i = 0; i < mappings.length; i++)
            {
                m = mappings[i];
                movedList.push(getThingType(uint(m.tId), String(m.tCat)));
            }
            return new ChangeResult().update(movedList, true);
        }

        public function get hasSwapOrMoveUndo():Boolean
        {
            return _swapUndo != null;
        }

        public function undoLastSwapOrMove():ChangeResult
        {
            if (!_swapUndo)
                return new ChangeResult().update(null, false, Resources.getString("swapWithIdNothingToUndo"));

            var rec:Object = _swapUndo;
            _swapUndo = null;

            if (rec.batch)
            {
                var slots:Array = rec.slots as Array;
                if (!slots || slots.length == 0)
                    return new ChangeResult().update(null, false, Resources.getString("swapWithIdNothingToUndo"));

                var firstCat:String = String(slots[0].category);
                var firstId:uint = uint(slots[0].id);
                for (var si:int = 0; si < slots.length; si++)
                {
                    var slotRec:Object = slots[si];
                    var slotCat:String = String(slotRec.category);
                    var slotId:uint = uint(slotRec.id);
                    if (slotRec.clone)
                    {
                        var restoredBatch:ChangeResult = internalReplaceThing(
                                ThingType(slotRec.clone),
                                slotCat,
                                slotId,
                                CHANGE_RESULT_HELPER);
                        if (!restoredBatch.done)
                            return new ChangeResult().update(null, false, restoredBatch.message);
                    }
                    else
                    {
                        restoreMissingSlot(slotCat, slotId, uint(slotRec.count), Boolean(slotRec.existed));
                    }
                }

                _changed = true;
                if (hasEventListener(StorageEvent.CHANGE))
                    dispatchEvent(new StorageEvent(StorageEvent.CHANGE));

                return new ChangeResult().update([getThingType(firstId, firstCat)], true);
            }

            var restored:ChangeResult = internalReplaceThing(
                    ThingType(rec.sourceClone),
                    String(rec.sourceCategory),
                    uint(rec.sourceId),
                    CHANGE_RESULT_HELPER);
            if (!restored.done)
                return new ChangeResult().update(null, false, restored.message);

            if (rec.targetClone)
            {
                restored = internalReplaceThing(
                        ThingType(rec.targetClone),
                        String(rec.targetCategory),
                        uint(rec.targetId),
                        CHANGE_RESULT_HELPER);
                if (!restored.done)
                    return new ChangeResult().update(null, false, restored.message);
            }
            else
            {
                restoreMissingSlot(String(rec.targetCategory), uint(rec.targetId), uint(rec.targetCount), Boolean(rec.targetExisted));
            }

            _changed = true;
            if (hasEventListener(StorageEvent.CHANGE))
                dispatchEvent(new StorageEvent(StorageEvent.CHANGE));

            return new ChangeResult().update([getThingType(uint(rec.sourceId), String(rec.sourceCategory))], true);
        }
        private function restoreMissingSlot(category:String, id:uint, previousCount:uint, existed:Boolean):void
        {
            var dict:Dictionary = getCategoryDictionary(category);
            if (!dict)
                return;
            if (!existed)
                delete dict[id];
            else
            {
                var empty:ThingType = ThingType.create(
                        id,
                        category,
                        _currentFeatures ? _currentFeatures.frameGroups : false,
                        _settings.getDefaultDuration(category));
                dict[id] = empty;
            }
            if (getCategoryCount(category) > previousCount && previousCount > 0)
                setCategoryCount(category, previousCount);
        }

        /**
         * Moves things to another category.
         * @param targetIds Optional destination IDs (same length as ids). When null,
         *        each object is appended at the target's next free Client ID.
         * @return ChangeResult.list contains the moved ThingType instances in the target category.
         */
        public function moveThingsToCategory(ids:Vector.<uint>, sourceCategory:String, targetCategory:String, targetIds:Vector.<uint> = null):ChangeResult
        {
            if (!ids)
                throw new NullArgumentError("ids");

            if (!ThingCategory.getCategory(sourceCategory) || !ThingCategory.getCategory(targetCategory))
                throw new ArgumentError(Resources.getString("invalidCategory"));

            if (sourceCategory == targetCategory)
                return new ChangeResult().update(null, false, Resources.getString("changeCategorySameTarget"));

            var length:uint = ids.length;
            if (length == 0)
                return new ChangeResult().update(null, false);

            var orderedIds:Vector.<uint> = ids.slice();
            orderedIds.sort(Array.NUMERIC);

            var addedThings:Array = [];

            for (var i:uint = 0; i < length; i++)
            {
                var sourceId:uint = orderedIds[i];
                var thing:ThingType = getThingType(sourceId, sourceCategory);
                if (!thing)
                {
                    return new ChangeResult().update(addedThings, false, Resources.getString(
                            "thingNotFound",
                            Resources.getString(sourceCategory),
                            sourceId));
                }

                var copy:ThingType = thing.clone();
                copy.category = targetCategory;

                var destId:uint = sourceId;
                if (targetIds && i < targetIds.length)
                    destId = targetIds[i];
                else
                {
                    destId = getCategoryCount(targetCategory) + 1;
                    var minDest:uint = ThingCategory.getMinId(targetCategory);
                    if (destId < minDest)
                        destId = minDest;
                }

                var added:ChangeResult = internalReplaceThing(copy, targetCategory, destId, CHANGE_RESULT_HELPER);
                if (!added.done)
                {
                    return new ChangeResult().update(addedThings, false, added.message);
                }

                addedThings[addedThings.length] = copy;
            }

            var idsToClear:Vector.<uint> = orderedIds.slice();
            idsToClear.sort(Array.NUMERIC | Array.DESCENDING);

            for (i = 0; i < idsToClear.length; i++)
            {
                var removed:ChangeResult = internalRemoveThing(idsToClear[i], sourceCategory, CHANGE_RESULT_HELPER);
                if (!removed.done)
                {
                    return new ChangeResult().update(addedThings, false, removed.message);
                }
            }

            _changed = true;

            if (hasEventListener(StorageEvent.CHANGE))
                dispatchEvent(new StorageEvent(StorageEvent.CHANGE));

            return new ChangeResult().update(addedThings, true);
        }

        public function compile(file:File, version:Version, features:ClientFeatures):Boolean
        {
            if (!file)
                throw new NullArgumentError("file");

            if (!version)
                throw new NullArgumentError("version");

            if (!_loaded)
                return false;

            var compileFeatures:ClientFeatures = features.clone();
            compileFeatures.applyVersionDefaults(ClientVersion.CURRENT);
            _currentFeatures = compileFeatures;
            _version = ClientVersion.createVersion();

            var tmpFile:File = FileUtil.getDirectory(file).resolvePath("tmp_" + file.name);
            var done:Boolean = true;

            try
            {
                var writer:MetadataWriter = new MetadataWriter6();

                writer.features = compileFeatures;
                writer.open(tmpFile, FileMode.WRITE);
                // Native product write: always 68-section PokeMyth 333 (0x504D4433).
                var writeSignature:uint = ClientVersion.DAT_SIGNATURE;
                writer.writeUnsignedInt(writeSignature);
                _signature = writeSignature;
                if (_version)
                {
                    _version.value = ClientVersion.CURRENT;
                    _version.valueStr = ClientVersion.CURRENT_STR;
                    _version.datSignature = ClientVersion.DAT_SIGNATURE;
                    _version.sprSignature = ClientVersion.SPR_SIGNATURE;
                    _version.otbVersion = ClientVersion.OTB_VERSION;
                    _version.category = ClientVersion.CATEGORY_NEW;
                }

                ensurePokeMyth333Sections();
                var compileDefs:Vector.<CategoryDefinition> = CategoryRegistry.forProfile(DatProfile.POKEMYTH_333);
                var di:uint;
                for (di = 0; di < compileDefs.length; di++)
                {
                    if (compileDefs[di].isDatSection)
                        writer.writeShort(getCategoryCount(compileDefs[di].key));
                }

                for (di = 0; di < compileDefs.length && done; di++)
                {
                    var cDef:CategoryDefinition = compileDefs[di];
                    if (!cDef.isDatSection)
                        continue;

                    var cDict:Dictionary = getCategoryDictionary(cDef.key);
                    var cMax:uint = getCategoryCount(cDef.key);
                    if (cMax < cDef.firstClientId)
                    {
                        continue;
                    }
                    if (hasEventListener(ProgressEvent.PROGRESS))
                    {
                        dispatchEvent(new ProgressEvent(
                                ProgressEvent.PROGRESS,
                                ProgressBarID.METADATA,
                                di,
                                compileDefs.length,
                                "Saving DAT"));
                    }
                    if (cDef.isItemFamily)
                    {
                        if (!writeItemList(writer, cDict, cDef.firstClientId, cMax))
                            done = false;
                    }
                    else if (!writeThingList(writer, cDict, cDef.firstClientId, cMax))
                    {
                        done = false;
                    }
                }

                writer.close();
            }
            catch (error:Error)
            {
                if (error.errorID == 3001)
                    Log.error(Resources.getString("accessDenied"));
                else
                    dispatchEvent(new ErrorEvent(ErrorEvent.ERROR, false, false, error.getStackTrace(), error.errorID));

                done = false;
            }

            if (done)
            {
                var fileName:String = FileUtil.getName(file);

                // Delete old file.
                if (file.exists)
                    file.deleteFile();

                // Rename temporary file
                _file = FileUtil.rename(tmpFile, fileName);
                _changed = false;
                _convertedFromLegacy65 = false;
                _missileMoveIdRemap = null;
            }
            else if (tmpFile.exists)
            {
                tmpFile.deleteFile();
            }

            dispatchEvent(new StorageEvent(StorageEvent.COMPILE));
            dispatchEvent(new StorageEvent(StorageEvent.CHANGE));

            return done;
        }

        public function hasThingType(category:String, id:uint):Boolean
        {
            if (_loaded && category)
            {
                switch (category)
                {
                    case ThingCategory.ITEM:
                        return (_items[id] !== undefined);

                    case ThingCategory.OUTFIT:
                        return (_outfits[id] !== undefined);

                    case ThingCategory.NPC:
                        return (_npcs[id] !== undefined);

                    case ThingCategory.POKEMON:
                        return (_pokemons[id] !== undefined);

                    case ThingCategory.POKEMON_ADDON:
                        return (_pokemonAddons[id] !== undefined);

                    case ThingCategory.POKEMON_COMBAT:
                case ThingCategory.POKEMON_ABILITY:
                        return (_pokemonAbilities[id] !== undefined);

                    case ThingCategory.EFFECT:
                    case ThingCategory.VISUAL_EFFECT:
                        return (_effects[id] !== undefined);

                    case ThingCategory.MISSILE:
                        return (_missiles[id] !== undefined);
                }
                if (ThingCategory.usesExtraStorage(category))
                {
                    var extra:Dictionary = ensureExtraSection(category);
                    return extra[id] !== undefined;
                }
            }

            return false;
        }

        public function getThingType(id:uint, category:String):ThingType
        {
            if (_loaded && category)
            {
                switch (category)
                {
                    case ThingCategory.ITEM:
                        return getItemType(id);

                    case ThingCategory.OUTFIT:
                        return getOutfitType(id);

                    case ThingCategory.NPC:
                        return getNpcType(id);

                    case ThingCategory.POKEMON:
                        return getPokemonType(id);

                    case ThingCategory.POKEMON_ADDON:
                        return getPokemonAddonType(id);

                    case ThingCategory.POKEMON_COMBAT:
                case ThingCategory.POKEMON_ABILITY:
                        return getPokemonAbilityType(id);

                    case ThingCategory.EFFECT:
                    case ThingCategory.VISUAL_EFFECT:
                        return getEffectType(id);

                    case ThingCategory.MISSILE:
                        return getMissileType(id);
                }
                if (ThingCategory.usesExtraStorage(category))
                    return getExtraThingType(id, category);
            }

            return null;
        }

        public function getItemType(id:uint):ThingType
        {
            if (_loaded && id >= MIN_ITEM_ID && id <= _itemsCount && _items[id] !== undefined)
            {
                var thing:ThingType = ThingType(_items[id]);
                if (!ThingUtils.isValid(thing))
                {
                    Log.error(Resources.getString("failedToGetThing", ThingCategory.ITEM, id));
                    thing = ThingUtils.createAlertThing(ThingCategory.ITEM, _settings.getDefaultDuration(ThingCategory.ITEM));
                    thing.id = id;
                }
                return thing;
            }
            return null;
        }

        public function getOutfitType(id:uint):ThingType
        {
            if (_loaded && id >= MIN_OUTFIT_ID && id <= _outfitsCount && _outfits[id] !== undefined)
            {
                var thing:ThingType = ThingType(_outfits[id]);
                if (!ThingUtils.isValid(thing))
                {
                    Log.error(Resources.getString("failedToGetThing", ThingCategory.OUTFIT, id));
                    thing = ThingUtils.createAlertThing(ThingCategory.ITEM, _settings.getDefaultDuration(ThingCategory.ITEM));
                    thing.category = ThingCategory.OUTFIT;
                    thing.id = id;
                }
                return thing;
            }
            return null;
        }

        public function getNpcType(id:uint):ThingType
        {
            if (_loaded && id >= MIN_NPC_ID && id <= _npcsCount && _npcs[id] !== undefined)
            {
                var thing:ThingType = ThingType(_npcs[id]);
                if (!ThingUtils.isValid(thing))
                {
                    Log.error(Resources.getString("failedToGetThing", ThingCategory.NPC, id));
                    thing = ThingUtils.createAlertThing(ThingCategory.ITEM, _settings.getDefaultDuration(ThingCategory.ITEM));
                    thing.category = ThingCategory.NPC;
                    thing.id = id;
                }
                return thing;
            }
            return null;
        }

        public function getEffectType(id:uint):ThingType
        {
            if (_loaded && id >= MIN_EFFECT_ID && id <= _effectsCount && _effects[id] !== undefined)
            {
                var thing:ThingType = ThingType(_effects[id]);
                if (!ThingUtils.isValid(thing))
                {
                    var effectCategory:String = ThingCategory.isPokeMythVersion(_version.value) ? ThingCategory.VISUAL_EFFECT : ThingCategory.EFFECT;
                    Log.error(Resources.getString("failedToGetThing", effectCategory, id));
                    thing = ThingUtils.createAlertThing(ThingCategory.ITEM, _settings.getDefaultDuration(ThingCategory.ITEM));
                    thing.category = effectCategory;
                    thing.id = id;
                }
                return thing;
            }
            return null;
        }

        public function getMissileType(id:uint):ThingType
        {
            if (_loaded && id >= MIN_MISSILE_ID && id <= _missilesCount && _missiles[id] !== undefined)
            {
                var thing:ThingType = ThingType(_missiles[id]);
                if (!ThingUtils.isValid(thing))
                {
                    Log.error(Resources.getString("failedToGetThing", ThingCategory.MISSILE, id));
                    thing = ThingUtils.createAlertThing(ThingCategory.ITEM, _settings.getDefaultDuration(ThingCategory.ITEM));
                    thing.category = ThingCategory.MISSILE;
                    thing.id = id;
                }
                return thing;
            }
            return null;
        }

        public function getPokemonType(id:uint):ThingType
        {
            if (_loaded && id >= MIN_POKEMON_ID && id <= _pokemonsCount && _pokemons[id] !== undefined)
            {
                var thing:ThingType = ThingType(_pokemons[id]);
                if (!ThingUtils.isValid(thing))
                {
                    Log.error(Resources.getString("failedToGetThing", ThingCategory.POKEMON, id));
                    thing = ThingUtils.createAlertThing(ThingCategory.ITEM, _settings.getDefaultDuration(ThingCategory.ITEM));
                    thing.category = ThingCategory.POKEMON;
                    thing.id = id;
                }
                return thing;
            }
            return null;
        }

        public function getPokemonAddonType(id:uint):ThingType
        {
            if (_loaded && id >= MIN_POKEMON_ADDON_ID && id <= _pokemonAddonsCount && _pokemonAddons[id] !== undefined)
            {
                var thing:ThingType = ThingType(_pokemonAddons[id]);
                if (!ThingUtils.isValid(thing))
                {
                    Log.error(Resources.getString("failedToGetThing", ThingCategory.POKEMON_ADDON, id));
                    thing = ThingUtils.createAlertThing(ThingCategory.ITEM, _settings.getDefaultDuration(ThingCategory.ITEM));
                    thing.category = ThingCategory.POKEMON_ADDON;
                    thing.id = id;
                }
                return thing;
            }
            return null;
        }

        public function getPokemonAbilityType(id:uint):ThingType
        {
            if (_loaded && id >= MIN_POKEMON_ABILITY_ID && id <= _pokemonAbilitiesCount && _pokemonAbilities[id] !== undefined)
            {
                var thing:ThingType = ThingType(_pokemonAbilities[id]);
                if (!ThingUtils.isValid(thing))
                {
                    Log.error(Resources.getString("failedToGetThing", ThingCategory.POKEMON_ABILITY, id));
                    thing = ThingUtils.createAlertThing(ThingCategory.ITEM, _settings.getDefaultDuration(ThingCategory.ITEM));
                    thing.category = ThingCategory.POKEMON_COMBAT;
                    thing.id = id;
                }
                return thing;
            }
            return null;
        }

        public function getExtraThingType(id:uint, category:String):ThingType
        {
            if (!_loaded || !ThingCategory.usesExtraStorage(category))
                return null;

            var maxId:uint = extraCount(category);
            var minId:uint = ThingCategory.getMinId(category);
            var list:Dictionary = ensureExtraSection(category);
            if (id >= minId && id <= maxId && list[id] !== undefined)
            {
                var thing:ThingType = ThingType(list[id]);
                if (!ThingUtils.isValid(thing))
                {
                    Log.error(Resources.getString("failedToGetThing", category, id));
                    thing = ThingUtils.createAlertThing(ThingCategory.ITEM, _settings.getDefaultDuration(ThingCategory.ITEM));
                    thing.category = category;
                    thing.id = id;
                }
                return thing;
            }
            return null;
        }

        public function getMinId(category:String):uint
        {
            if (_loaded && ThingCategory.getCategory(category))
                return ThingCategory.getMinId(category);

            return 0;
        }

        public function getMaxId(category:String):uint
        {
            if (_loaded && ThingCategory.getCategory(category))
                return getCategoryCount(category);

            return 0;
        }

        public function getCategoryMaxIds():Object
        {
            var map:Object = {};
            var versionValue:uint = (_version != null) ? _version.value : ClientVersion.CURRENT;
            var categories:Vector.<String> = ThingCategory.getCategoriesForVersion(versionValue);
            for (var i:uint = 0; i < categories.length; i++)
                map[categories[i]] = getCategoryCount(categories[i]);
            return map;
        }

        public function countThings(category:String):uint
        {
            var dict:Dictionary = getCategoryDictionary(category);
            if (!dict)
                return 0;
            var n:uint = 0;
            for each (var thing:ThingType in dict)
            {
                if (thing)
                    n++;
            }
            return n;
        }

        public function getCategoryThingCounts():Object
        {
            var map:Object = {};
            var versionValue:uint = (_version != null) ? _version.value : ClientVersion.CURRENT;
            var categories:Vector.<String> = ThingCategory.getCategoriesForVersion(versionValue);
            for (var i:uint = 0; i < categories.length; i++)
                map[categories[i]] = countThings(categories[i]);
            return map;
        }

        public function mapLegacy65Look(oldCategory:String, oldClientId:uint):Object
        {
            var newCategory:String = CategoryRegistry.migrateKeyFromLegacy65(oldCategory);
            var newId:uint = oldClientId;
            if (oldCategory == ThingCategory.MISSILE_MOVE && _missileMoveIdRemap
                    && _missileMoveIdRemap[oldClientId] !== undefined)
            {
                newId = uint(_missileMoveIdRemap[oldClientId]);
            }
            return { category: newCategory, clientId: newId };
        }

        public function addThingAt(thing:ThingType, category:String, id:uint):ChangeResult
        {
            if (!thing)
                throw new NullArgumentError("thing");
            if (!ThingCategory.getCategory(category))
                throw new ArgumentError(Resources.getString("invalidCategory"));
            if (id == 0)
                return addThing(thing, category);

            var result:ChangeResult = internalReplaceThing(thing, category, id);
            if (result.done)
            {
                _changed = true;
                if (hasEventListener(StorageEvent.CHANGE))
                    dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
            }
            return result;
        }

        public function findThingTypeByProperties(category:String, properties:Vector.<ThingProperty>):Array
        {
            if (!ThingCategory.getCategory(category))
            {
                throw new ArgumentError(Resources.getString("invalidCategory"));
            }

            if (!properties)
            {
                throw new NullArgumentError("properties");
            }

            var result:Array = [];
            if (!_loaded || properties.length == 0)
                return result;

            var list:Dictionary;
            var total:uint;
            var current:uint;

            switch (category)
            {
                case ThingCategory.ITEM:
                    list = _items;
                    total = _itemsCount;
                    current = MIN_ITEM_ID;
                    break;

                case ThingCategory.OUTFIT:
                    list = _outfits;
                    total = _outfitsCount;
                    current = MIN_OUTFIT_ID;
                    break;

                case ThingCategory.NPC:
                    list = _npcs;
                    total = _npcsCount;
                    current = MIN_NPC_ID;
                    break;

                case ThingCategory.POKEMON:
                    list = _pokemons;
                    total = _pokemonsCount;
                    current = MIN_POKEMON_ID;
                    break;

                case ThingCategory.POKEMON_ADDON:
                    list = _pokemonAddons;
                    total = _pokemonAddonsCount;
                    current = MIN_POKEMON_ADDON_ID;
                    break;

                case ThingCategory.POKEMON_COMBAT:
                case ThingCategory.POKEMON_ABILITY:
                    list = _pokemonAbilities;
                    total = _pokemonAbilitiesCount;
                    current = MIN_POKEMON_ABILITY_ID;
                    break;

                case ThingCategory.EFFECT:
                    case ThingCategory.VISUAL_EFFECT:
                    list = _effects;
                    total = _effectsCount;
                    current = MIN_EFFECT_ID;
                    break;

                case ThingCategory.MISSILE:
                    list = _missiles;
                    total = _missilesCount;
                    current = MIN_MISSILE_ID;
                    break;

                default:
                    if (ThingCategory.usesExtraStorage(category))
                    {
                        list = ensureExtraSection(category);
                        total = extraCount(category);
                        current = ThingCategory.getMinId(category);
                    }
                    break;
            }

            if (!list)
                return result;

            var length:uint = properties.length;

            for each (var thing:ThingType in list)
            {
                var equals:Boolean = true;

                for (var i:uint = 0; i < length; i++)
                {

                    var thingProperty:ThingProperty = properties[i];
                    var property:String = thingProperty.property;
                    if (property != null)
                    {
                        if (property == "groups")
                        {
                            if (thingProperty.value != thing.frameGroups.length)
                            {
                                equals = false;
                                break;
                            }
                        }
                        else if (thing.hasOwnProperty(property))
                        {
                            if (property == "marketName" && thing[property] != null && thingProperty.value != null)
                            {
                                var name1:String = StringUtil.toKeyString(String(thingProperty.value));
                                var name2:String = StringUtil.toKeyString(thing[property]);
                                if (name2.indexOf(name1) == -1)
                                {
                                    equals = false;
                                    break;
                                }
                            }
                            else if (thingProperty.value != thing[property])
                            {
                                equals = false;
                                break;
                            }
                        }
                        else
                        {
                            var matchesProperty:Boolean = false;
                            var frameGroup:FrameGroup = thing.getFrameGroup(FrameGroupType.DEFAULT);
                            if (frameGroup && frameGroup.hasOwnProperty(property))
                            {
                                if (thingProperty.value == frameGroup[property])
                                {
                                    matchesProperty = true;
                                }
                            }

                            if (!matchesProperty)
                            {
                                frameGroup = thing.getFrameGroup(FrameGroupType.WALKING);
                                if (frameGroup && frameGroup.hasOwnProperty(property))
                                {
                                    if (thingProperty.value == frameGroup[property])
                                    {
                                        matchesProperty = true;
                                    }
                                }
                            }

                            if (!matchesProperty)
                            {
                                equals = false;
                                break;
                            }
                        }
                    }
                }

                if (equals)
                {
                    if (!ThingUtils.isValid(thing))
                    {
                        var id:uint = thing.id;
                        thing = ThingUtils.createAlertThing(ThingCategory.EFFECT, _settings.getDefaultDuration(ThingCategory.EFFECT));
                        thing.id = id;
                    }
                    result.push(thing);
                }

                // Throttle progress events to every 100 items to prevent UI freeze
                if (current % 100 == 0 && this.hasEventListener(ProgressEvent.PROGRESS))
                {
                    dispatchEvent(new ProgressEvent(ProgressEvent.PROGRESS, ProgressBarID.FIND, current, total, "Searching"));
                }
                current++;
            }
            return result;
        }

        public function unload():void
        {
            var event:StorageEvent = new StorageEvent(StorageEvent.UNLOADING, false, true);
            dispatchEvent(event);

            if (event.isDefaultPrevented())
                return;

            _file = null;
            _items = null;
            _itemsCount = 0;
            _outfits = null;
            _outfitsCount = 0;
            _npcs = null;
            _npcsCount = 0;
            _pokemons = null;
            _pokemonsCount = 0;
            _pokemonAddons = null;
            _pokemonAddonsCount = 0;
            _pokemonAbilities = null;
            _pokemonAbilitiesCount = 0;
            _effects = null;
            _effectsCount = 0;
            _missiles = null;
            _missilesCount = 0;
            resetExtraSections();
            _swapUndo = null;
            _convertedFromLegacy65 = false;
            _missileMoveIdRemap = null;
            _signature = 0;
            _changed = false;
            _loaded = false;

            dispatchEvent(new StorageEvent(StorageEvent.UNLOAD));
            dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
        }

        public function invalidate():void
        {
            if (!_changed)
            {
                _changed = true;

                if (hasEventListener(StorageEvent.CHANGE))
                    dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
            }
        }

        /**
         * Promote an imported classic catalog to the native 68-section
         * PokeMyth 333 in-memory model. Compile writes 0x504D4433.
         */
        public function promoteToPokeMyth333():Boolean
        {
            if (!_loaded)
                return false;

            var alreadyNative:Boolean = ThingCategory.isPokeMythVersion(_version ? _version.value : 0)
                    && _signature == ClientVersion.DAT_SIGNATURE;
            if (alreadyNative)
                return false;

            ensurePokeMyth333Sections();
            _signature = ClientVersion.DAT_SIGNATURE;
            if (!ClientVersion.isCurrent(_version ? _version.value : 0))
                _version = ClientVersion.createVersion();
            else if (_version)
                _version.datSignature = ClientVersion.DAT_SIGNATURE;
            _changed = true;
            return true;
        }

        // --------------------------------------
        // Intenal
        // --------------------------------------

        /**
         * @return The ChangeResult returns the thing added.
         */
        otlib_internal function internalAddThing(thing:ThingType, category:String, result:ChangeResult = null):ChangeResult
        {
            result = result ? result : new ChangeResult();

            var id:int;
            switch (category)
            {
                case ThingCategory.ITEM:
                    id = ++_itemsCount;
                    _items[id] = thing;
                    break;

                case ThingCategory.OUTFIT:
                    id = ++_outfitsCount;
                    _outfits[id] = thing;
                    break;

                case ThingCategory.NPC:
                    id = ++_npcsCount;
                    _npcs[id] = thing;
                    break;

                case ThingCategory.POKEMON:
                    id = ++_pokemonsCount;
                    _pokemons[id] = thing;
                    break;

                case ThingCategory.POKEMON_ADDON:
                    id = ++_pokemonAddonsCount;
                    _pokemonAddons[id] = thing;
                    break;

                case ThingCategory.POKEMON_COMBAT:
                case ThingCategory.POKEMON_ABILITY:
                    id = ++_pokemonAbilitiesCount;
                    _pokemonAbilities[id] = thing;
                    break;

                case ThingCategory.EFFECT:
                    case ThingCategory.VISUAL_EFFECT:
                    id = ++_effectsCount;
                    _effects[id] = thing;
                    break;

                case ThingCategory.MISSILE:
                    id = ++_missilesCount;
                    _missiles[id] = thing;
                    break;

                default:
                    if (!ThingCategory.usesExtraStorage(category))
                        return result.update(null, false, Resources.getString("invalidCategory"));
                    var extraAdd:Dictionary = ensureExtraSection(category);
                    id = extraCount(category) + 1;
                    if (id < ThingCategory.getMinId(category))
                        id = ThingCategory.getMinId(category);
                    extraAdd[id] = thing;
                    setExtraCount(category, id);
                    break;
            }

            thing.category = category;
            thing.id = id;
            return result.update([thing], true);
        }

        /**
         * @return The property <code>list</code> of ChangeResult is an Array of ThingType.
         */
        otlib_internal function internalAddThings(things:Vector.<ThingType>, result:ChangeResult = null):ChangeResult
        {
            result = result ? result : new ChangeResult();

            var addedList:Array = [];
            var length:uint = things.length;

            for (var i:uint = 0; i < length; i++)
            {
                var thing:ThingType = things[i];
                if (!thing)
                    continue;

                var added:ChangeResult = internalAddThing(thing, thing.category, CHANGE_RESULT_HELPER);
                if (!added.done)
                {
                    var message:String = Resources.getString(
                            "failedToAdd",
                            Resources.getString(thing.category),
                            getMaxId(thing.category) + 1);
                    return result.update(addedList, false, message + File.lineEnding + result.message);
                }
                addedList[i] = thing;
            }
            return result.update(addedList, true);
        }

        /**
         * @return The property <code>list</code> of ChangeResult is an Array of ThingType.
         */
        otlib_internal function internalReplaceThing(thing:ThingType, category:String, replaceId:uint, result:ChangeResult = null):ChangeResult
        {
            result = result ? result : new ChangeResult();

            var thingReplaced:ThingType;
            switch (category)
            {
                case ThingCategory.ITEM:
                    thingReplaced = _items[replaceId];
                    _items[replaceId] = thing;
                    if (replaceId > _itemsCount)
                        _itemsCount = replaceId;
                    break;

                case ThingCategory.OUTFIT:
                    thingReplaced = _outfits[replaceId];
                    _outfits[replaceId] = thing;
                    if (replaceId > _outfitsCount)
                        _outfitsCount = replaceId;
                    break;

                case ThingCategory.NPC:
                    thingReplaced = _npcs[replaceId];
                    _npcs[replaceId] = thing;
                    if (replaceId > _npcsCount)
                        _npcsCount = replaceId;
                    break;

                case ThingCategory.POKEMON:
                    thingReplaced = _pokemons[replaceId];
                    _pokemons[replaceId] = thing;
                    if (replaceId > _pokemonsCount)
                        _pokemonsCount = replaceId;
                    break;

                case ThingCategory.POKEMON_ADDON:
                    thingReplaced = _pokemonAddons[replaceId];
                    _pokemonAddons[replaceId] = thing;
                    if (replaceId > _pokemonAddonsCount)
                        _pokemonAddonsCount = replaceId;
                    break;

                case ThingCategory.POKEMON_COMBAT:
                case ThingCategory.POKEMON_ABILITY:
                    thingReplaced = _pokemonAbilities[replaceId];
                    _pokemonAbilities[replaceId] = thing;
                    if (replaceId > _pokemonAbilitiesCount)
                        _pokemonAbilitiesCount = replaceId;
                    break;

                case ThingCategory.EFFECT:
                    case ThingCategory.VISUAL_EFFECT:
                    thingReplaced = _effects[replaceId];
                    _effects[replaceId] = thing;
                    if (replaceId > _effectsCount)
                        _effectsCount = replaceId;
                    break;

                case ThingCategory.MISSILE:
                    thingReplaced = _missiles[replaceId];
                    _missiles[replaceId] = thing;
                    if (replaceId > _missilesCount)
                        _missilesCount = replaceId;
                    break;

                default:
                    if (!ThingCategory.usesExtraStorage(category))
                        return result.update(null, false, Resources.getString("invalidCategory"));
                    var extraReplace:Dictionary = ensureExtraSection(category);
                    thingReplaced = extraReplace[replaceId];
                    extraReplace[replaceId] = thing;
                    if (replaceId > extraCount(category))
                        setExtraCount(category, replaceId);
                    break;
            }

            thing.category = category;
            thing.id = replaceId;
            return result.update([thingReplaced], true);
        }

        /**
         * @return The ChangeResult returns a vector with the replaced ThingType.
         */
        otlib_internal function internalReplaceThings(things:Vector.<ThingType>, result:ChangeResult = null):ChangeResult
        {
            result = result ? result : new ChangeResult();

            var replacedList:Array = [];
            var length:uint = things.length;

            for (var i:uint = 0; i < length; i++)
            {
                var thing:ThingType = things[i];
                if (!thing)
                    continue;

                var replaced:ChangeResult = internalReplaceThing(thing,
                        thing.category,
                        thing.id,
                        CHANGE_RESULT_HELPER);
                if (!replaced.done)
                {
                    var message:String = Resources.getString(
                            "failedToReplace",
                            Resources.getString(thing.category),
                            thing.id);
                    return result.update(replacedList, false, message + File.lineEnding + result.message);
                }
                replacedList[i] = replaced.list[0];
            }
            return result.update(replacedList, true);
        }

        /**
         * @return The ChangeResult returns the thing removed.
         */
        otlib_internal function internalRemoveThing(id:uint, category:String, result:ChangeResult = null):ChangeResult
        {
            result = result ? result : new ChangeResult();

            var removedThing:ThingType;

            var duration:uint = _settings.getDefaultDuration(category);
            if (category == ThingCategory.ITEM)
            {
                removedThing = _items[id];

                if (id == _itemsCount && id != MIN_ITEM_ID)
                {
                    delete _items[id];
                    _itemsCount = Math.max(0, _itemsCount - 1);
                }
                else
                {
                    _items[id] = ThingType.create(id, category, _currentFeatures.frameGroups, duration);
                }
            }
            else if (category == ThingCategory.OUTFIT)
            {
                removedThing = _outfits[id];

                if (id == _outfitsCount && id != MIN_OUTFIT_ID)
                {
                    delete _outfits[id];
                    _outfitsCount = Math.max(0, _outfitsCount - 1);
                }
                else
                {
                    _outfits[id] = ThingType.create(id, category, _currentFeatures.frameGroups, duration);
                }
            }
            else if (category == ThingCategory.NPC)
            {
                removedThing = _npcs[id];

                if (id == _npcsCount && id != MIN_NPC_ID)
                {
                    delete _npcs[id];
                    _npcsCount = Math.max(0, _npcsCount - 1);
                }
                else
                {
                    _npcs[id] = ThingType.create(id, category, _currentFeatures.frameGroups, duration);
                }
            }
            else if (category == ThingCategory.POKEMON)
            {
                removedThing = _pokemons[id];

                if (id == _pokemonsCount && id != MIN_POKEMON_ID)
                {
                    delete _pokemons[id];
                    _pokemonsCount = Math.max(0, _pokemonsCount - 1);
                }
                else
                {
                    _pokemons[id] = ThingType.create(id, category, _currentFeatures.frameGroups, duration);
                }
            }
            else if (category == ThingCategory.POKEMON_ADDON)
            {
                removedThing = _pokemonAddons[id];

                if (id == _pokemonAddonsCount && id != MIN_POKEMON_ADDON_ID)
                {
                    delete _pokemonAddons[id];
                    _pokemonAddonsCount = Math.max(0, _pokemonAddonsCount - 1);
                }
                else
                {
                    _pokemonAddons[id] = ThingType.create(id, category, _currentFeatures.frameGroups, duration);
                }
            }
            else if (category == ThingCategory.POKEMON_COMBAT || category == ThingCategory.POKEMON_ABILITY)
            {
                removedThing = _pokemonAbilities[id];

                if (id == _pokemonAbilitiesCount && id != MIN_POKEMON_ABILITY_ID)
                {
                    delete _pokemonAbilities[id];
                    _pokemonAbilitiesCount = Math.max(0, _pokemonAbilitiesCount - 1);
                }
                else
                {
                    _pokemonAbilities[id] = ThingType.create(id, category, _currentFeatures.frameGroups, duration);
                }
            }
            else if (category == ThingCategory.EFFECT || category == ThingCategory.VISUAL_EFFECT)
            {
                removedThing = _effects[id];

                if (id == _effectsCount && id != MIN_EFFECT_ID)
                {
                    delete _effects[id];
                    _effectsCount = Math.max(0, _effectsCount - 1);
                }
                else
                {
                    _effects[id] = ThingType.create(id, category, _currentFeatures.frameGroups, duration);
                }
            }
            else if (category == ThingCategory.MISSILE)
            {
                removedThing = _missiles[id];

                if (id == _missilesCount && id != MIN_MISSILE_ID)
                {
                    delete _missiles[id];
                    _missilesCount = Math.max(0, _missilesCount - 1);
                }
                else
                {
                    _missiles[id] = ThingType.create(id, category, _currentFeatures.frameGroups, duration);
                }
            }
            else if (ThingCategory.usesExtraStorage(category))
            {
                var extraRemove:Dictionary = ensureExtraSection(category);
                var extraMax:uint = extraCount(category);
                var extraMin:uint = ThingCategory.getMinId(category);
                if (extraMin < 1)
                    extraMin = 1;
                removedThing = extraRemove[id];

                if (id == extraMax && extraMax > extraMin)
                {
                    delete extraRemove[id];
                    setExtraCount(category, extraMax - 1);
                }
                else
                {
                    extraRemove[id] = ThingType.create(id, category, _currentFeatures.frameGroups, duration);
                    if (extraCount(category) < extraMin)
                        setExtraCount(category, extraMin);
                }
            }

            return result.update([removedThing], true);
        }

        /**
         * @return The ChangeResult returns a vector with the removed ThingType.
         */
        otlib_internal function internalRemoveThings(things:Vector.<uint>, category:String, result:ChangeResult = null):ChangeResult
        {
            result = result ? result : new ChangeResult();

            var removedList:Array = [];
            var length:uint = things.length;

            // Removes last thing first
            things.sort(Array.NUMERIC | Array.DESCENDING);

            for (var i:uint = 0; i < length; i++)
            {
                var removed:ChangeResult = internalRemoveThing(things[i], category, CHANGE_RESULT_HELPER);
                if (!removed.done)
                {
                    var message:String = Resources.getString(
                            "failedToRemove",
                            Resources.getString(category),
                            things[i]);
                    return result.update(removedList, false, message + File.lineEnding + removed.message);
                }
                removedList[i] = removed.list[0];
            }
            return result.update(removedList, true);
        }

        // --------------------------------------
        // Protected
        // --------------------------------------

        protected function readBytes(reader:MetadataReader):void
        {

            if (reader.bytesAvailable < MetadataFilePosition.CLASSIC_HEADER_SIZE)
                throw new ArgumentError("Not enough data.");

            resetCategoryDictionaries();

            if (!loadDatFromReader(reader))
                throw new Error(Resources.getString("invalidDatFormat"));
        }

        private function resetCategoryDictionaries():void
        {
            _items = new Dictionary();
            _outfits = new Dictionary();
            _npcs = new Dictionary();
            _pokemons = new Dictionary();
            _pokemonAddons = new Dictionary();
            _pokemonAbilities = new Dictionary();
            _effects = new Dictionary();
            _missiles = new Dictionary();
            _convertedFromLegacy65 = false;
            _missileMoveIdRemap = null;
            resetExtraSections();
        }

        private function resetExtraSections():void
        {
            _extraSections = new Dictionary();
            _extraCounts = new Dictionary();
            var leaves:Vector.<String> = CategoryRegistry.extraSectionKeys(DatProfile.POKEMYTH_333);
            for (var i:uint = 0; i < leaves.length; i++)
                ensureExtraSection(leaves[i]);
        }

        /**
         * Empty extra-section leaves get the same ID 1 stub as Outfit/NPC.
         * @return true if at least one placeholder was created.
         */
        private function ensureItemFamilyLeafPlaceholders():Boolean
        {
            var added:Boolean = false;
            var frameGroups:Boolean = _currentFeatures ? _currentFeatures.frameGroups : false;
            var leaves:Vector.<String> = CategoryRegistry.extraSectionKeys(DatProfile.POKEMYTH_333);
            for (var i:uint = 0; i < leaves.length; i++)
            {
                var key:String = leaves[i];
                if (extraCount(key) > 0)
                    continue;
                var id:uint = ThingCategory.getMinId(key);
                if (id < 1)
                    id = 1;
                var dict:Dictionary = ensureExtraSection(key);
                dict[id] = ThingType.create(id, key, frameGroups, _settings.getDefaultDuration(key));
                setExtraCount(key, id);
                added = true;
            }
            return added;
        }

        private function ensureExtraSection(key:String):Dictionary
        {
            if (!_extraSections)
                _extraSections = new Dictionary();
            if (!_extraCounts)
                _extraCounts = new Dictionary();
            if (!_extraSections[key])
                _extraSections[key] = new Dictionary();
            if (_extraCounts[key] === undefined)
                _extraCounts[key] = uint(0);
            return _extraSections[key] as Dictionary;
        }

        private function extraCount(key:String):uint
        {
            ensureExtraSection(key);
            return uint(_extraCounts[key]);
        }

        private function setExtraCount(key:String, value:uint):void
        {
            ensureExtraSection(key);
            _extraCounts[key] = value;
        }

        private function applySectionCounts(counts:Vector.<uint>, keys:Vector.<String> = null):void
        {
            if (!keys)
                keys = CategoryRegistry.sectionKeys(DatProfile.POKEMYTH_333);
            for (var i:uint = 0; i < keys.length; i++)
            {
                var n:uint = (counts && i < counts.length) ? counts[i] : 0;
                setCategoryCount(keys[i], n);
            }
        }

        private function setCategoryCount(key:String, value:uint):void
        {
            switch (key)
            {
                case ThingCategory.ITEM:
                    _itemsCount = value;
                    return;
                case ThingCategory.OUTFIT:
                    _outfitsCount = value;
                    return;
                case ThingCategory.NPC:
                    _npcsCount = value;
                    return;
                case ThingCategory.POKEMON:
                    _pokemonsCount = value;
                    return;
                case ThingCategory.POKEMON_ADDON:
                    _pokemonAddonsCount = value;
                    return;
                case ThingCategory.POKEMON_COMBAT:
                case ThingCategory.POKEMON_ABILITY:
                    _pokemonAbilitiesCount = value;
                    return;
                case ThingCategory.EFFECT:
                case ThingCategory.VISUAL_EFFECT:
                    _effectsCount = value;
                    return;
                case ThingCategory.MISSILE:
                    _missilesCount = value;
                    return;
            }
            if (ThingCategory.usesExtraStorage(key))
                setExtraCount(key, value);
        }

        private function readClassicHeader(reader:MetadataReader):void
        {
            _signature = reader.readSignature();
            _itemsCount = reader.readClassicItemsCount();
            _outfitsCount = reader.readClassicOutfitsCount();
            _effectsCount = reader.readClassicEffectsCount();
            _missilesCount = reader.readClassicMissilesCount();
            _npcsCount = 0;
            _pokemonsCount = 0;
            _pokemonAddonsCount = 0;
            _pokemonAbilitiesCount = 0;
        }

        private function getCategoryCount(key:String):uint
        {
            switch (key)
            {
                case ThingCategory.ITEM: return _itemsCount;
                case ThingCategory.OUTFIT: return _outfitsCount;
                case ThingCategory.NPC: return _npcsCount;
                case ThingCategory.POKEMON: return _pokemonsCount;
                case ThingCategory.POKEMON_ADDON: return _pokemonAddonsCount;
                case ThingCategory.POKEMON_COMBAT:
                case ThingCategory.POKEMON_ABILITY: return _pokemonAbilitiesCount;
                case ThingCategory.EFFECT:
                case ThingCategory.VISUAL_EFFECT: return _effectsCount;
                case ThingCategory.MISSILE: return _missilesCount;
            }
            if (ThingCategory.usesExtraStorage(key))
                return extraCount(key);
            return 0;
        }

        /** Load category bodies in registry order for the given DAT profile. */
        private function loadCategoriesFromProfile(reader:MetadataReader, profile:String):Boolean
        {
            var defs:Vector.<CategoryDefinition> = CategoryRegistry.forProfile(profile);
            for (var i:uint = 0; i < defs.length; i++)
            {
                var def:CategoryDefinition = defs[i];
                if (!def.isDatSection)
                    continue;

                var dict:Dictionary = getCategoryDictionary(def.key);
                if (!dict)
                    return false;

                if (!loadThingTypeList(reader, dict, def.firstClientId, getCategoryCount(def.key), def.key))
                    return false;
            }
            return true;
        }

        private function loadCategoriesFromKeys(reader:MetadataReader, keys:Vector.<String>):Boolean
        {
            for (var i:uint = 0; i < keys.length; i++)
            {
                var key:String = keys[i];
                var dict:Dictionary = getCategoryDictionary(key);
                if (!dict)
                    return false;
                var minId:uint = ThingCategory.getMinId(key);
                if (key == ThingCategory.HELD || key == ThingCategory.MISSILE_MOVE
                        || key == ThingCategory.POKEMON_MOVEMENT)
                    minId = 1;
                if (!loadThingTypeList(reader, dict, minId, getCategoryCount(key), key))
                    return false;
            }
            return true;
        }

        private function loadPokeMyth333Categories(reader:MetadataReader):Boolean
        {
            return loadCategoriesFromProfile(reader, DatProfile.POKEMYTH_333);
        }

        private function loadPokeMythLegacy65Categories(reader:MetadataReader):Boolean
        {
            return loadCategoriesFromKeys(reader, CategoryRegistry.legacy65SectionKeys());
        }

        /** IMPORT-ONLY: 4-section classic Tibia DAT body. Never written. */
        private function loadClassicCategories(reader:MetadataReader):Boolean
        {
            return loadCategoriesFromProfile(reader, DatProfile.CLASSIC_4);
        }

        /**
         * Signature policy:
         *   0x504D4433 (native, 68 sections) — required layout; reject mismatches.
         *   0x504D4133 (previous 65-section native) — one-shot convert into 68 sections.
         *   Other PokeMyth catalogs are rejected (no long-term multi-version reader).
         * Classic 4-section catalogs stay import-only.
         */
        private function loadDatFromReader(reader:MetadataReader):Boolean
        {
            reader.position = 0;
            if (reader.bytesAvailable < 4)
                return false;

            var sig:uint = reader.readSignature();
            reader.position = 0;

            if (ClientVersion.isRejectedPokeMythDatSignature(sig))
            {
                throw new Error(Resources.getString(
                    "datSignatureRejected",
                    sig.toString(16).toUpperCase()));
            }

            if (sig == ClientVersion.DAT_SIGNATURE)
            {
                if (!tryLoadPokeMythNativeFormat(reader))
                {
                    throw new Error(Resources.getString(
                        "datSignatureSectionCountMismatch",
                        sig.toString(16).toUpperCase(),
                        String(ClientVersion.DAT_SECTION_COUNT)));
                }
                return true;
            }

            if (sig == ClientVersion.LEGACY65_DAT_SIGNATURE)
            {
                if (!tryLoadPokeMythLegacy65Format(reader))
                {
                    throw new Error(Resources.getString(
                        "datSignatureSectionCountMismatch",
                        sig.toString(16).toUpperCase(),
                        String(ClientVersion.LEGACY65_DAT_SECTION_COUNT)));
                }
                return true;
            }

            if (tryLoadClassicFormat(reader))
                return true;

            return false;
        }

        private function tryLoadPokeMythNativeFormat(reader:MetadataReader):Boolean
        {
            try
            {
                reader.position = 0;
                if (reader.bytesAvailable < MetadataFilePosition.HEADER_SIZE)
                    return false;

                resetCategoryDictionaries();
                var sig:uint = reader.readSignature();
                if (sig != ClientVersion.DAT_SIGNATURE)
                    return false;

                applySectionCounts(reader.readSectionCounts(ClientVersion.DAT_SECTION_COUNT));
                _signature = sig;

                if (!loadPokeMyth333Categories(reader))
                    return false;

                if (reader.bytesAvailable != 0)
                {
                    Log.debug("tryLoadPokeMythNative: leftover bytes=" + reader.bytesAvailable);
                    return false;
                }

                return true;
            }
            catch (error:Error)
            {
                Log.debug("tryLoadPokeMythNative: " + error.message);
                return false;
            }
            return false;
        }

        /**
         * One-shot convert of the previous 65-section 0x504D4133 catalog.
         * Thing bodies are copied old key → new key. Missile Legacy+Move merge into General.
         */
        private function tryLoadPokeMythLegacy65Format(reader:MetadataReader):Boolean
        {
            try
            {
                reader.position = 0;
                if (reader.bytesAvailable < MetadataFilePosition.LEGACY65_HEADER_SIZE)
                    return false;

                resetCategoryDictionaries();
                var sig:uint = reader.readSignature();
                if (sig != ClientVersion.LEGACY65_DAT_SIGNATURE)
                    return false;

                var keys:Vector.<String> = CategoryRegistry.legacy65SectionKeys();
                applySectionCounts(reader.readSectionCounts(ClientVersion.LEGACY65_DAT_SECTION_COUNT), keys);

                if (!loadPokeMythLegacy65Categories(reader))
                    return false;

                if (reader.bytesAvailable != 0)
                {
                    Log.debug("tryLoadPokeMythLegacy65: leftover bytes=" + reader.bytesAvailable);
                    return false;
                }

                convertLegacy65CatalogToNative();
                return true;
            }
            catch (error:Error)
            {
                Log.debug("tryLoadPokeMythLegacy65: " + error.message);
                return false;
            }
            return false;
        }

        private function convertLegacy65CatalogToNative():void
        {
            relabelDictionary(_pokemonAbilities, ThingCategory.POKEMON_COMBAT);
            renameExtraSection(ThingCategory.POKEMON_MOVEMENT, ThingCategory.POKEMON_FLY);
            renameExtraSection(ThingCategory.HELD, ThingCategory.HELD_X);
            mergeMissileMoveIntoGeneral();
            ensurePokeMyth333Sections();
            _signature = ClientVersion.DAT_SIGNATURE;
            _convertedFromLegacy65 = true;
            if (_version)
            {
                _version.value = ClientVersion.CURRENT;
                _version.valueStr = ClientVersion.CURRENT_STR;
                _version.datSignature = ClientVersion.DAT_SIGNATURE;
                _version.sprSignature = ClientVersion.SPR_SIGNATURE;
                _version.otbVersion = ClientVersion.OTB_VERSION;
                _version.category = ClientVersion.CATEGORY_NEW;
            }
            _changed = true;
            Log.info("Converted PokeMyth DAT 0x504D4133 (65 sections) to native 0x504D4433 ("
                + ClientVersion.DAT_SECTION_COUNT + " sections). Compile to write the new catalog.");
        }

        private function relabelDictionary(list:Dictionary, newKey:String):void
        {
            if (!list)
                return;
            for each (var thing:ThingType in list)
            {
                if (thing)
                    thing.category = newKey;
            }
        }

        private function renameExtraSection(oldKey:String, newKey:String):void
        {
            ensureExtraSection(oldKey);
            var src:Dictionary = _extraSections[oldKey] as Dictionary;
            var count:uint = extraCount(oldKey);
            if (oldKey != newKey)
            {
                _extraSections[newKey] = src ? src : new Dictionary();
                _extraCounts[newKey] = count;
                delete _extraSections[oldKey];
                delete _extraCounts[oldKey];
            }
            relabelDictionary(_extraSections[newKey] as Dictionary, newKey);
        }

        private function mergeMissileMoveIntoGeneral():void
        {
            _missileMoveIdRemap = new Dictionary();
            var src:Dictionary = ensureExtraSection(ThingCategory.MISSILE_MOVE);
            var srcMax:uint = extraCount(ThingCategory.MISSILE_MOVE);
            if (!_missiles)
                _missiles = new Dictionary();
            var destId:uint = _missilesCount;
            for (var id:uint = 1; id <= srcMax; id++)
            {
                var thing:ThingType = src[id] as ThingType;
                if (!thing)
                    continue;
                destId++;
                thing.category = ThingCategory.MISSILE;
                thing.id = destId;
                _missiles[destId] = thing;
                _missileMoveIdRemap[id] = destId;
            }
            _missilesCount = destId;
            delete _extraSections[ThingCategory.MISSILE_MOVE];
            delete _extraCounts[ThingCategory.MISSILE_MOVE];
        }

        /** IMPORT-ONLY: 4-section classic Tibia DAT. Destination catalogs are promoted after load. */
        private function tryLoadClassicFormat(reader:MetadataReader):Boolean
        {
            try
            {
                reader.position = 0;
                resetCategoryDictionaries();
                readClassicHeader(reader);

                if (!loadClassicCategories(reader))
                    return false;

                if (reader.bytesAvailable != 0)
                {
                    Log.debug("tryLoadClassic: leftover bytes=" + reader.bytesAvailable);
                    return false;
                }

                return true;
            }
            catch (error:Error)
            {
                Log.debug("tryLoadClassic: " + error.message);
                return false;
            }
            return false;
        }

        private function ensurePokeMyth333Sections():void
        {
            ensureStubSections();
            if (!_npcs)
                _npcs = new Dictionary();
            if (_npcsCount < MIN_NPC_ID)
                _npcsCount = MIN_NPC_ID;
            if (!_npcs[_npcsCount])
                _npcs[_npcsCount] = ThingType.create(_npcsCount, ThingCategory.NPC, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.NPC));

            if (!_pokemons)
                _pokemons = new Dictionary();
            if (_pokemonsCount < MIN_POKEMON_ID)
                _pokemonsCount = MIN_POKEMON_ID;
            if (!_pokemons[_pokemonsCount])
                _pokemons[_pokemonsCount] = ThingType.create(_pokemonsCount, ThingCategory.POKEMON, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.POKEMON));

            ensureItemFamilyLeafPlaceholders();
        }

        private function ensureStubSections():void
        {
            if (!_pokemonAddons)
                _pokemonAddons = new Dictionary();
            if (_pokemonAddonsCount < MIN_POKEMON_ADDON_ID)
                _pokemonAddonsCount = MIN_POKEMON_ADDON_ID;
            if (!_pokemonAddons[_pokemonAddonsCount])
                _pokemonAddons[_pokemonAddonsCount] = ThingType.create(_pokemonAddonsCount, ThingCategory.POKEMON_ADDON, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.POKEMON_ADDON));

            if (!_pokemonAbilities)
                _pokemonAbilities = new Dictionary();
            if (_pokemonAbilitiesCount < MIN_POKEMON_ABILITY_ID)
                _pokemonAbilitiesCount = MIN_POKEMON_ABILITY_ID;
            if (!_pokemonAbilities[_pokemonAbilitiesCount])
                _pokemonAbilities[_pokemonAbilitiesCount] = ThingType.create(_pokemonAbilitiesCount, ThingCategory.POKEMON_COMBAT, _currentFeatures.frameGroups, _settings.getDefaultDuration(ThingCategory.POKEMON_COMBAT));
        }

        protected function loadThingTypeList(reader:MetadataReader,
                list:Dictionary,
                minID:uint,
                maxID:uint,
                category:String):Boolean
        {
            for (var id:uint = minID; id <= maxID; id++)
            {
                var thing:ThingType = new ThingType();
                thing.id = id;
                thing.category = category;

                if (!reader.readProperties(thing))
                    continue;

                if (!reader.readTexturePatterns(thing))
                    continue;

                list[id] = thing;
            }
            return true;
        }

        protected function writeThingList(writer:MetadataWriter,
                list:Dictionary,
                minId:uint,
                maxId:uint):Boolean
        {
            for (var id:uint = minId; id <= maxId; id++)
            {
                var thing:ThingType = list[id];
                if (thing)
                {

                    if (!writer.writeProperties(thing))
                        return false;

                    if (!writer.writeTexturePatterns(thing))
                        return false;

                }
                else
                {
                    writer.writeByte(ThingSerializer.LAST_FLAG); // Close flags
                }
            }

            return true;
        }

        protected function writeItemList(writer:MetadataWriter,
                list:Dictionary,
                minId:uint,
                maxId:uint):Boolean
        {
            var total:uint = maxId >= minId ? (maxId - minId + 1) : 0;
            for (var id:uint = minId; id <= maxId; id++)
            {
                var item:ThingType = list[id];
                if (item)
                {
                    if (!writer.writeItemProperties(item))
                    {
                        Log.error("Failed to write item properties: " + item.category + " " + id);
                        return false;
                    }

                    if (!writer.writeTexturePatterns(item))
                    {
                        Log.error("Failed to write item textures: " + item.category + " " + id);
                        return false;
                    }
                }
                else
                {
                    writer.writeByte(ThingSerializer.LAST_FLAG); // Close flags
                }

                if (total > 1000 && ((id - minId) % 500 == 0) && hasEventListener(ProgressEvent.PROGRESS))
                {
                    dispatchEvent(new ProgressEvent(
                            ProgressEvent.PROGRESS,
                            ProgressBarID.METADATA,
                            id - minId + 1,
                            total,
                            "Saving DAT"));
                }
            }

            return true;
        }

        // --------------------------------------------------------------------------
        // STATIC
        // --------------------------------------------------------------------------

        public static const MIN_ITEM_ID:uint = 100;
        public static const MIN_OUTFIT_ID:uint = 1;
        public static const MIN_NPC_ID:uint = 1;
        public static const MIN_POKEMON_ID:uint = 1;
        public static const MIN_POKEMON_ADDON_ID:uint = 1;
        public static const MIN_POKEMON_ABILITY_ID:uint = 1;
        public static const MIN_EFFECT_ID:uint = 1;
        public static const MIN_MISSILE_ID:uint = 1;
        private static const CHANGE_RESULT_HELPER:ChangeResult = new ChangeResult();
    }
}
