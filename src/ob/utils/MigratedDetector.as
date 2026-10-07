package ob.utils
{
    import flash.utils.getTimer;

    import otlib.resources.Resources;
    import otlib.sprites.SpriteStorage;
    import otlib.things.ThingCategory;
    import otlib.things.ThingType;
    import otlib.things.ThingTypeStorage;

    /**
     * Time-sliced Detect migrated job. One index covers every destination leaf and every
     * reference category is probed against it. The optional realigned pass only runs for
     * reference objects left unmatched in pixel-align categories.
     */
    public final class MigratedDetector
    {
        private static const PHASE_INDEX:uint = 0;
        private static const PHASE_PROBE:uint = 1;
        private static const PHASE_REALIGNED_INDEX:uint = 2;
        private static const PHASE_REALIGNED_PROBE:uint = 3;
        private static const PHASE_DONE:uint = 4;

        private static const MAX_LISTED_MATCHES:uint = 5000;

        public var cancelled:Boolean;

        private var _refThings:ThingTypeStorage;
        private var _destThings:ThingTypeStorage;
        private var _refCache:SpriteHashCache;
        private var _destCache:SpriteHashCache;
        private var _store:MigratedHideStore;
        private var _refCategories:Vector.<String>;
        private var _destCategories:Vector.<String>;
        private var _includeRealigned:Boolean;

        private var _phase:uint;
        private var _processed:uint;
        private var _total:uint;

        private var _categories:Vector.<String>;
        private var _categoryPos:uint;
        private var _categoryOpen:Boolean;
        private var _nextId:uint;
        private var _lastId:uint;
        private var _currentCategory:String;
        private var _currentId:uint;

        private var _exactIndex:Object = {};
        private var _realignedIndex:Object = {};
        private var _matchedKeys:Object = {};
        private var _unmatchedCategories:Vector.<String> = new Vector.<String>();
        private var _unmatchedIds:Vector.<uint> = new Vector.<uint>();
        private var _unmatchedPos:uint;

        private var _marks:Object = {};
        private var _markOrder:Vector.<String> = new Vector.<String>();
        private var _exactByRef:Object = {};
        private var _realignedByRef:Object = {};
        private var _byDestFamily:Object = {};
        private var _destFamilyOrder:Vector.<String> = new Vector.<String>();
        private var _matchLines:Array = [];
        private var _exactCount:uint;
        private var _realignedCount:uint;
        private var _skippedMarked:uint;
        private var _duplicates:uint;

        public function MigratedDetector(refThings:ThingTypeStorage,
                refSprites:SpriteStorage,
                refVersion:uint,
                destThings:ThingTypeStorage,
                destSprites:SpriteStorage,
                destVersion:uint,
                store:MigratedHideStore,
                includeRealigned:Boolean)
        {
            _refThings = refThings;
            _destThings = destThings;
            _refCache = new SpriteHashCache(refSprites);
            _destCache = new SpriteHashCache(destSprites);
            _store = store;
            _refCategories = ThingCategory.getCategoriesForVersion(refVersion);
            _destCategories = ThingCategory.getCategoriesForVersion(destVersion);
            _includeRealigned = includeRealigned;
            startCategoryPhase(PHASE_INDEX, _destThings, _destCategories);
        }

        public function get done():Boolean
        {
            return _phase == PHASE_DONE;
        }

        public function get processed():uint
        {
            return _processed;
        }

        public function get total():uint
        {
            return _total;
        }

        public function get progressLabel():String
        {
            switch (_phase)
            {
                case PHASE_INDEX:
                    return Resources.getString("detectMigratedIndexing", _processed, _total);
                case PHASE_PROBE:
                    return Resources.getString("detectMigratedComparing", _processed, _total);
                case PHASE_REALIGNED_INDEX:
                    return Resources.getString("detectMigratedIndexingRealigned", _processed, _total);
                case PHASE_REALIGNED_PROBE:
                    return Resources.getString("detectMigratedComparingRealigned", _processed, _total);
            }
            return "";
        }

        public function get matchCount():uint
        {
            return _exactCount + _realignedCount;
        }

        public function usesSources(refThings:ThingTypeStorage, destThings:ThingTypeStorage):Boolean
        {
            return refThings === _refThings && destThings === _destThings;
        }

        /** Works until getTimer() reaches deadline or the job is done. */
        public function step(deadline:int):void
        {
            while (_phase != PHASE_DONE && !cancelled && getTimer() < deadline)
            {
                switch (_phase)
                {
                    case PHASE_INDEX:
                        indexNext();
                        break;
                    case PHASE_PROBE:
                        probeNext();
                        break;
                    case PHASE_REALIGNED_INDEX:
                        indexRealignedNext();
                        break;
                    case PHASE_REALIGNED_PROBE:
                        probeRealignedNext();
                        break;
                }
            }
        }

        /** Marks every match under its reference category, one store write per category. */
        public function commit():uint
        {
            var added:uint = 0;
            for (var i:uint = 0; i < _markOrder.length; i++)
            {
                var category:String = _markOrder[i];
                added += _store.markMany(category, _marks[category] as Array);
            }
            return added;
        }

        /** Reference categories with new marks, e.g. "Outfit: 12, Item: 3". */
        public function categoryDetails():String
        {
            var parts:Array = [];
            for (var i:uint = 0; i < _markOrder.length; i++)
            {
                var category:String = _markOrder[i];
                parts.push(categoryLabel(category) + ": " + (_marks[category] as Array).length);
            }
            return parts.join(", ");
        }

        public function summary(added:uint, error:String):String
        {
            var lines:Array = [];
            if (error)
                lines.push(error);
            if (cancelled)
                lines.push(Resources.getString("detectMigratedCancelled"));

            lines.push(Resources.getString("detectMigratedTotals", added, _exactCount, _realignedCount));
            lines.push(Resources.getString("detectMigratedSkipped", _skippedMarked));
            lines.push(Resources.getString("detectMigratedDuplicates", _duplicates));

            var i:uint;
            if (_markOrder.length > 0)
            {
                lines.push("");
                lines.push(Resources.getString("detectMigratedByReference"));
                for (i = 0; i < _markOrder.length; i++)
                {
                    var category:String = _markOrder[i];
                    lines.push("  " + Resources.getString("detectMigratedByReferenceLine",
                            categoryLabel(category),
                            (_marks[category] as Array).length,
                            uint(_exactByRef[category]),
                            uint(_realignedByRef[category])));
                }

                lines.push("");
                lines.push(Resources.getString("detectMigratedByDestination"));
                for (i = 0; i < _destFamilyOrder.length; i++)
                {
                    var family:String = _destFamilyOrder[i];
                    lines.push("  " + family + ": " + uint(_byDestFamily[family]));
                }

                lines.push("");
                lines.push(Resources.getString("detectMigratedMatches"));
                for (i = 0; i < _matchLines.length; i++)
                    lines.push("  " + _matchLines[i]);
                if (matchCount > _matchLines.length)
                    lines.push("  " + Resources.getString("detectMigratedMatchesMore", matchCount - _matchLines.length));
            }
            return lines.join("\n");
        }

        public function dispose():void
        {
            _refCache.dispose();
            _destCache.dispose();
            _exactIndex = null;
            _realignedIndex = null;
            _matchedKeys = null;
            _refThings = null;
            _destThings = null;
        }

        private function indexNext():void
        {
            var thing:ThingType = nextThing(_destThings);
            if (!thing)
            {
                startCategoryPhase(PHASE_PROBE, _refThings, _refCategories);
                return;
            }

            var key:String = ThingSpriteSignature.exactKey(thing, _destCache);
            if (key && _exactIndex[key] === undefined)
                _exactIndex[key] = _currentCategory + ":" + _currentId;
        }

        private function probeNext():void
        {
            var thing:ThingType = nextThing(_refThings);
            if (!thing)
            {
                if (_includeRealigned && _unmatchedIds.length > 0)
                    startCategoryPhase(PHASE_REALIGNED_INDEX, _destThings, realignCategories(_destCategories));
                else
                    _phase = PHASE_DONE;
                return;
            }

            if (_store.isMigrated(_currentCategory, _currentId))
            {
                _skippedMarked++;
                return;
            }

            var key:String = ThingSpriteSignature.exactKey(thing, _refCache);
            if (!key)
                return;

            var dest:* = _exactIndex[key];
            if (dest !== undefined)
            {
                addMatch(_currentCategory, _currentId, String(dest), "e" + key, false);
                return;
            }

            if (_includeRealigned && ThingCategory.supportsPixelAlign(_currentCategory))
            {
                _unmatchedCategories.push(_currentCategory);
                _unmatchedIds.push(_currentId);
            }
        }

        private function indexRealignedNext():void
        {
            var thing:ThingType = nextThing(_destThings);
            if (!thing)
            {
                _phase = PHASE_REALIGNED_PROBE;
                _processed = 0;
                _total = _unmatchedIds.length;
                _unmatchedPos = 0;
                return;
            }

            var key:String = ThingSpriteSignature.realignedKey(thing, _destCache);
            if (key && _realignedIndex[key] === undefined)
                _realignedIndex[key] = _currentCategory + ":" + _currentId;
        }

        private function probeRealignedNext():void
        {
            if (_unmatchedPos >= _unmatchedIds.length)
            {
                _phase = PHASE_DONE;
                return;
            }

            var category:String = _unmatchedCategories[_unmatchedPos];
            var id:uint = _unmatchedIds[_unmatchedPos];
            _unmatchedPos++;
            _processed++;

            var thing:ThingType = _refThings.getThingType(id, category);
            if (!thing)
                return;

            var key:String = ThingSpriteSignature.realignedKey(thing, _refCache);
            if (!key)
                return;

            var dest:* = _realignedIndex[key];
            if (dest !== undefined)
                addMatch(category, id, String(dest), "r" + key, true);
        }

        private function addMatch(refCategory:String, refId:uint, dest:String, key:String, realigned:Boolean):void
        {
            var ids:Array = _marks[refCategory] as Array;
            if (!ids)
            {
                ids = [];
                _marks[refCategory] = ids;
                _markOrder.push(refCategory);
            }
            ids.push(refId);

            if (_matchedKeys[key] === true)
                _duplicates++;
            else
                _matchedKeys[key] = true;

            if (realigned)
            {
                _realignedCount++;
                _realignedByRef[refCategory] = uint(_realignedByRef[refCategory]) + 1;
            }
            else
            {
                _exactCount++;
                _exactByRef[refCategory] = uint(_exactByRef[refCategory]) + 1;
            }

            var destCategory:String = dest.substring(0, dest.indexOf(":"));
            var family:String = ThingCategory.sidebarLabel(destCategory);
            if (_byDestFamily[family] === undefined)
            {
                _byDestFamily[family] = 0;
                _destFamilyOrder.push(family);
            }
            _byDestFamily[family] = uint(_byDestFamily[family]) + 1;

            if (_matchLines.length < MAX_LISTED_MATCHES)
            {
                var line:String = refCategory + ":" + refId + " -> " + dest;
                if (realigned)
                    line += " (" + Resources.getString("detectMigratedRealignedTag") + ")";
                _matchLines.push(line);
            }
        }

        private function startCategoryPhase(phase:uint, things:ThingTypeStorage, categories:Vector.<String>):void
        {
            _phase = phase;
            _categories = categories;
            _categoryPos = 0;
            _categoryOpen = false;
            _processed = 0;
            _total = 0;
            for (var i:uint = 0; i < categories.length; i++)
                _total += things.countThings(categories[i]);
        }

        private function nextThing(things:ThingTypeStorage):ThingType
        {
            while (_categoryPos < _categories.length)
            {
                var category:String = _categories[_categoryPos];
                if (!_categoryOpen)
                {
                    _nextId = things.getMinId(category);
                    _lastId = things.getMaxId(category);
                    _categoryOpen = true;
                }

                while (_nextId <= _lastId)
                {
                    var id:uint = _nextId;
                    _nextId++;
                    var thing:ThingType = things.getThingType(id, category);
                    if (thing)
                    {
                        _currentCategory = category;
                        _currentId = id;
                        _processed++;
                        return thing;
                    }
                }

                _categoryPos++;
                _categoryOpen = false;
            }
            return null;
        }

        private static function realignCategories(categories:Vector.<String>):Vector.<String>
        {
            var result:Vector.<String> = new Vector.<String>();
            for (var i:uint = 0; i < categories.length; i++)
            {
                if (ThingCategory.supportsPixelAlign(categories[i]))
                    result.push(categories[i]);
            }
            return result;
        }

        private static function categoryLabel(category:String):String
        {
            var label:String = Resources.getString(category);
            return label ? label : category;
        }
    }
}
