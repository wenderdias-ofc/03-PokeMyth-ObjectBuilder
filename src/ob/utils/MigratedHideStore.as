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

package ob.utils
{
    import flash.filesystem.File;
    import flash.filesystem.FileMode;
    import flash.filesystem.FileStream;

    import nail.errors.SingletonClassError;
    import nail.logging.Log;

    import otlib.resources.Resources;

    /**
     * Dual-mode list of reference thing ids already migrated.
     * UI + JSON only — never touches DAT/SPR on disk.
     *
     * The file is <code>migrated-hides.json</code> in the destination client folder
     * (the folder that contains the destination SPR). Several reference clients can
     * share that folder. Version 3:
     *
     * <listing version="3.0">
     * {
     *   "version": 3,
     *   "pairs": {
     *     "&lt;referenceKey&gt;": [ { "category": "item", "id": 100 } ]
     *   }
     * }
     * </listing>
     *
     * <code>referenceKey</code> is <code>ClientSideFingerprint.referenceKey</code>
     * (reference DAT+SPR signatures, sizes, and partial hashes). The destination is
     * the folder, so the key does not include a destination signature.
     *
     * Saves write <code>migrated-hides.json.tmp</code> and then replace the real file.
     * Each save copies the previous file to <code>migrated-hides.json.bak</code>.
     * If the file exists but cannot be read or parsed, it is left unchanged and the
     * store stays read-only for the session.
     */
    public final class MigratedHideStore
    {
        private static const FILE_NAME:String = "migrated-hides.json";
        private static const TMP_NAME:String = "migrated-hides.json.tmp";
        private static const BAK_NAME:String = "migrated-hides.json.bak";
        /** 3 = reference-only keys, file lives beside the destination client. */
        private static const STORE_VERSION:uint = 3;

        private var _file:File;
        private var _root:Object;
        private var _pairKey:String;
        private var _activeLookup:Object;
        private var _readOnly:Boolean;
        private var _loadError:String;
        private var _loadErrorReported:Boolean;

        public function MigratedHideStore()
        {
            if (s_instance)
                throw new SingletonClassError(MigratedHideStore);

            s_instance = this;
            _root = emptyRoot();
            _activeLookup = {};
        }

        public static function getInstance():MigratedHideStore
        {
            if (!s_instance)
                new MigratedHideStore();
            return s_instance;
        }

        public function get isBound():Boolean
        {
            return !_readOnly && _file != null && _pairKey != null && _pairKey.length > 0;
        }

        public function get readOnly():Boolean
        {
            return _readOnly;
        }

        public function get loadError():String
        {
            return _loadError;
        }

        public function get filePath():String
        {
            return _file ? _file.nativePath : "";
        }

        /**
         * Bind to the destination folder and one reference identity.
         * Loads that file once per folder; switching reference only swaps the in-memory set.
         */
        public function bind(directory:File, refKey:String):void
        {
            if (!directory || !refKey)
            {
                unbind();
                return;
            }

            var next:File = directory.resolvePath(FILE_NAME);
            var fileChanged:Boolean = !_file || _file.nativePath != next.nativePath;
            _pairKey = refKey;
            if (fileChanged)
            {
                _file = next;
                loadFromDisk();
            }
            rebuildLookup();
        }

        /** Leave Dual / single mode — hides are not applied. The file stays on disk. */
        public function unbind():void
        {
            _pairKey = null;
            _activeLookup = {};
        }

        /** Load error text for the UI, once per failed file. */
        public function takeLoadError():String
        {
            if (!_readOnly || !_loadError || _loadErrorReported)
                return null;
            _loadErrorReported = true;
            return Resources.getString("migratedHideUnreadable", filePath, _loadError);
        }

        public function isMigrated(category:String, id:uint):Boolean
        {
            if (!isBound || !category)
                return false;
            return _activeLookup[entryKey(category, id)] === true;
        }

        public function hasMigratedInCategory(category:String):Boolean
        {
            if (!isBound || !category)
                return false;
            var prefix:String = category + ":";
            for (var k:String in _activeLookup)
            {
                if (k.indexOf(prefix) == 0)
                    return true;
            }
            return false;
        }

        public function markMany(category:String, ids:Array):uint
        {
            if (!isBound || !category || !ids)
                return 0;
            var added:uint = 0;
            for (var i:uint = 0; i < ids.length; i++)
            {
                var id:uint = uint(ids[i]);
                if (id == 0)
                    continue;
                var key:String = entryKey(category, id);
                if (_activeLookup[key] === true)
                    continue;
                _activeLookup[key] = true;
                added++;
            }
            if (added > 0)
                persistActive();
            return added;
        }

        public function unmarkMany(category:String, ids:Array):uint
        {
            if (!isBound || !category || !ids)
                return 0;
            var removed:uint = 0;
            for (var i:uint = 0; i < ids.length; i++)
            {
                var id:uint = uint(ids[i]);
                var key:String = entryKey(category, id);
                if (_activeLookup[key] !== true)
                    continue;
                delete _activeLookup[key];
                removed++;
            }
            if (removed > 0)
                persistActive();
            return removed;
        }

        /**
         * For each { from, to } move whose from id is marked: unmarks from and marks to.
         * @return Records for restoreTransfers: { from, to, toWasMarked }.
         */
        public function transferMarks(category:String, moves:Array):Array
        {
            var records:Array = [];
            if (!isBound || !category || !moves)
                return records;
            for (var i:uint = 0; i < moves.length; i++)
            {
                var from:uint = uint(moves[i].from);
                var to:uint = uint(moves[i].to);
                var fromKey:String = entryKey(category, from);
                if (_activeLookup[fromKey] !== true || from == to)
                    continue;
                var toKey:String = entryKey(category, to);
                records.push({ from: from, to: to, toWasMarked: _activeLookup[toKey] === true });
                delete _activeLookup[fromKey];
                _activeLookup[toKey] = true;
            }
            if (records.length > 0)
                persistActive();
            return records;
        }

        public function restoreTransfers(category:String, records:Array):void
        {
            if (!isBound || !category || !records || records.length == 0)
                return;
            for (var i:uint = 0; i < records.length; i++)
            {
                _activeLookup[entryKey(category, uint(records[i].from))] = true;
                if (!records[i].toWasMarked)
                    delete _activeLookup[entryKey(category, uint(records[i].to))];
            }
            persistActive();
        }

        public function get pairKey():String
        {
            return _pairKey;
        }

        /** Copies the marks stored under fromKey to toKey and saves. False when nothing could be saved. */
        public function copyPair(fromKey:String, toKey:String):Boolean
        {
            if (_readOnly || !_file || !fromKey || !toKey)
                return false;
            if (!_root.pairs)
                _root.pairs = {};
            var list:Array = _root.pairs[fromKey] as Array;
            if (!list || list.length == 0 || fromKey == toKey)
                return true;
            _root.pairs[toKey] = JSON.parse(JSON.stringify(list));
            return saveToDisk();
        }

        public function removePair(key:String):Boolean
        {
            if (_readOnly || !_file || !key || !_root.pairs || _root.pairs[key] === undefined)
                return true;
            delete _root.pairs[key];
            return saveToDisk();
        }

        public function clearCurrentPair():uint
        {
            if (!isBound)
                return 0;
            var count:uint = 0;
            for (var k:String in _activeLookup)
                count++;
            _activeLookup = {};
            persistActive();
            return count;
        }

        private function entryKey(category:String, id:uint):String
        {
            return category + ":" + id;
        }

        private function emptyRoot():Object
        {
            return { version: STORE_VERSION, pairs: {} };
        }

        private function rebuildLookup():void
        {
            _activeLookup = {};
            if (!isBound || !_root || !_root.pairs)
                return;
            var list:Array = _root.pairs[_pairKey] as Array;
            if (!list)
                return;
            for (var i:uint = 0; i < list.length; i++)
            {
                var entry:Object = list[i];
                if (!entry || !entry.category)
                    continue;
                _activeLookup[entryKey(String(entry.category), uint(entry.id))] = true;
            }
        }

        private function persistActive():void
        {
            if (!isBound)
                return;
            if (!_root.pairs)
                _root.pairs = {};

            var list:Array = [];
            for (var k:String in _activeLookup)
            {
                var sep:int = k.lastIndexOf(":");
                if (sep <= 0)
                    continue;
                list.push({
                    category: k.substring(0, sep),
                    id: uint(k.substring(sep + 1))
                });
            }
            list.sortOn(["category", "id"], [Array.CASEINSENSITIVE, Array.NUMERIC]);
            _root.pairs[_pairKey] = list;
            saveToDisk();
        }

        private function loadFromDisk():void
        {
            _readOnly = false;
            _loadError = null;
            _loadErrorReported = false;
            _root = emptyRoot();
            if (!_file || !_file.exists)
                return;

            var stream:FileStream = new FileStream();
            try
            {
                stream.open(_file, FileMode.READ);
                var text:String = stream.readUTFBytes(stream.bytesAvailable);
                stream.close();
                if (!text || text.length == 0)
                    throw new Error("File is empty.");
                var parsed:Object = JSON.parse(text);
                if (!parsed || uint(parsed.version) != STORE_VERSION || !parsed.pairs || (parsed.pairs is Array))
                    throw new Error("Unsupported migrated-hides format.");
                _root = parsed;
            }
            catch (error:Error)
            {
                try { stream.close(); } catch (closeError:Error) {}
                _root = emptyRoot();
                _readOnly = true;
                _loadError = error.message;
            }
        }

        private function saveToDisk():Boolean
        {
            if (_readOnly || !_file || !_file.parent)
                return false;

            var tmp:File = _file.parent.resolvePath(TMP_NAME);
            var bak:File = _file.parent.resolvePath(BAK_NAME);
            var stream:FileStream = new FileStream();
            try
            {
                _root.version = STORE_VERSION;
                stream.open(tmp, FileMode.WRITE);
                stream.writeUTFBytes(JSON.stringify(_root));
                stream.close();
                if (_file.exists)
                    _file.copyTo(bak, true);
                tmp.moveTo(_file, true);
                return true;
            }
            catch (error:Error)
            {
                try { stream.close(); } catch (closeError:Error) {}
                Log.error(Resources.getString("migratedHideSaveFailed", filePath, error.message));
            }
            return false;
        }

        private static var s_instance:MigratedHideStore;
    }
}
