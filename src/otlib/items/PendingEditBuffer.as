/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.items
{
    /**
     * UI-side pending OTB edits, keyed by server id.
     * The worker is unchanged until Apply or Compile.
     * Bulk edits (sections, client ids) write through <code>put</code>.
     */
    public class PendingEditBuffer
    {
        private var _entries:Object = {};
        private var _keep:Object = {};
        private var _count:int;

        public function get count():int
        {
            return _count;
        }

        public function has(serverId:uint):Boolean
        {
            return serverId > 0 && _entries[serverId] != null;
        }

        /** A clone, so callers cannot change the stored entry. */
        public function getEntry(serverId:uint):ServerItemData
        {
            var stored:ServerItemData = _entries[serverId] as ServerItemData;
            return stored ? stored.clone() : null;
        }

        public function keepsDirty(serverId:uint):Boolean
        {
            return _keep[serverId] == true;
        }

        /**
         * Stores a clone. <code>keepDirty</code> keeps the id pending even when
         * the form later matches the loaded snapshot (Reload from DAT).
         */
        public function put(data:ServerItemData, keepDirty:Boolean = false):void
        {
            if (!data || !data.hasEntry || data.id == 0)
                return;
            if (_entries[data.id] == null)
                _count++;
            _entries[data.id] = data.clone();
            if (keepDirty)
                _keep[data.id] = true;
            else
                delete _keep[data.id];
        }

        public function remove(serverId:uint):void
        {
            if (serverId == 0 || _entries[serverId] == null)
                return;
            delete _entries[serverId];
            delete _keep[serverId];
            _count--;
        }

        public function removeIds(ids:Vector.<uint>):void
        {
            if (!ids)
                return;
            var i:int = 0;
            while (i < ids.length)
            {
                remove(ids[i]);
                i++;
            }
        }

        public function clear():void
        {
            _entries = {};
            _keep = {};
            _count = 0;
        }

        public function toVector():Vector.<ServerItemData>
        {
            var items:Vector.<ServerItemData> = new Vector.<ServerItemData>();
            for (var key:String in _entries)
            {
                var entry:ServerItemData = _entries[key] as ServerItemData;
                if (entry)
                    items.push(entry.clone());
            }
            return items;
        }
    }
}
