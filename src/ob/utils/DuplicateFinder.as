package ob.utils
{
    import flash.utils.getTimer;

    import otlib.resources.Resources;
    import otlib.sprites.SpriteStorage;
    import otlib.things.ThingType;
    import otlib.things.ThingTypeStorage;

    /**
     * Time-sliced scan of one category for objects that are duplicates of a lower id.
     * Strict groups share strictKey. With spritesOnly, objects that only differ in
     * properties form extra groups keyed by spritesKey.
     */
    public final class DuplicateFinder
    {
        public static const STRICT:String = "strict";
        public static const SPRITES:String = "sprites";
        public static const DESTINATION:String = "destination";
        public static const REFERENCE:String = "reference";

        public var cancelled:Boolean;

        private var _things:ThingTypeStorage;
        private var _cache:SpriteHashCache;
        private var _category:String;
        private var _spritesOnly:Boolean;

        private var _nextId:uint;
        private var _lastId:uint;
        private var _processed:uint;
        private var _total:uint;
        private var _done:Boolean;

        private var _strict:Object = {};
        private var _strictOrder:Array = [];
        private var _visual:Object = {};
        private var _visualOrder:Array = [];
        private var _scanned:uint;
        private var _skippedEmpty:uint;

        public function DuplicateFinder(things:ThingTypeStorage, sprites:SpriteStorage, category:String, spritesOnly:Boolean)
        {
            _things = things;
            _cache = new SpriteHashCache(sprites);
            _category = category;
            _spritesOnly = spritesOnly;
            _nextId = things.getMinId(category);
            _lastId = things.getMaxId(category);
            _total = _lastId >= _nextId ? _lastId - _nextId + 1 : 0;
            _done = _total == 0;
        }

        public function get done():Boolean
        {
            return _done;
        }

        public function get processed():uint
        {
            return _processed;
        }

        public function get total():uint
        {
            return _total;
        }

        public function get category():String
        {
            return _category;
        }

        public function get spritesOnly():Boolean
        {
            return _spritesOnly;
        }

        public function get scanned():uint
        {
            return _scanned;
        }

        public function get skippedEmpty():uint
        {
            return _skippedEmpty;
        }

        public function get progressLabel():String
        {
            return Resources.getString("findDuplicatesScanning", _processed, _total);
        }

        public function usesSource(things:ThingTypeStorage):Boolean
        {
            return things === _things;
        }

        /** Works until getTimer() reaches deadline or the scan is done. */
        public function step(deadline:int):void
        {
            while (!_done && !cancelled && getTimer() < deadline)
                scanNext();
        }

        /**
         * Groups ordered by kept id, strict groups first. Each group is
         * { mode, key, kept, ids } where ids are the higher ids to blank.
         */
        public function groups():Array
        {
            var result:Array = [];
            var i:uint;
            var ids:Array;
            for (i = 0; i < _strictOrder.length; i++)
            {
                var key:String = _strictOrder[i];
                ids = _strict[key] as Array;
                if (ids.length > 1)
                    result.push({ mode: STRICT, key: key, kept: ids[0], ids: ids.slice(1) });
            }

            if (_spritesOnly)
            {
                for (i = 0; i < _visualOrder.length; i++)
                {
                    var visualKey:String = _visualOrder[i];
                    var strictKeys:Array = _visual[visualKey] as Array;
                    if (strictKeys.length < 2)
                        continue;

                    var representatives:Array = [];
                    for (var k:uint = 0; k < strictKeys.length; k++)
                        representatives.push((_strict[strictKeys[k]] as Array)[0]);
                    representatives.sort(Array.NUMERIC);
                    result.push({ mode: SPRITES, key: visualKey, kept: representatives[0], ids: representatives.slice(1) });
                }
            }
            return result;
        }

        public static function keyFor(thing:ThingType, mode:String, cache:SpriteHashCache):String
        {
            return mode == SPRITES ? ThingIdentityKey.spritesKey(thing, cache) : ThingIdentityKey.strictKey(thing, cache);
        }

        public function dispose():void
        {
            _cache.dispose();
            _strict = null;
            _visual = null;
            _things = null;
        }

        private function scanNext():void
        {
            if (_nextId > _lastId)
            {
                _done = true;
                return;
            }

            var id:uint = _nextId;
            _nextId++;
            _processed++;

            var thing:ThingType = _things.getThingType(id, _category);
            if (!thing)
                return;

            var key:String = ThingIdentityKey.strictKey(thing, _cache);
            if (!key)
            {
                _skippedEmpty++;
                return;
            }

            _scanned++;
            var ids:Array = _strict[key] as Array;
            if (!ids)
            {
                ids = [];
                _strict[key] = ids;
                _strictOrder.push(key);
            }
            ids.push(id);

            if (!_spritesOnly || ids.length > 1)
                return;

            var visualKey:String = ThingIdentityKey.spritesKey(thing, _cache);
            var strictKeys:Array = _visual[visualKey] as Array;
            if (!strictKeys)
            {
                strictKeys = [];
                _visual[visualKey] = strictKeys;
                _visualOrder.push(visualKey);
            }
            strictKeys.push(key);
        }
    }
}
