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

package otlib.items
{
    import flash.utils.ByteArray;
    import flash.utils.Dictionary;

    import otlib.sprites.SpriteStorage;
    import otlib.things.ThingType;

    /**
     * Collection of ServerItems with OTB version metadata.
     * Provides lookup by both Server ID and Client ID.
     */
    public class ServerItemList
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        /** OTB Major version */
        public var majorVersion:uint;

        /** OTB Minor version (client version identifier) */
        public var minorVersion:uint;

        /** OTB Build number */
        public var buildNumber:uint;

        /** Client version number */
        public var clientVersion:uint;

        /** Items indexed by Server ID */
        private var _items:Dictionary;

        /** Items indexed by Client ID (may have multiple items per client ID) */
        private var _itemsByClientId:Dictionary;

        /** Minimum Server ID */
        private var _minId:uint = uint.MAX_VALUE;

        /** Maximum Server ID */
        private var _maxId:uint = 0;

        /** Root section names from items.lua, in file order. */
        private var _luaSections:Array;

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ServerItemList()
        {
            _items = new Dictionary();
            _itemsByClientId = new Dictionary();
            _luaSections = [];
        }

        // --------------------------------------------------------------------------
        // GETTERS / SETTERS
        // --------------------------------------------------------------------------

        /**
         * Section names from the last items.lua read, in file order.
         * Includes empty sections. A copy is returned.
         */
        public function get luaSections():Array
        {
            return _luaSections ? _luaSections.concat() : [];
        }

        public function set luaSections(value:Array):void
        {
            var seen:Object = {};
            var ordered:Array = [];
            if (value)
            {
                for each (var name:* in value)
                {
                    var section:String = name == null ? "" : String(name);
                    if (section.length == 0 || seen[section])
                        continue;
                    seen[section] = true;
                    ordered.push(section);
                }
            }
            _luaSections = ordered;
        }

        public function get count():uint
        {
            var c:uint = 0;
            for (var key:* in _items)
                c++;
            return c;
        }

        public function get minId():uint
        {
            return _minId == uint.MAX_VALUE ? 100 : _minId;
        }

        public function get maxId():uint
        {
            return _maxId == 0 ? 100 : _maxId;
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        /**
         * Adds a server item to the list
         */
        public function add(item:ServerItem):void
        {
            if (!item)
                return;

            _items[item.id] = item;

            // Track by client ID
            if (!_itemsByClientId[item.clientId])
                _itemsByClientId[item.clientId] = [];

            (_itemsByClientId[item.clientId] as Array).push(item);

            // Update min/max
            if (item.id < _minId)
                _minId = item.id;
            if (item.id > _maxId)
                _maxId = item.id;
        }

        public function forEachItem(callback:Function):void
        {
            if (callback == null)
                return;
            for each (var item:ServerItem in _items)
                callback(item);
        }

        /**
         * Gets a server item by Server ID
         */
        public function getItemById(serverId:uint):ServerItem
        {
            return _items[serverId] as ServerItem;
        }

        /**
         * Alias for getItemById - matches ItemEditor naming
         */
        public function getByServerId(serverId:uint):ServerItem
        {
            return getItemById(serverId);
        }

        /**
         * All server items that share this ClientID, any datCategory.
         * Prefer getItemsByLook(datCategory, clientId) when the DAT section is known.
         */
        public function getItemsByClientId(clientId:uint):Array
        {
            return _itemsByClientId[clientId] as Array || [];
        }

        public function getItemsByLook(category:String, clientId:uint):Array
        {
            var cat:String = category && category.length > 0 ? category : "item";
            var result:Array = [];
            for each (var item:ServerItem in _items)
            {
                var ic:String = item.datCategory && item.datCategory.length > 0 ? item.datCategory : "item";
                if (ic == cat && item.clientId == clientId)
                    result.push(item);
            }
            return result;
        }

        public function remapLook(oldCategory:String, oldClientId:uint, newCategory:String, newClientId:uint):uint
        {
            var items:Array = getItemsByLook(oldCategory, oldClientId);
            var n:uint = 0;
            for (var i:int = 0; i < items.length; i++)
            {
                var item:ServerItem = items[i] as ServerItem;
                if (!item)
                    continue;
                item.datCategory = newCategory && newCategory.length > 0 ? newCategory : "item";
                if (item.clientId != newClientId)
                    changeClientId(item, newClientId);
                n++;
            }
            return n;
        }

        /**
         * First OTB row whose ClientID is in the Item DAT section (compat).
         */
        public function getFirstItemByClientId(clientId:uint):ServerItem
        {
            var items:Array = getItemsByLook("item", clientId);
            return items.length > 0 ? items[0] as ServerItem : null;
        }

        /**
         * Checks if a Server ID exists
         */
        public function hasItem(serverId:uint):Boolean
        {
            return _items[serverId] != null;
        }

        /**
         * Checks if any item references a Client ID
         */
        public function hasClientId(clientId:uint):Boolean
        {
            return _itemsByClientId[clientId] != null;
        }

        /**
         * Default DAT item used for placeholder OTB slots (never Client ID 0).
         * Matches tibia.dat min item id; stepper UI already mins at 100.
         */
        public static const PLACEHOLDER_CLIENT_ID:uint = 100;

        /**
         * Reassigns every Client ID 0 to <code>toClientId</code> (default 100)
         * so empty/dead slots become usable and can be remapped later.
         * Keeps the by-clientId index correct.
         * @return number of slots remapped
         */
        public function remapZeroClientIds(toClientId:uint = PLACEHOLDER_CLIENT_ID):uint
        {
            if (toClientId == 0)
                return 0;

            var remapped:uint = 0;
            for each (var item:ServerItem in _items)
            {
                if (item.clientId != 0)
                    continue;
                changeClientId(item, toClientId);
                remapped++;
            }
            return remapped;
        }

        /**
         * Updates an item's Client ID and keeps the reverse index in sync.
         */
        public function changeClientId(item:ServerItem, newClientId:uint):void
        {
            if (!item || item.clientId == newClientId)
                return;

            var oldClientId:uint = item.clientId;
            var clientItems:Array = _itemsByClientId[oldClientId] as Array;
            if (clientItems)
            {
                var idx:int = clientItems.indexOf(item);
                if (idx >= 0)
                    clientItems.splice(idx, 1);
                if (clientItems.length == 0)
                    delete _itemsByClientId[oldClientId];
            }

            item.clientId = newClientId;

            if (!_itemsByClientId[newClientId])
                _itemsByClientId[newClientId] = [];
            (_itemsByClientId[newClientId] as Array).push(item);
        }

        /**
         * Returns all items as an array
         */
        public function toArray():Array
        {
            var result:Array = [];
            for each (var item:ServerItem in _items)
                result.push(item);

            // Sort by Server ID
            result.sortOn("id", Array.NUMERIC);
            return result;
        }

        /**
         * Clears all items
         */
        public function clear():void
        {
            _items = new Dictionary();
            _itemsByClientId = new Dictionary();
            _minId = uint.MAX_VALUE;
            _maxId = 0;
        }

        /**
         * Removes a server item by Server ID
         */
        public function removeItem(serverId:uint):Boolean
        {
            var item:ServerItem = _items[serverId] as ServerItem;
            if (!item)
                return false;

            // Remove from main dictionary
            delete _items[serverId];

            // Remove from client ID lookup
            var clientItems:Array = _itemsByClientId[item.clientId] as Array;
            if (clientItems)
            {
                var idx:int = clientItems.indexOf(item);
                if (idx >= 0)
                {
                    clientItems.splice(idx, 1);
                }
                if (clientItems.length == 0)
                {
                    delete _itemsByClientId[item.clientId];
                }
            }

            // Recalculate min/max if necessary
            if (serverId == _minId || serverId == _maxId)
            {
                _minId = uint.MAX_VALUE;
                _maxId = 0;
                for (var key:* in _items)
                {
                    var id:uint = uint(key);
                    if (id < _minId)
                        _minId = id;
                    if (id > _maxId)
                        _maxId = id;
                }
            }

            return true;
        }

        /**
         * Finds the next available Server ID (ItemEditor parity: scan from minId).
         */
        public function getNextAvailableServerId():uint
        {
            var startId:uint = minId;

            if (count == 0)
                return startId;

            for (var id:uint = startId; id <= 65535; id++)
            {
                if (!hasItem(id))
                    return id;
            }

            throw new Error("No free Server ID was found.");
        }

        /**
         * Creates and registers a server item for a client ID using DAT data.
         */
        public function createItemForClientId(clientId:uint,
                thing:ThingType,
                clientVersion:uint,
                sprites:SpriteStorage):ServerItem
        {
            if (!thing)
                return null;

            var cat:String = thing.category ? thing.category : "item";
            var existingLook:Array = getItemsByLook(cat, clientId);
            if (existingLook && existingLook.length > 0)
                return existingLook[0] as ServerItem;

            var serverId:uint = getNextAvailableServerId();
            var item:ServerItem = OtbSync.createFromThingType(thing, serverId, clientVersion, sprites);
            item.clientId = clientId;
            item.datCategory = cat;
            item.isCustomCreated = true;
            add(item);
            return item;
        }

        /**
         * Next Server ID for append-at-end (always maxId + 1, not first gap).
         */
        public function getAppendServerId():uint
        {
            if (count == 0)
                return 100;
            if (_maxId >= 65535)
                throw new Error("No free Server ID was found.");
            return _maxId + 1;
        }

        /**
         * Number of missing Server IDs in [minId, maxId].
         */
        public function getSidGapCount():uint
        {
            if (count == 0)
                return 0;
            var span:uint = maxId - minId + 1;
            if (span <= count)
                return 0;
            return span - count;
        }

        /**
         * Empty OTB slot at a specific SID (CID may be shared, e.g. 100).
         */
        public function createPlaceholderAtId(serverId:uint,
                clientId:uint = PLACEHOLDER_CLIENT_ID):ServerItem
        {
            if (serverId == 0 || serverId > 65535)
                return null;
            if (hasItem(serverId))
                return getItemById(serverId);

            var item:ServerItem = new ServerItem();
            item.id = serverId;
            item.clientId = clientId > 0 ? clientId : PLACEHOLDER_CLIENT_ID;
            item.datCategory = "item";
            item.name = "";
            item.isCustomCreated = true;
            item.spriteHash = new ByteArray();
            item.spriteHash.length = 16;
            item.movable = true;
            add(item);
            return item;
        }

        /**
         * Appends <code>count</code> placeholders after the current max SID.
         * @return number of items created
         */
        public function appendPlaceholders(count:uint):uint
        {
            if (count == 0)
                return 0;

            var created:uint = 0;
            for (var i:uint = 0; i < count; i++)
            {
                var sid:uint;
                try
                {
                    sid = getAppendServerId();
                }
                catch (e:Error)
                {
                    break;
                }
                if (!createPlaceholderAtId(sid, PLACEHOLDER_CLIENT_ID))
                    break;
                created++;
            }
            return created;
        }

        /**
         * Fills the first <code>count</code> SID gaps between min and max (ascending).
         * @return first Server ID created, or 0
         */
        public function fillSidGaps(count:uint):uint
        {
            if (count == 0 || this.count == 0)
                return 0;

            var created:uint = 0;
            var firstCreated:uint = 0;
            var lo:uint = minId;
            var hi:uint = maxId;
            for (var id:uint = lo; id <= hi && created < count; id++)
            {
                if (!hasItem(id))
                {
                    if (createPlaceholderAtId(id, PLACEHOLDER_CLIENT_ID))
                    {
                        if (firstCreated == 0)
                            firstCreated = id;
                        created++;
                    }
                }
            }
            return firstCreated;
        }

        /** Server ids Create would append, without adding them. */
        public function peekAppendIds(count:uint):Vector.<uint>
        {
            var ids:Vector.<uint> = new Vector.<uint>();
            if (count == 0)
                return ids;
            var sid:uint = this.count == 0 ? 100 : _maxId + 1;
            var i:uint = 0;
            while (i < count)
            {
                if (sid == 0 || sid > 65535)
                    break;
                ids.push(sid);
                sid++;
                i++;
            }
            return ids;
        }

        /** Lowest missing server ids Complete would fill, without adding them. */
        public function peekGapIds(count:uint):Vector.<uint>
        {
            var ids:Vector.<uint> = new Vector.<uint>();
            if (count == 0 || this.count == 0)
                return ids;
            var found:uint = 0;
            var id:uint = minId;
            while (id <= maxId && found < count)
            {
                if (!hasItem(id))
                {
                    ids.push(id);
                    found++;
                }
                id++;
            }
            return ids;
        }

        /**
         * Creates placeholders at the given server ids.
         * startClientId 0 keeps client id 100 and category item.
         * Lowest server id gets startClientId.
         */
        public function createPlaceholders(ids:Vector.<uint>, startClientId:uint, category:String):uint
        {
            if (!ids || ids.length == 0)
                return 0;
            var guard:int = 0;
            while (guard < ids.length)
            {
                if (ids[guard] == 0 || ids[guard] > 65535 || hasItem(ids[guard]))
                    return 0;
                guard++;
            }
            var useRange:Boolean = startClientId > 0;
            var cat:String = useRange && category && category.length > 0 ? category : "item";
            var created:uint = 0;
            var i:int = 0;
            while (i < ids.length)
            {
                var cid:uint = useRange ? startClientId + created : PLACEHOLDER_CLIENT_ID;
                var item:ServerItem = createPlaceholderAtId(ids[i], cid);
                if (!item || item.id != ids[i])
                    break;
                item.datCategory = cat;
                created++;
                i++;
            }
            return created;
        }
    }
}
