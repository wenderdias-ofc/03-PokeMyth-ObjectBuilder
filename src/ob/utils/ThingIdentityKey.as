package ob.utils
{
    import flash.utils.ByteArray;
    import flash.utils.describeType;

    import by.blooddy.crypto.MD5;

    import otlib.animation.FrameDuration;
    import otlib.animation.FrameGroup;
    import otlib.things.ThingType;

    /**
     * Identity keys used by the duplicate finder. Sprites are compared by pixel digest,
     * so two sprite ids with identical pixels count as the same sprite.
     */
    public final class ThingIdentityKey
    {
        private static var _propertyNames:Array;

        public function ThingIdentityKey()
        {
        }

        /**
         * Every frame group's layout and animation, every sprite slot in order (empty slots
         * included) and every ThingType property. Null when the object has no visible sprite.
         */
        public static function strictKey(thing:ThingType, cache:SpriteHashCache):String
        {
            return build(thing, cache, true);
        }

        /** strictKey without the ThingType properties. */
        public static function spritesKey(thing:ThingType, cache:SpriteHashCache):String
        {
            return build(thing, cache, false);
        }

        /** ThingType property names compared by the strict key (id, category and frame groups excluded). */
        public static function propertyNames():Array
        {
            if (!_propertyNames)
            {
                var names:Array = [];
                for each (var variable:XML in describeType(ThingType)..variable)
                {
                    var name:String = String(variable.@name);
                    if (name != "id" && name != "category" && name != "frameGroups")
                        names.push(name);
                }
                names.sort();
                _propertyNames = names;
            }
            return _propertyNames;
        }

        public static function propertiesText(thing:ThingType):String
        {
            var names:Array = propertyNames();
            var parts:Array = [];
            for (var i:uint = 0; i < names.length; i++)
            {
                var value:* = thing[names[i]];
                parts.push(names[i] + "=" + (value is Array ? "[" + (value as Array).join(",") + "]" : String(value)));
            }
            return parts.join("\n");
        }

        private static function build(thing:ThingType, cache:SpriteHashCache, withProperties:Boolean):String
        {
            if (!thing || !cache || !thing.frameGroups)
                return null;

            var payload:ByteArray = new ByteArray();
            var visible:Boolean = false;
            for (var type:uint = 0; type < thing.frameGroups.length; type++)
            {
                var group:FrameGroup = thing.frameGroups[type] as FrameGroup;
                if (!group)
                    continue;

                payload.writeByte(type);
                payload.writeByte(group.width);
                payload.writeByte(group.height);
                payload.writeByte(group.exactSize);
                payload.writeByte(group.layers);
                payload.writeByte(group.patternX);
                payload.writeByte(group.patternY);
                payload.writeByte(group.patternZ);
                payload.writeByte(group.frames);
                if (group.frames > 1)
                {
                    payload.writeByte(group.animationMode);
                    payload.writeInt(group.loopCount);
                    payload.writeInt(group.startFrame);
                    var durations:Vector.<FrameDuration> = group.frameDurations;
                    var count:uint = durations ? durations.length : 0;
                    payload.writeUnsignedInt(count);
                    for (var d:uint = 0; d < count; d++)
                    {
                        var duration:FrameDuration = durations[d];
                        payload.writeUnsignedInt(duration ? duration.minimum : 0);
                        payload.writeUnsignedInt(duration ? duration.maximum : 0);
                    }
                }

                var spriteIndex:Vector.<uint> = group.spriteIndex;
                var length:uint = spriteIndex ? spriteIndex.length : 0;
                payload.writeUnsignedInt(length);
                for (var i:uint = 0; i < length; i++)
                {
                    if (cache.writeDigest(spriteIndex[i], payload))
                    {
                        visible = true;
                    }
                    else
                    {
                        payload.writeDouble(0);
                        payload.writeDouble(0);
                    }
                }
            }

            if (!visible)
            {
                payload.clear();
                return null;
            }

            if (withProperties)
                payload.writeUTFBytes(propertiesText(thing));

            var key:String = MD5.hashBytes(payload);
            payload.clear();
            return key;
        }
    }
}
