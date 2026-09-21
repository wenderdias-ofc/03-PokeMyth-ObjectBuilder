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
    import flash.events.EventDispatcher;
    import flash.filesystem.File;

    import nail.logging.Log;

    import otlib.core.ClientVersion;
    import otlib.core.PokeMythContract;
    import otlib.core.Version;
    import otlib.core.VersionStorage;
    import otlib.events.ProgressEvent;
    import otlib.sprites.SpriteStorage;
    import otlib.storages.events.StorageEvent;
    import otlib.things.ThingType;
    import otlib.things.ThingTypeStorage;
    import otlib.utils.OTFormat;

    /**
     * Storage for server items (OTB) with items.lua definitions only.
     */
    public class ServerItemStorage extends EventDispatcher
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        private var _file:File;
        private var _items:ServerItemList;
        private var _loaded:Boolean;
        private var _changed:Boolean;
        private var _definitionFormat:String;
        private var _binaryFormat:String;

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public var knownAttributeKeys:Array;

        public function ServerItemStorage()
        {
            _items = new ServerItemList();
            _loaded = false;
            _changed = false;
        }

        // --------------------------------------------------------------------------
        // GETTERS / SETTERS
        // --------------------------------------------------------------------------

        public function get file():File
        {
            return _file;
        }
        public function get items():ServerItemList
        {
            return _items;
        }
        public function get loaded():Boolean
        {
            return _loaded;
        }
        public function get changed():Boolean
        {
            return _changed;
        }
        public function get definitionFormat():String
        {
            return _definitionFormat;
        }
        public function get binaryFormat():String
        {
            return _binaryFormat;
        }

        // --------------------------------------------------------------------------
        // PUBLIC METHODS
        // --------------------------------------------------------------------------

        /**
         * Loads OTB (or DAT-based) file and items.lua from the same directory.
         */
        public function load(file:File, useLegacy65DatCategory:Boolean = false):Boolean
        {
            if (!file || !file.exists)
            {
                Log.error("Server items file not found: " + (file ? file.nativePath : "null"));
                return false;
            }

            if (_loaded)
            {
                unload();
            }

            if (!_items)
                _items = new ServerItemList();

            var ext:String = file.extension ? file.extension.toLowerCase() : "";
            var success:Boolean = false;
            var parentDir:File;
            var luaFile:File;

            if (ext == "otb")
            {
                var reader:OtbReader = new OtbReader();
                reader.useLegacy65DatCategory = useLegacy65DatCategory;
                if (reader.read(file))
                {
                    _items = reader.items;
                    _binaryFormat = OTFormat.OTB;
                    success = true;

                    parentDir = file.parent;
                    if (parentDir && parentDir.exists)
                    {
                        luaFile = parentDir.resolvePath("items.lua");
                        if (luaFile.exists)
                        {
                            Log.info("Attempting to load items.lua from: " + luaFile.nativePath);
                            if (loadDefinitionsFromLua(luaFile))
                            {
                                Log.info("Successfully loaded items.lua");
                                _definitionFormat = OTFormat.LUA;
                            }
                        }
                        else
                        {
                            Log.warn("No items.lua found at: " + parentDir.nativePath);
                        }
                    }
                }
                else
                {
                    Log.error("Failed to load OTB: " + (reader.lastError || file.nativePath));
                }
            }
            else if (ext == "dat")
            {
                Log.info("DAT-based server items detected: " + file.nativePath);

                var fileName:String = file.name.toLowerCase();
                if (fileName == "assets.dat")
                    _binaryFormat = OTFormat.ASSETS;
                else
                    _binaryFormat = OTFormat.DAT;

                parentDir = file.parent;
                if (parentDir && parentDir.exists)
                {
                    luaFile = parentDir.resolvePath("items.lua");
                    if (luaFile.exists)
                    {
                        if (loadDefinitionsFromLua(luaFile))
                        {
                            Log.info("Successfully loaded items.lua for DAT-based server");
                            _definitionFormat = OTFormat.LUA;
                            success = true;
                        }
                    }
                    else
                    {
                        Log.warn("No items.lua found for DAT-based server at: " + parentDir.nativePath);
                        success = true;
                    }
                }
                else
                {
                    success = true;
                }
            }
            else
            {
                Log.error("Unknown server items format: " + ext);
                return false;
            }

            if (success)
            {
                _file = file;
                _loaded = true;
                _changed = false;

                // Empty OTB rows often ship as Client ID 0 (dead for DAT/editor).
                // Map them to the min item id so slots are editable; user can change later.
                if (_items)
                {
                    var remapped:uint = _items.remapZeroClientIds(ServerItemList.PLACEHOLDER_CLIENT_ID);
                    if (remapped > 0)
                    {
                        _changed = true;
                        Log.info("Assigned Client ID " + ServerItemList.PLACEHOLDER_CLIENT_ID
                                + " to " + remapped
                                + " empty OTB slot(s) (was Client ID 0). Save items.otb to persist.");
                    }
                }

                dispatchEvent(new StorageEvent(StorageEvent.LOAD));
                dispatchEvent(new StorageEvent(StorageEvent.CHANGE));
            }

            return success;
        }

        private function loadDefinitionsFromLua(file:File):Boolean
        {
            var luaReader:ItemsLuaReader = new ItemsLuaReader();
            if (knownAttributeKeys)
            {
                luaReader.setKnownAttributes(knownAttributeKeys);
            }

            if (luaReader.read(file.nativePath, _items))
            {
                var missing:Array = luaReader.getMissingAttributes();
                if (missing.length > 0)
                {
                    Log.warn("Missing attributes (" + missing.length + "): " + missing.join(", "));
                }
                return true;
            }

            Log.error("Failed to parse items.lua: " + (luaReader.lastError || file.nativePath));
            return false;
        }

        /**
         * Saves the server items binary (OTB / peer DAT).
         */
        public function save(file:File, format:String, sourcePeer:File = null):Boolean
        {
            if (!_loaded || !_items)
                return false;

            if (format == OTFormat.OTB)
            {
                if (ClientVersion.isCurrent(_items.clientVersion) || _items.clientVersion == 0)
                {
                    _items.majorVersion = PokeMythContract.OTB_MAJOR;
                    _items.minorVersion = PokeMythContract.OTB_MINOR;
                    _items.clientVersion = PokeMythContract.CLIENT_ID;
                }
                else
                {
                    var catalog:Vector.<Version> = VersionStorage.getInstance().getByValue(_items.clientVersion);
                    if (catalog && catalog.length > 0)
                    {
                        _items.majorVersion = 3;
                        _items.minorVersion = catalog[0].otbVersion;
                    }
                }
                var writer:OtbWriter = new OtbWriter(_items);
                if (writer.write(file))
                {
                    _changed = false;
                    return true;
                }
            }
            else if (format == OTFormat.DAT || format == OTFormat.ASSETS)
            {
                if (sourcePeer && sourcePeer.exists)
                {
                    try
                    {
                        sourcePeer.copyTo(file, true);
                        return true;
                    }
                    catch (error:Error)
                    {
                        Log.error("Failed to copy peer file: " + error.message);
                    }
                }
                else
                {
                    Log.error("Source peer file not provided or does not exist for format: " + format);
                }
            }

            return false;
        }

        /**
         * Saves item definitions as items.lua only.
         */
        public function saveDefinitions(file:File, format:String = null):Boolean
        {
            if (!_loaded || !_items)
                return false;

            // Always Lua (PokeMyth).
            var luaWriter:ItemsLuaWriter = new ItemsLuaWriter();
            var registry:ItemAttributeStorage = ItemAttributeStorage.getInstance();
            if (registry.isInitialized && registry.currentServer)
            {
                luaWriter.setAttributePriority(registry.getAttributePriority());
                luaWriter.setSupportsFromToId(registry.getSupportsFromToId());
                luaWriter.setTagAttributeKeys(registry.getTagAttributeKeys());
            }
            return luaWriter.write(file.nativePath, _items);
        }

        /**
         * Copies an existing file to name.bak.YYYYMMDD-HHMMSS in the same folder.
         * Returns true if source missing (no backup needed) or copy succeeded.
         */
        public static function backupFileWithTimestamp(source:File):Boolean
        {
            if (!source || !source.exists)
                return true;

            try
            {
                var stamp:String = formatBackupTimestamp(new Date());
                var dest:File = source.parent.resolvePath(source.name + ".bak." + stamp);
                source.copyTo(dest, true);
                Log.info("Backup created: " + dest.nativePath);
                return true;
            }
            catch (error:Error)
            {
                Log.error("Failed to create backup for " + source.nativePath + ": " + error.message);
                return false;
            }
            return false;
        }

        public static function formatBackupTimestamp(date:Date):String
        {
            function pad(n:int):String
            {
                return n < 10 ? "0" + n : String(n);
            }
            return date.fullYear
                    + pad(date.month + 1)
                    + pad(date.date)
                    + "-"
                    + pad(date.hours)
                    + pad(date.minutes)
                    + pad(date.seconds);
        }

        /**
         * Backs up existing items.lua / items.otb then writes current data.
         * @return false if backup or write failed.
         */
        public function saveServerItemsWithBackup(itemsDir:File, binaryFormat:String = null, sourcePeer:File = null):Boolean
        {
            if (!_loaded || !_items || !itemsDir)
                return false;

            var luaFile:File = itemsDir.resolvePath("items.lua");
            var peerFormat:String = binaryFormat || _binaryFormat || OTFormat.OTB;
            var peerFile:File = itemsDir.resolvePath(
                    (peerFormat == OTFormat.DAT || peerFormat == OTFormat.ASSETS) ? "items.dat" : "items.otb");

            if (!backupFileWithTimestamp(luaFile))
                return false;
            if (!backupFileWithTimestamp(peerFile))
                return false;

            if (!saveDefinitions(luaFile, OTFormat.LUA))
            {
                Log.error("Failed to save items.lua: " + luaFile.nativePath);
                return false;
            }

            if (peerFormat != OTFormat.DAT && peerFormat != OTFormat.ASSETS)
                peerFormat = OTFormat.OTB;

            if (!save(peerFile, peerFormat, sourcePeer))
            {
                Log.error("Failed to save server items binary: " + peerFile.nativePath);
                return false;
            }

            Log.info("Saved server items to " + itemsDir.nativePath);
            return true;
        }

        public function unload():void
        {
            if (!_loaded)
                return;

            dispatchEvent(new StorageEvent(StorageEvent.UNLOADING));

            _file = null;
            _items = null;
            _loaded = false;
            _changed = false;
            _definitionFormat = null;
            _binaryFormat = null;

            dispatchEvent(new StorageEvent(StorageEvent.UNLOAD));
        }

        public function getItem(serverId:uint):ServerItem
        {
            if (!_loaded || !_items)
                return null;
            return _items.getItemById(serverId);
        }

        public function removeItem(serverId:uint):Boolean
        {
            if (!_loaded || !_items)
                return false;
            var ok:Boolean = _items.removeItem(serverId);
            if (ok)
                invalidate();
            return ok;
        }

        /**
         * Removes multiple server items by SID. Returns count removed.
         */
        public function removeItems(serverIds:Vector.<uint>):uint
        {
            if (!_loaded || !_items || !serverIds)
                return 0;

            var removed:uint = 0;
            for each (var sid:uint in serverIds)
            {
                if (_items.removeItem(sid))
                    removed++;
            }
            if (removed > 0)
                invalidate();
            return removed;
        }

        /**
         * Retarget OTB/lua datCategory + clientId after a 65→68 DAT convert.
         * Does not create ServerID rows for unbound Things.
         */
        public function migrateLegacy65Looks(things:ThingTypeStorage):uint
        {
            if (!_items || !things)
                return 0;
            var n:uint = 0;
            _items.forEachItem(function(item:ServerItem):void
            {
                if (!item)
                    return;
                var oldCat:String = item.datCategory && item.datCategory.length > 0 ? item.datCategory : "item";
                var mapped:Object = things.mapLegacy65Look(oldCat, item.clientId);
                var newCat:String = String(mapped.category);
                var newId:uint = uint(mapped.clientId);
                if (newCat != oldCat || newId != item.clientId)
                {
                    setItemLook(item, newCat, newId);
                    n++;
                }
            });
            if (n > 0)
                _changed = true;
            return n;
        }

        public function remapLook(oldCategory:String, oldClientId:uint, newCategory:String, newClientId:uint):uint
        {
            if (!_items)
                return 0;
            var n:uint = _items.remapLook(oldCategory, oldClientId, newCategory, newClientId);
            if (n > 0)
                _changed = true;
            return n;
        }

        public function setItemLook(item:ServerItem, category:String, clientId:uint):void
        {
            if (!_items || !item)
                return;
            item.datCategory = category && category.length > 0 ? category : "item";
            if (item.clientId != clientId)
                _items.changeClientId(item, clientId);
            _changed = true;
        }

        /**
         * Item-section lookup by ClientID only (compat). Canonical lookup is
         * getItemByLook(datCategory, clientId).
         */
        public function getItemByClientId(clientId:uint):ServerItem
        {
            if (!_loaded || !_items)
                return null;
            return _items.getFirstItemByClientId(clientId);
        }

        public function getItemsByLook(category:String, clientId:uint):Array
        {
            if (!_loaded || !_items)
                return [];
            return _items.getItemsByLook(category, clientId);
        }

        public function getItemByLook(category:String, clientId:uint):ServerItem
        {
            if (!_loaded || !_items)
                return null;
            var items:Array = _items.getItemsByLook(category, clientId);
            return items && items.length > 0 ? items[0] as ServerItem : null;
        }

        public function getItemsByClientId(clientId:uint):Array
        {
            if (!_loaded || !_items)
                return null;
            return _items.getItemsByClientId(clientId);
        }

        public function getMaxClientId():uint
        {
            if (!_loaded || !_items)
                return 0;
            return _items.getMaxClientId();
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

        public function updateItemsFromThing(thing:ThingType, version:uint, sprites:SpriteStorage):Boolean
        {
            if (!_loaded || !_items)
                return false;

            var serverItems:Array = _items.getItemsByLook(thing.category ? thing.category : "item", thing.id);
            var updated:Boolean = false;

            if (serverItems && serverItems.length > 0)
            {
                for each (var si:ServerItem in serverItems)
                {
                    OtbSync.syncFromThingType(si, thing, true, version, sprites);
                    updated = true;
                }
            }

            if (updated)
            {
                invalidate();
            }

            return updated;
        }

        public function createItemForThing(thing:ThingType, version:uint, sprites:SpriteStorage):ServerItem
        {
            if (!_loaded || !_items || !thing)
                return null;

            var existing:ServerItem = getItemByLook(thing.category ? thing.category : "item", thing.id);
            if (existing)
                return existing;

            var item:ServerItem = _items.createItemForClientId(thing.id, thing, version, sprites);
            if (item)
            {
                item.datCategory = thing.category ? thing.category : "item";
                if (!item.luaSection || item.luaSection.length == 0)
                    item.luaSection = "misc";
            }
            invalidate();
            return item;
        }

        public function reloadItemFromThing(thing:ThingType, version:uint, sprites:SpriteStorage):Boolean
        {
            if (!_loaded || !_items || !thing)
                return false;

            var serverItems:Array = _items.getItemsByLook(thing.category ? thing.category : "item", thing.id);
            if (!serverItems || serverItems.length == 0)
                return false;

            for each (var si:ServerItem in serverItems)
                OtbSync.syncFromThingType(si, thing, true, version, sprites);

            invalidate();
            return true;
        }

        public function duplicateServerItem(clientId:uint):ServerItem
        {
            if (!_loaded || !_items)
                return null;

            var source:ServerItem = _items.getFirstItemByClientId(clientId);
            if (!source)
                return null;

            var copy:ServerItem = source.clone();
            copy.id = _items.getNextAvailableServerId();
            copy.clientId = clientId;
            copy.isCustomCreated = true;
            if (!copy.luaSection || copy.luaSection.length == 0)
                copy.luaSection = "misc";
            _items.add(copy);
            invalidate();
            return copy;
        }

        /**
         * Duplicates a specific server item by SID (preserves defs) to the end of the list (maxSid+1).
         */
        public function duplicateServerItemById(serverId:uint):ServerItem
        {
            if (!_loaded || !_items)
                return null;

            var source:ServerItem = _items.getItemById(serverId);
            if (!source)
                return null;

            var copy:ServerItem = source.clone();
            try
            {
                copy.id = _items.getAppendServerId();
            }
            catch (e:Error)
            {
                return null;
            }
            copy.isCustomCreated = true;
            if (!copy.luaSection || copy.luaSection.length == 0)
                copy.luaSection = source.luaSection || "misc";
            _items.add(copy);
            invalidate();
            return copy;
        }

        /**
         * Appends empty SIDs after max with CID 100.
         * @return number created
         */
        public function appendPlaceholderItems(count:uint):uint
        {
            if (!_loaded || !_items || count == 0)
                return 0;

            var created:uint = _items.appendPlaceholders(count);
            if (created > 0)
                invalidate();
            return created;
        }

        /**
         * Fills the first <code>count</code> missing Server IDs in [min, max] with CID 100.
         * @return first Server ID created, or 0
         */
        public function fillMissingServerIds(count:uint):uint
        {
            if (!_loaded || !_items || count == 0)
                return 0;

            var first:uint = _items.fillSidGaps(count);
            if (first > 0)
                invalidate();
            return first;
        }

        public function getSidGapCount():uint
        {
            if (!_loaded || !_items)
                return 0;
            return _items.getSidGapCount();
        }

        public function getMaxServerId():uint
        {
            if (!_loaded || !_items)
                return 0;
            return _items.maxId;
        }

        public function updateServerItemData(data:ServerItemData):Boolean
        {
            if (!_loaded || !_items || !data || !data.hasEntry)
                return false;

            var item:ServerItem = _items.getItemById(data.id);
            if (!item)
                return false;

            var oldClientId:uint = item.clientId;
            data.applyTo(item);

            var newClientId:uint = item.clientId;
            if (newClientId == 0)
                newClientId = ServerItemList.PLACEHOLDER_CLIENT_ID;

            if (newClientId != oldClientId)
            {
                // applyTo wrote the field; restore so changeClientId can reindex cleanly
                item.clientId = oldClientId;
                _items.changeClientId(item, newClientId);
            }
            else if (item.clientId == 0)
            {
                _items.changeClientId(item, ServerItemList.PLACEHOLDER_CLIENT_ID);
            }

            invalidate();
            return true;
        }

        public function getNextAvailableServerId():uint
        {
            if (!_loaded || !_items)
                return 100;
            return _items.getNextAvailableServerId();
        }

        public function validateServerIds():String
        {
            if (!_loaded || !_items)
                return null;

            var seen:Object = {};
            for each (var item:ServerItem in _items.toArray())
            {
                if (seen[item.id])
                    return "Duplicate server ID: " + item.id;
                seen[item.id] = true;
            }
            return null;
        }
    }
}
