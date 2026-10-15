/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.items
{
    import flash.utils.Dictionary;

    /**
     * Lightweight server item snapshot for worker/UI communication.
     * Includes OTB fields plus items.lua definition fields.
     */
    public class ServerItemData
    {
        public var id:uint;
        public var clientId:uint;
        public var datCategory:String = "item";
        public var type:uint;
        public var stackOrder:uint;
        public var hasStackOrder:Boolean;
        public var name:String;
        public var isCustomCreated:Boolean;

        public var unpassable:Boolean;
        public var blockMissiles:Boolean;
        public var blockPathfinder:Boolean;
        public var hasElevation:Boolean;
        public var forceUse:Boolean;
        public var multiUse:Boolean;
        public var pickupable:Boolean;
        public var movable:Boolean = true;
        public var stackable:Boolean;
        public var readable:Boolean;
        public var rotatable:Boolean;
        public var hangable:Boolean;
        public var hookSouth:Boolean;
        public var hookEast:Boolean;
        public var hasCharges:Boolean;
        public var ignoreLook:Boolean;
        public var allowDistanceRead:Boolean;
        public var isAnimation:Boolean;
        public var fullGround:Boolean;

        public var groundSpeed:uint;
        public var lightLevel:uint;
        public var lightColor:uint;
        public var maxReadChars:uint;
        public var maxReadWriteChars:uint;
        public var minimapColor:uint;
        public var tradeAs:uint;

        /** True when OTB sprite hash matches current DAT sprite */
        public var spriteHashMatch:Boolean;

        /** True when OTB entry exists for the current client item */
        public var hasEntry:Boolean;

        /** True when OTB flags differ from DAT thing */
        public var outOfSync:Boolean;

        /** Field name -> true when OTB value differs from DAT (for UI highlighting) */
        public var mismatchFields:Object;

        // ---- items.lua definition fields ----

        /** Display name from items.lua */
        public var nameXml:String;

        public var article:String;
        public var plural:String;

        /** Section in items.lua (fields, containers, misc, …) */
        public var luaSection:String;

        /**
         * Definition attributes as plain Object (AMF-safe).
         * Includes nested tables; may contain name/article/plural keys too.
         */
        public var xmlAttributes:Object;

        public static function fromServerItem(item:ServerItem, outOfSync:Boolean = false):ServerItemData
        {
            var data:ServerItemData = new ServerItemData();
            if (!item)
            {
                data.hasEntry = false;
                return data;
            }

            data.hasEntry = true;
            data.outOfSync = outOfSync;
            data.id = item.id;
            data.clientId = item.clientId;
            data.datCategory = item.datCategory ? item.datCategory : "item";
            data.type = item.type;
            data.stackOrder = item.stackOrder;
            data.hasStackOrder = item.hasStackOrder;
            data.name = item.name;
            data.isCustomCreated = item.isCustomCreated;

            data.unpassable = item.unpassable;
            data.blockMissiles = item.blockMissiles;
            data.blockPathfinder = item.blockPathfinder;
            data.hasElevation = item.hasElevation;
            data.forceUse = item.forceUse;
            data.multiUse = item.multiUse;
            data.pickupable = item.pickupable;
            data.movable = item.movable;
            data.stackable = item.stackable;
            data.readable = item.readable;
            data.rotatable = item.rotatable;
            data.hangable = item.hangable;
            data.hookSouth = item.hookSouth;
            data.hookEast = item.hookEast;
            data.hasCharges = item.hasCharges;
            data.ignoreLook = item.ignoreLook;
            data.allowDistanceRead = item.allowDistanceRead;
            data.isAnimation = item.isAnimation;
            data.fullGround = item.fullGround;

            data.groundSpeed = item.groundSpeed;
            data.lightLevel = item.lightLevel;
            data.lightColor = item.lightColor;
            data.maxReadChars = item.maxReadChars;
            data.maxReadWriteChars = item.maxReadWriteChars;
            data.minimapColor = item.minimapColor;
            data.tradeAs = item.tradeAs;

            data.nameXml = item.nameXml;
            data.article = item.article;
            data.plural = item.plural;
            data.luaSection = item.luaSection;
            data.xmlAttributes = dictionaryToObject(item.getXmlAttributes());

            return data;
        }

        public function clone():ServerItemData
        {
            var copy:ServerItemData = new ServerItemData();
            copy.id = id;
            copy.clientId = clientId;
            copy.datCategory = datCategory ? datCategory : "item";
            copy.type = type;
            copy.stackOrder = stackOrder;
            copy.hasStackOrder = hasStackOrder;
            copy.name = name;
            copy.isCustomCreated = isCustomCreated;
            copy.unpassable = unpassable;
            copy.blockMissiles = blockMissiles;
            copy.blockPathfinder = blockPathfinder;
            copy.hasElevation = hasElevation;
            copy.forceUse = forceUse;
            copy.multiUse = multiUse;
            copy.pickupable = pickupable;
            copy.movable = movable;
            copy.stackable = stackable;
            copy.readable = readable;
            copy.rotatable = rotatable;
            copy.hangable = hangable;
            copy.hookSouth = hookSouth;
            copy.hookEast = hookEast;
            copy.hasCharges = hasCharges;
            copy.ignoreLook = ignoreLook;
            copy.allowDistanceRead = allowDistanceRead;
            copy.isAnimation = isAnimation;
            copy.fullGround = fullGround;
            copy.groundSpeed = groundSpeed;
            copy.lightLevel = lightLevel;
            copy.lightColor = lightColor;
            copy.maxReadChars = maxReadChars;
            copy.maxReadWriteChars = maxReadWriteChars;
            copy.minimapColor = minimapColor;
            copy.tradeAs = tradeAs;
            copy.spriteHashMatch = spriteHashMatch;
            copy.hasEntry = hasEntry;
            copy.outOfSync = outOfSync;
            copy.mismatchFields = mismatchFields;
            copy.nameXml = nameXml;
            copy.article = article;
            copy.plural = plural;
            copy.luaSection = luaSection;
            copy.xmlAttributes = deepCopyObject(xmlAttributes);
            return copy;
        }

        /**
         * True when items.lua will emit this item.
         * Matches ItemsLuaWriter: a name, article, plural, or any attribute.
         */
        public function hasLuaDefinition():Boolean
        {
            if (nameXml && nameXml.length > 0)
                return true;
            if (article && article.length > 0)
                return true;
            if (plural && plural.length > 0)
                return true;
            if (!xmlAttributes)
                return false;
            for (var key:String in xmlAttributes)
            {
                if (key && key.length > 0)
                    return true;
            }
            return false;
        }

        /** True when every field the Item Editor form can change is equal. */
        public function sameForm(other:ServerItemData):Boolean
        {
            if (!other)
                return false;
            if (id != other.id || clientId != other.clientId)
                return false;
            if ((datCategory || "") != (other.datCategory || ""))
                return false;
            if (type != other.type || stackOrder != other.stackOrder || hasStackOrder != other.hasStackOrder)
                return false;
            if ((name || "") != (other.name || ""))
                return false;
            if (unpassable != other.unpassable || blockMissiles != other.blockMissiles)
                return false;
            if (blockPathfinder != other.blockPathfinder || hasElevation != other.hasElevation)
                return false;
            if (forceUse != other.forceUse || multiUse != other.multiUse)
                return false;
            if (pickupable != other.pickupable || movable != other.movable)
                return false;
            if (stackable != other.stackable || readable != other.readable)
                return false;
            if (rotatable != other.rotatable || hangable != other.hangable)
                return false;
            if (hookSouth != other.hookSouth || hookEast != other.hookEast)
                return false;
            if (ignoreLook != other.ignoreLook || isAnimation != other.isAnimation)
                return false;
            if (fullGround != other.fullGround)
                return false;
            if (groundSpeed != other.groundSpeed || lightLevel != other.lightLevel)
                return false;
            if (lightColor != other.lightColor || maxReadChars != other.maxReadChars)
                return false;
            if (maxReadWriteChars != other.maxReadWriteChars || minimapColor != other.minimapColor)
                return false;
            if (tradeAs != other.tradeAs)
                return false;
            if ((nameXml || "") != (other.nameXml || ""))
                return false;
            if ((article || "") != (other.article || ""))
                return false;
            if ((plural || "") != (other.plural || ""))
                return false;
            if ((luaSection || "") != (other.luaSection || ""))
                return false;
            return attributesEqual(xmlAttributes, other.xmlAttributes);
        }

        private static function attributesEqual(a:Object, b:Object):Boolean
        {
            if (a == b)
                return true;
            if (!a || !b)
                return !a && !b;
            var key:String;
            for (key in a)
            {
                if (!b.hasOwnProperty(key) || String(a[key]) != String(b[key]))
                    return false;
            }
            for (key in b)
            {
                if (!a.hasOwnProperty(key))
                    return false;
            }
            return true;
        }

        public function applyTo(item:ServerItem):void
        {
            if (!item)
                return;

            if (clientId > 0)
                item.clientId = clientId;
            else
                item.clientId = ServerItemList.PLACEHOLDER_CLIENT_ID;
            item.datCategory = datCategory && datCategory.length > 0 ? datCategory : "item";
            item.type = type;
            item.stackOrder = stackOrder;
            item.hasStackOrder = hasStackOrder;
            item.name = name;
            item.isCustomCreated = isCustomCreated;

            item.unpassable = unpassable;
            item.blockMissiles = blockMissiles;
            item.blockPathfinder = blockPathfinder;
            item.hasElevation = hasElevation;
            item.forceUse = forceUse;
            item.multiUse = multiUse;
            item.pickupable = pickupable;
            item.movable = movable;
            item.stackable = stackable;
            item.readable = readable;
            item.rotatable = rotatable;
            item.hangable = hangable;
            item.hookSouth = hookSouth;
            item.hookEast = hookEast;
            item.hasCharges = hasCharges;
            item.ignoreLook = ignoreLook;
            item.allowDistanceRead = allowDistanceRead;
            item.isAnimation = isAnimation;
            item.fullGround = fullGround;

            item.groundSpeed = groundSpeed;
            item.lightLevel = lightLevel;
            item.lightColor = lightColor;
            item.maxReadChars = maxReadChars;
            item.maxReadWriteChars = maxReadWriteChars;
            item.minimapColor = minimapColor;
            item.tradeAs = tradeAs;

            // items.lua fields
            if (luaSection !== null)
                item.luaSection = luaSection;

            if (xmlAttributes)
            {
                item.setXmlAttributesFromObject(xmlAttributes);
            }

            if (nameXml != null)
                item.nameXml = nameXml;
            if (article != null)
                item.article = article;
            if (plural != null)
                item.plural = plural;
        }

        public static function dictionaryToObject(dict:Dictionary):Object
        {
            if (!dict)
                return null;
            var obj:Object = {};
            var hasAny:Boolean = false;
            for (var key:String in dict)
            {
                obj[key] = copyAttrValue(dict[key]);
                hasAny = true;
            }
            return hasAny ? obj : null;
        }

        public static function deepCopyObject(src:Object):Object
        {
            if (!src)
                return null;
            if (src is Dictionary)
                return dictionaryToObject(src as Dictionary);
            var obj:Object = {};
            for (var key:String in src)
                obj[key] = copyAttrValue(src[key]);
            return obj;
        }

        private static function copyAttrValue(value:*):*
        {
            if (value is Dictionary)
                return dictionaryToObject(value as Dictionary);
            if (value is Array)
            {
                var arr:Array = value as Array;
                var out:Array = new Array(arr.length);
                for (var i:int = 0; i < arr.length; i++)
                    out[i] = copyAttrValue(arr[i]);
                return out;
            }
            if (value != null && typeof value == "object")
            {
                var obj:Object = {};
                for (var k:String in value)
                    obj[k] = copyAttrValue(value[k]);
                return obj;
            }
            return value;
        }
    }
}
