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

    /**
     * Dual-mode sidecar: migrated reference thing ids keyed by pair fingerprint.
     * UI + JSON only — never touches DAT/SPR on disk.
     */
    public final class MigratedHideStore
    {
        private static const FILE_NAME:String = "migrated-hides.json";

        private var _file:File;
        private var _root:Object;
        private var _pairKey:String;
        private var _activeLookup:Object;

        public function MigratedHideStore()
        {
            if (s_instance)
                throw new SingletonClassError(MigratedHideStore);

            s_instance = this;

            var settingsDir:File = File.applicationStorageDirectory.resolvePath("settings");
            settingsDir.createDirectory();
            _file = settingsDir.resolvePath(FILE_NAME);
            _root = { version: 1, pairs: {} };
            _activeLookup = {};
            loadFromDisk();
        }

        public static function getInstance():MigratedHideStore
        {
            if (!s_instance)
                new MigratedHideStore();
            return s_instance;
        }

        public function get isBound():Boolean
        {
            return _pairKey != null && _pairKey.length > 0;
        }

        public function get pairKey():String
        {
            return _pairKey;
        }

        /** Bind to a Dual ref+dest pair. Loads that pair's migrated set into memory. */
        public function bindPair(key:String):void
        {
            _pairKey = key;
            rebuildLookup();
        }

        /** Leave Dual / single mode — no hides applied. */
        public function unbind():void
        {
            _pairKey = null;
            _activeLookup = {};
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

        public function getMigratedIds(category:String):Vector.<uint>
        {
            var out:Vector.<uint> = new Vector.<uint>();
            if (!isBound || !category)
                return out;

            var prefix:String = category + ":";
            for (var k:String in _activeLookup)
            {
                if (k.indexOf(prefix) != 0)
                    continue;
                out.push(uint(k.substring(prefix.length)));
            }
            out.sort(Array.NUMERIC);
            return out;
        }

        public function mark(category:String, id:uint):Boolean
        {
            if (!isBound || !category || id == 0)
                return false;
            var key:String = entryKey(category, id);
            if (_activeLookup[key] === true)
                return false;
            _activeLookup[key] = true;
            persistActive();
            return true;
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

        public function unmark(category:String, id:uint):Boolean
        {
            if (!isBound || !category)
                return false;
            var key:String = entryKey(category, id);
            if (_activeLookup[key] !== true)
                return false;
            delete _activeLookup[key];
            persistActive();
            return true;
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
            if (!_file.exists)
                return;
            var stream:FileStream = new FileStream();
            try
            {
                stream.open(_file, FileMode.READ);
                var text:String = stream.readUTFBytes(stream.bytesAvailable);
                stream.close();
                if (!text || text.length == 0)
                    return;
                var parsed:Object = JSON.parse(text);
                if (parsed && parsed.pairs)
                    _root = parsed;
            }
            catch (error:Error)
            {
                try { stream.close(); } catch (closeError:Error) {}
                _root = { version: 1, pairs: {} };
            }
        }

        private function saveToDisk():void
        {
            var stream:FileStream = new FileStream();
            try
            {
                if (!_root.version)
                    _root.version = 1;
                stream.open(_file, FileMode.WRITE);
                stream.writeUTFBytes(JSON.stringify(_root));
                stream.close();
            }
            catch (error:Error)
            {
                try { stream.close(); } catch (closeError:Error) {}
            }
        }

        private static var s_instance:MigratedHideStore;
    }
}
