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

    import nail.logging.Log;

    import otlib.things.ThingCategory;

    /**
     * Writes PokeMyth items.lua from ServerItemList.
     * Emits the sections recorded from the file, in that order, including empty ones.
     * A luaSection that is not in that list is appended. Items with no section are
     * written into an existing "misc" section when the file has one; otherwise a
     * "misc" section is appended so the item is not dropped. The item's luaSection
     * field is left unchanged.
     */
    public class ItemsLuaWriter
    {
        private var _tagAttributeKeys:Array;
        private var _supportsFromToId:Boolean;
        private var _attributePriority:Object;

        public function ItemsLuaWriter()
        {
            _tagAttributeKeys = ["article", "name", "plural"];
            _supportsFromToId = true;
        }

        public function setTagAttributeKeys(keys:Array):void
        {
            if (keys && keys.length > 0)
                _tagAttributeKeys = keys;
        }

        public function setSupportsFromToId(supported:Boolean):void
        {
            _supportsFromToId = supported;
        }

        public function setAttributePriority(map:Object):void
        {
            _attributePriority = map;
        }

        public function write(filePath:String, items:ServerItemList):Boolean
        {
            if (!filePath || !items)
                return false;

            var targetFile:File = new File(filePath);
            var tempFile:File = new File(filePath + ".tmp");
            var stream:FileStream = new FileStream();

            try
            {
                stream.open(tempFile, FileMode.WRITE);

                var tagAttrsLookup:Object = {};
                for each (var tk:String in _tagAttributeKeys)
                    tagAttrsLookup[tk] = true;

                // File order first, including empty sections. Extra item sections append.
                var sections:Object = {};
                var seen:Object = {};
                var sectionNames:Array = [];
                var recorded:Array = items.luaSections;
                for each (var recordedName:* in recorded)
                {
                    var known:String = recordedName == null ? "" : String(recordedName);
                    if (known.length == 0 || seen[known])
                        continue;
                    seen[known] = true;
                    sectionNames.push(known);
                    sections[known] = [];
                }

                var itemsArray:Array = items.toArray();
                itemsArray.sortOn("id", Array.NUMERIC);

                for each (var item:ServerItem in itemsArray)
                {
                    if (!hasDefinitionData(item))
                        continue;

                    var section:String = item.luaSection;
                    if (!section || section.length == 0)
                    {
                        if (!seen["misc"])
                        {
                            seen["misc"] = true;
                            sectionNames.push("misc");
                            sections["misc"] = [];
                        }
                        section = "misc";
                    }
                    else if (!sections[section])
                    {
                        sections[section] = [];
                        seen[section] = true;
                        sectionNames.push(section);
                    }
                    sections[section].push(item);
                }

                stream.writeUTFBytes("items = {\n");

                var sectionCount:int = 0;
                for each (var secName:String in sectionNames)
                {
                    if (!sections[secName])
                        continue;

                    var list:Array = sections[secName] as Array;
                    stream.writeUTFBytes("\t" + secName + " = {\n");

                    if (list && list.length > 0)
                    {
                        var i:int = 0;
                        var len:int = list.length;
                        while (i < len)
                        {
                            var entry:ServerItem = list[i] as ServerItem;
                            var rangeEnd:int = _supportsFromToId ? findRangeEnd(list, i, len) : i;

                            if (rangeEnd > i)
                            {
                                stream.writeUTFBytes(formatEntry(entry, list[rangeEnd] as ServerItem, tagAttrsLookup));
                                i = rangeEnd + 1;
                            }
                            else
                            {
                                stream.writeUTFBytes(formatEntry(entry, null, tagAttrsLookup));
                                i++;
                            }
                        }
                    }

                    stream.writeUTFBytes("\t},\n");
                    sectionCount++;
                }

                stream.writeUTFBytes("}\n");
                stream.close();

                if (targetFile.exists)
                    targetFile.deleteFile();
                tempFile.moveTo(targetFile);
                return true;
            }
            catch (error:Error)
            {
                Log.error("ItemsLuaWriter error: " + error.message);
                try { stream.close(); } catch (e:Error) {}
                try { if (tempFile.exists) tempFile.deleteFile(); } catch (e2:Error) {}
                return false;
            }

            return false;
        }

        private function formatEntry(item:ServerItem, endItem:ServerItem, tagAttrsLookup:Object):String
        {
            var parts:Array = [];
            var isRange:Boolean = (endItem != null && endItem.id != item.id);

            if (isRange)
            {
                parts.push("fromId = " + item.id);
                parts.push("toId = " + endItem.id);
            }
            else
            {
                parts.push("id = " + item.id);
            }

            // Tag fields (name / article / plural)
            if (item.nameXml && item.nameXml.length > 0)
                parts.push("name = " + quoteString(item.nameXml));
            else if (item.name && item.name.length > 0)
                parts.push("name = " + quoteString(item.name));

            if (item.article && item.article.length > 0)
                parts.push("article = " + quoteString(item.article));
            if (item.plural && item.plural.length > 0)
                parts.push("plural = " + quoteString(item.plural));

            parts.push("datCategory = " + quoteString(ThingCategory.luaKey(item.datCategory)));

            var attrStr:String = formatAttributes(item, tagAttrsLookup);
            if (attrStr)
                parts.push("attributes = " + attrStr);

            return "\t\t{ " + parts.join(", ") + " },\n";
        }

        private function formatAttributes(item:ServerItem, tagAttrsLookup:Object):String
        {
            var attrs:Dictionary = item.getXmlAttributes();
            if (!attrs)
                return null;

            var keys:Array = [];
            for (var k:String in attrs)
            {
                if (k == "_parentValue")
                    continue;
                if (tagAttrsLookup[k])
                    continue;
                // name/article/plural written as top-level entry keys
                if (k == "name" || k == "article" || k == "plural")
                    continue;
                keys.push(k);
            }

            if (keys.length == 0)
                return null;

            keys.sort(Array.CASEINSENSITIVE);
            if (_attributePriority)
            {
                keys.sort(function(a:String, b:String):int
                {
                    var pA:int = (_attributePriority[a] !== undefined) ? _attributePriority[a] : int.MAX_VALUE;
                    var pB:int = (_attributePriority[b] !== undefined) ? _attributePriority[b] : int.MAX_VALUE;
                    if (pA != pB) return pA - pB;
                    var aLow:String = a.toLowerCase();
                    var bLow:String = b.toLowerCase();
                    if (aLow < bLow) return -1;
                    if (aLow > bLow) return 1;
                    return 0;
                });
            }

            var parts:Array = [];
            for each (var key:String in keys)
            {
                parts.push(key + " = " + formatValue(attrs[key]));
            }
            return "{ " + parts.join(", ") + " }";
        }

        private function formatValue(value:Object):String
        {
            if (value is Dictionary)
            {
                var dict:Dictionary = value as Dictionary;
                var nested:Array = [];

                // Prefer _parentValue as Lua "value"
                var parent:* = dict["_parentValue"];
                if (parent === undefined && dict["value"] !== undefined)
                    parent = dict["value"];

                if (parent !== undefined && parent !== null)
                {
                    // If only parent and no meaningful children → write scalar when string-like field
                    var childCount:int = 0;
                    for (var ck:String in dict)
                    {
                        if (ck == "_parentValue" || ck == "value")
                            continue;
                        childCount++;
                    }
                    if (childCount == 0)
                        return formatScalar(parent);
                    nested.push("value = " + formatScalar(parent));
                }

                var nestedKeys:Array = [];
                for (var nk:String in dict)
                {
                    if (nk == "_parentValue" || nk == "value")
                        continue;
                    nestedKeys.push(nk);
                }
                nestedKeys.sort(Array.CASEINSENSITIVE);
                for each (var nkey:String in nestedKeys)
                    nested.push(nkey + " = " + formatValue(dict[nkey]));

                return "{ " + nested.join(", ") + " }";
            }
            return formatScalar(value);
        }

        private function formatScalar(value:Object):String
        {
            if (value == null)
                return "nil";
            if (value is Boolean)
                return value ? "1" : "0";
            if (value is Number)
            {
                if (value == int(value))
                    return String(int(value));
                return String(value);
            }
            var s:String = String(value);
            // Pure integer string
            if (/^-?\d+$/.test(s))
                return s;
            // Float string
            if (/^-?\d+\.\d+$/.test(s))
                return s;
            return quoteString(s);
        }

        private function quoteString(str:String):String
        {
            if (!str)
                return '""';
            var escaped:String = str
                .replace(/\\/g, "\\\\")
                .replace(/"/g, "\\\"")
                .replace(/\n/g, "\\n")
                .replace(/\r/g, "\\r")
                .replace(/\t/g, "\\t");
            return "\"" + escaped + "\"";
        }

        private function findRangeEnd(itemsArray:Array, startIndex:int, len:int):int
        {
            var startItem:ServerItem = itemsArray[startIndex] as ServerItem;
            if (!hasDefinitionData(startItem))
                return startIndex;

            var endIndex:int = startIndex;
            for (var i:int = startIndex + 1; i < len; i++)
            {
                var nextItem:ServerItem = itemsArray[i] as ServerItem;
                if (!nextItem)
                    break;
                if (nextItem.id != (itemsArray[i - 1] as ServerItem).id + 1)
                    break;
                if (!areAttributesEqual(startItem, nextItem))
                    break;
                // Ranges keep one section
                if ((startItem.luaSection || "") != (nextItem.luaSection || ""))
                    break;
                var catA:String = startItem.datCategory || "item";
                var catB:String = nextItem.datCategory || "item";
                if (catA != catB)
                    break;
                endIndex = i;
            }
            return endIndex;
        }

        private function areAttributesEqual(a:ServerItem, b:ServerItem):Boolean
        {
            if (a.nameXml != b.nameXml)
                return false;
            if (a.article != b.article)
                return false;
            if (a.plural != b.plural)
                return false;
            return deepCompareDictionaries(a.getXmlAttributes(), b.getXmlAttributes());
        }

        private function deepCompareDictionaries(a:Dictionary, b:Dictionary):Boolean
        {
            var hasA:Boolean = a && countKeys(a) > 0;
            var hasB:Boolean = b && countKeys(b) > 0;
            if (!hasA && !hasB)
                return true;
            if (hasA != hasB)
                return false;

            var countA:int = 0;
            for (var key:String in a)
            {
                if (b[key] === undefined)
                    return false;
                var valA:Object = a[key];
                var valB:Object = b[key];
                if (valA is Dictionary && valB is Dictionary)
                {
                    if (!deepCompareDictionaries(valA as Dictionary, valB as Dictionary))
                        return false;
                }
                else if ((valA is Dictionary) != (valB is Dictionary))
                {
                    return false;
                }
                else if (valA != valB)
                {
                    return false;
                }
                countA++;
            }
            return countKeys(b) == countA;
        }

        private function countKeys(dict:Dictionary):int
        {
            var count:int = 0;
            for (var key:* in dict)
                count++;
            return count;
        }

        private function hasDefinitionData(item:ServerItem):Boolean
        {
            if (item.nameXml && item.nameXml.length > 0)
                return true;
            if (item.article && item.article.length > 0)
                return true;
            if (item.plural && item.plural.length > 0)
                return true;
            var attrs:Dictionary = item.getXmlAttributes();
            if (attrs && countKeys(attrs) > 0)
                return true;
            return false;
        }
    }
}
