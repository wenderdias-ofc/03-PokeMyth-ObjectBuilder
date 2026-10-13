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
    import flash.filesystem.File;
    import flash.filesystem.FileMode;
    import flash.filesystem.FileStream;
    import flash.utils.Dictionary;

    import otlib.things.ThingCategory;

    /**
     * Reads PokeMyth items.lua and populates ServerItem names/attributes.
     * Constrained parser for:
     *   items = { section = { { id = N, name = "...", attributes = { ... } }, ... }, ... }
     */
    public class ItemsLuaReader
    {
        private var _file:String;
        private var _directory:String;
        private var _knownAttributes:Dictionary;
        private var _missingAttributes:Dictionary;
        private var _lastError:String;

        private var _source:String;
        private var _pos:int;
        private var _len:int;
        /** Root keys of items = { }, in file order, including empty tables. */
        private var _sectionNames:Array;

        public function ItemsLuaReader()
        {
            _knownAttributes = new Dictionary();
            _missingAttributes = new Dictionary();
        }

        public function get file():String
        {
            return _file;
        }
        public function get directory():String
        {
            return _directory;
        }
        public function get lastError():String
        {
            return _lastError;
        }

        public function getMissingAttributes():Array
        {
            var result:Array = [];
            for (var key:String in _missingAttributes)
                result.push(key);
            result.sort();
            return result;
        }

        public function setKnownAttributes(keys:Array):void
        {
            _knownAttributes = new Dictionary();
            if (!keys)
                return;
            for each (var key:String in keys)
            {
                if (key)
                    _knownAttributes[key.toLowerCase()] = true;
            }
        }

        public function read(path:String, items:ServerItemList):Boolean
        {
            _lastError = null;
            _missingAttributes = new Dictionary();

            if (!path)
            {
                _lastError = "items.lua path is empty";
                return false;
            }

            var luaFile:File = new File(path);
            if (!luaFile.exists || luaFile.isDirectory)
            {
                _lastError = "items.lua not found: " + path;
                return false;
            }

            if (!items)
            {
                _lastError = "ServerItemList is null";
                return false;
            }

            try
            {
                var stream:FileStream = new FileStream();
                stream.open(luaFile, FileMode.READ);
                _source = stream.readUTFBytes(stream.bytesAvailable);
                stream.close();

                _pos = 0;
                _len = _source.length;

                skipWsAndComments();
                if (!matchIdent("items"))
                {
                    _lastError = "Expected top-level 'items' table";
                    return false;
                }
                skipWsAndComments();
                if (!matchChar("="))
                {
                    _lastError = "Expected '=' after items";
                    return false;
                }

                _sectionNames = [];
                var root:Object = parseTable(true);
                if (!root)
                    return false;

                items.luaSections = _sectionNames;

                for each (var sectionName:String in _sectionNames)
                {
                    var sectionValue:* = root[sectionName];
                    if (!(sectionValue is Array))
                        continue;

                    var entries:Array = sectionValue as Array;
                    for each (var entry:* in entries)
                    {
                        if (!(entry is Object) || entry is Array || entry is String || entry is Number || entry is Boolean)
                            continue;
                        applyEntry(items, sectionName, entry as Object);
                    }
                }

                _file = luaFile.nativePath;
                _directory = luaFile.parent ? luaFile.parent.nativePath : "";
                return true;
            }
            catch (error:Error)
            {
                _lastError = error.message;
                return false;
            }

            return false;
        }

        private function applyEntry(items:ServerItemList, sectionName:String, entry:Object):void
        {
            var ids:Array = [];
            if (entry.hasOwnProperty("id") && entry["id"] != null)
            {
                ids.push(uint(entry["id"]));
            }
            else if (entry.hasOwnProperty("fromId") && entry.hasOwnProperty("toId"))
            {
                var fromId:uint = uint(entry["fromId"]);
                var toId:uint = uint(entry["toId"]);
                for (var rangeId:uint = fromId; rangeId <= toId; rangeId++)
                    ids.push(rangeId);
            }
            else
            {
                return;
            }

            for each (var id:uint in ids)
            {
                var item:ServerItem = items.getByServerId(id);
                if (!item)
                    continue;

                item.luaSection = sectionName;

                if (entry.hasOwnProperty("datCategory") && entry["datCategory"] != null)
                {
                    var rawCat:String = String(entry["datCategory"]);
                    if (rawCat == "missileMove" || rawCat == "missile_move")
                        item.datCategory = ThingCategory.MISSILE_MOVE;
                    else
                        item.datCategory = ThingCategory.luaKey(rawCat);
                }

                if (entry.hasOwnProperty("name") && entry["name"] != null)
                    item.nameXml = String(entry["name"]);
                if (entry.hasOwnProperty("article") && entry["article"] != null)
                    item.article = String(entry["article"]);
                if (entry.hasOwnProperty("plural") && entry["plural"] != null)
                    item.plural = String(entry["plural"]);

                if (entry.hasOwnProperty("attributes") && entry["attributes"] is Object && !(entry["attributes"] is Array))
                    parseAttributes(item, entry["attributes"] as Object);
            }
        }

        private function parseAttributes(item:ServerItem, attrs:Object):void
        {
            for (var key:String in attrs)
            {
                if (!key)
                    continue;

                var raw:* = attrs[key];
                var value:Object = convertAttributeValue(raw);
                item.setXmlAttribute(key, value);

                var keyLower:String = key.toLowerCase();
                if (!_knownAttributes[keyLower] &&
                    keyLower != "name" && keyLower != "article" && keyLower != "plural")
                {
                    _missingAttributes[key] = true;
                }
            }
        }

        /**
         * Converts Lua nested tables to Dictionary. Nested "value" → _parentValue for XML parity.
         */
        private function convertAttributeValue(raw:*):Object
        {
            if (raw is Array)
            {
                // Unexpected array value — stringify roughly
                return String(raw);
            }
            if (raw is Object && !(raw is String) && !(raw is Number) && !(raw is Boolean) && raw != null)
            {
                var dict:Dictionary = new Dictionary();
                var obj:Object = raw as Object;
                for (var k:String in obj)
                {
                    if (k == "value")
                    {
                        dict["_parentValue"] = obj[k];
                        dict["value"] = obj[k];
                    }
                    else
                    {
                        dict[k] = convertAttributeValue(obj[k]);
                    }
                }
                return dict;
            }
            if (raw is Boolean)
                return raw ? "1" : "0";
            if (raw is Number)
                return String(raw);
            if (raw == null)
                return "";
            return String(raw);
        }

        // ----------------------------------------------------------------------
        // Parser
        // ----------------------------------------------------------------------

        private function parseValue():*
        {
            skipWsAndComments();
            if (_pos >= _len)
            {
                _lastError = "Unexpected end of file";
                return null;
            }

            var ch:String = _source.charAt(_pos);
            if (ch == "{")
                return parseTableOrArray();
            if (ch == "\"" || ch == "'")
                return parseString();
            if (ch == "-" || (ch >= "0" && ch <= "9"))
                return parseNumber();
            if (matchIdent("true"))
                return true;
            if (matchIdent("false"))
                return false;
            if (matchIdent("nil"))
                return null;

            _lastError = "Unexpected token at position " + _pos;
            return null;
        }

        /**
         * Parses `{ ... }` as either a map (key = value pairs) or array of entries.
         * Section tables are arrays of item tables; attribute tables are maps.
         */
        private function parseTable(recordKeys:Boolean = false):Object
        {
            return parseTableOrArray(recordKeys) as Object;
        }

        private function parseTableOrArray(recordKeys:Boolean = false):*
        {
            if (!matchChar("{"))
            {
                _lastError = "Expected '{'";
                return null;
            }

            skipWsAndComments();
            if (matchChar("}"))
                return {};

            // Peek: if starts with `{` → array of tables; if ident `=` → map; if number/string → array of values
            var firstPos:int = _pos;
            skipWsAndComments();
            var isMap:Boolean = false;
            var isArray:Boolean = false;

            if (_source.charAt(_pos) == "{")
            {
                isArray = true;
            }
            else
            {
                // Look ahead for `key =` form
                var save:int = _pos;
                var keyGuess:String = readIdentOrStringKey();
                skipWsAndComments();
                if (keyGuess != null && _source.charAt(_pos) == "=")
                    isMap = true;
                else
                    isArray = true;
                _pos = save;
            }

            if (isMap)
            {
                var map:Object = {};
                while (true)
                {
                    skipWsAndComments();
                    if (matchChar("}"))
                        break;

                    var key:String = readIdentOrStringKey();
                    if (key == null)
                    {
                        _lastError = "Expected table key at position " + _pos;
                        return null;
                    }
                    skipWsAndComments();
                    if (!matchChar("="))
                    {
                        _lastError = "Expected '=' after key '" + key + "'";
                        return null;
                    }
                    var val:* = parseValue();
                    if (_lastError)
                        return null;
                    map[key] = val;
                    if (recordKeys && key && key.length > 0)
                        _sectionNames.push(key);

                    skipWsAndComments();
                    matchChar(",");
                    skipWsAndComments();
                    if (matchChar("}"))
                        break;
                }
                return map;
            }

            // Array form
            var arr:Array = [];
            while (true)
            {
                skipWsAndComments();
                if (matchChar("}"))
                    break;

                var elem:* = parseValue();
                if (_lastError)
                    return null;
                arr.push(elem);

                skipWsAndComments();
                matchChar(",");
                skipWsAndComments();
                if (matchChar("}"))
                    break;
            }
            return arr;
        }

        private function readIdentOrStringKey():String
        {
            skipWsAndComments();
            if (_pos >= _len)
                return null;
            var ch:String = _source.charAt(_pos);
            if (ch == "\"" || ch == "'")
                return parseString();
            return readIdent();
        }

        private function parseString():String
        {
            var quote:String = _source.charAt(_pos);
            if (quote != "\"" && quote != "'")
                return null;
            _pos++;
            var out:String = "";
            while (_pos < _len)
            {
                var c:String = _source.charAt(_pos);
                if (c == "\\")
                {
                    _pos++;
                    if (_pos >= _len)
                        break;
                    var esc:String = _source.charAt(_pos);
                    switch (esc)
                    {
                        case "n": out += "\n"; break;
                        case "t": out += "\t"; break;
                        case "r": out += "\r"; break;
                        case "\\": out += "\\"; break;
                        case "\"": out += "\""; break;
                        case "'": out += "'"; break;
                        default: out += esc; break;
                    }
                    _pos++;
                    continue;
                }
                if (c == quote)
                {
                    _pos++;
                    return out;
                }
                out += c;
                _pos++;
            }
            _lastError = "Unterminated string";
            return null;
        }

        private function parseNumber():Number
        {
            var start:int = _pos;
            if (_source.charAt(_pos) == "-")
                _pos++;
            while (_pos < _len)
            {
                var c:String = _source.charAt(_pos);
                if ((c >= "0" && c <= "9") || c == "." || c == "e" || c == "E" || c == "+")
                    _pos++;
                else
                    break;
            }
            return Number(_source.substring(start, _pos));
        }

        private function readIdent():String
        {
            skipWsAndComments();
            if (_pos >= _len)
                return null;
            var c:String = _source.charAt(_pos);
            if (!(c == "_" || (c >= "a" && c <= "z") || (c >= "A" && c <= "Z")))
                return null;
            var start:int = _pos;
            _pos++;
            while (_pos < _len)
            {
                c = _source.charAt(_pos);
                if (c == "_" || (c >= "a" && c <= "z") || (c >= "A" && c <= "Z") || (c >= "0" && c <= "9"))
                    _pos++;
                else
                    break;
            }
            return _source.substring(start, _pos);
        }

        private function matchIdent(expected:String):Boolean
        {
            skipWsAndComments();
            var save:int = _pos;
            var ident:String = readIdent();
            if (ident == expected)
                return true;
            _pos = save;
            return false;
        }

        private function matchChar(ch:String):Boolean
        {
            skipWsAndComments();
            if (_pos < _len && _source.charAt(_pos) == ch)
            {
                _pos++;
                return true;
            }
            return false;
        }

        private function skipWsAndComments():void
        {
            while (_pos < _len)
            {
                var c:String = _source.charAt(_pos);
                if (c == " " || c == "\t" || c == "\r" || c == "\n")
                {
                    _pos++;
                    continue;
                }
                // Line comments --
                if (c == "-" && _pos + 1 < _len && _source.charAt(_pos + 1) == "-")
                {
                    _pos += 2;
                    while (_pos < _len)
                    {
                        var end:String = _source.charAt(_pos);
                        if (end == "\n" || end == "\r")
                            break;
                        _pos++;
                    }
                    continue;
                }
                break;
            }
        }
    }
}
