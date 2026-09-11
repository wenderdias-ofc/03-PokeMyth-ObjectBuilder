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

package otlib.utils
{
    import nail.errors.AbstractClassError;

    import otlib.things.ThingCategory;
    import otlib.things.ThingType;
    import otlib.animation.FrameGroup;
    import otlib.sprites.SpriteData;
    import otlib.things.FrameGroupType;
    import otlib.things.ThingData;

    public final class ThingUtils
    {
        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ThingUtils()
        {
            throw new AbstractClassError(ThingUtils);
        }

        // --------------------------------------------------------------------------
        // STATIC
        // --------------------------------------------------------------------------

        public static function createAlertThing(category:String, duration:uint):ThingType
        {
            var thing:ThingType = ThingType.create(0, category, false, duration);
            if (thing)
            {
                var frameGroup:FrameGroup = thing.getFrameGroup(FrameGroupType.DEFAULT);
                var spriteIndex:Vector.<uint> = frameGroup.spriteIndex;
                var length:uint = spriteIndex.length;
                for (var i:uint = 0; i < length; i++)
                {
                    spriteIndex[i] = 0xFFFFFFFF;
                }
            }
            return thing;
        }

        public static function isValid(thing:ThingType):Boolean
        {
            if (!thing)
                return false;

            var frameGroup:FrameGroup = thing.getFrameGroup(FrameGroupType.DEFAULT);
            if (!frameGroup)
                return false;

            return frameGroup.width != 0 && frameGroup.height != 0;
        }

        public static function isEmpty(thing:ThingType):Boolean
        {
            if (!thing)
                return true;

            for (var groupType:uint = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                var frameGroup:FrameGroup = thing.getFrameGroup(groupType);
                if (!frameGroup || !frameGroup.spriteIndex)
                    continue;

                for (var i:uint = 0; i < frameGroup.spriteIndex.length; i++)
                {
                    if (frameGroup.spriteIndex[i] != 0)
                        return false;
                }
            }

            return true;
        }

        /**
         * Force an OBD onto the category currently open in the editor.
         * Keeps OBD flags/sprites; only retargets storage and frame groups.
         */
        public static function applyTargetCategory(thingData:ThingData, category:String):void
        {
            if (!thingData || !thingData.thing)
                return;

            var target:String = ThingCategory.getCategory(category);
            if (!target)
                return;

            var thing:ThingType = thingData.thing;
            thing.category = target;

            var defaultGroup:FrameGroup = thing.getFrameGroup(FrameGroupType.DEFAULT);
            var walkingGroup:FrameGroup = thing.getFrameGroup(FrameGroupType.WALKING);

            if (ThingCategory.hasDirectionalSprites(target))
            {
                if (defaultGroup && !walkingGroup)
                {
                    thing.setFrameGroup(FrameGroupType.WALKING, defaultGroup.clone());
                    copySpriteGroup(thingData, FrameGroupType.DEFAULT, FrameGroupType.WALKING);
                }
            }
            else if (isFrameGroupVisuallyEmpty(thingData, FrameGroupType.DEFAULT)
                    && !isFrameGroupVisuallyEmpty(thingData, FrameGroupType.WALKING)
                    && walkingGroup)
            {
                thing.setFrameGroup(FrameGroupType.DEFAULT, walkingGroup.clone());
                copySpriteGroup(thingData, FrameGroupType.WALKING, FrameGroupType.DEFAULT);
            }
        }

        public static function applyTargetCategoryToList(list:Vector.<ThingData>, category:String):void
        {
            if (!list)
                return;

            for (var i:uint = 0; i < list.length; i++)
                applyTargetCategory(list[i], category);
        }

        private static function isFrameGroupVisuallyEmpty(thingData:ThingData, groupType:uint):Boolean
        {
            if (!thingData || !thingData.thing)
                return true;

            var frameGroup:FrameGroup = thingData.thing.getFrameGroup(groupType);
            if (!frameGroup)
                return true;

            var sprites:Vector.<SpriteData> = thingData.sprites ? thingData.sprites[groupType] : null;
            if (sprites)
            {
                for (var i:uint = 0; i < sprites.length; i++)
                {
                    if (sprites[i] && !sprites[i].isEmpty())
                        return false;
                }
                return true;
            }

            if (!frameGroup.spriteIndex)
                return true;

            for (var j:uint = 0; j < frameGroup.spriteIndex.length; j++)
            {
                if (frameGroup.spriteIndex[j] != 0)
                    return false;
            }
            return true;
        }

        private static function copySpriteGroup(thingData:ThingData, fromGroup:uint, toGroup:uint):void
        {
            if (!thingData || !thingData.sprites || !thingData.sprites[fromGroup])
                return;

            var source:Vector.<SpriteData> = thingData.sprites[fromGroup];
            var copy:Vector.<SpriteData> = new Vector.<SpriteData>(source.length, true);
            for (var i:uint = 0; i < source.length; i++)
                copy[i] = source[i] ? source[i].clone() : SpriteData.createSpriteData(0);

            thingData.sprites[toGroup] = copy;
        }

        public static function convertFrameGroups(thingData:ThingData, frameGroups:uint, improvedAnimations:Boolean, duration:uint, removeMounts:Boolean):void
        {
            if (thingData.thing.animateAlways || thingData.category != ThingCategory.OUTFIT)
                return;

            if (frameGroups == REMOVE_FRAME_GROUPS)
            {
                if (thingData.thing.frameGroups.length <= 1)
                    return;

                thingData.thing.removeFrameGroupState(improvedAnimations, duration, removeMounts);
                thingData.removeFrameGroupSprites();
            }
            else if (frameGroups == ADD_FRAME_GROUPS)
            {
                if (thingData.thing.frameGroups.length > 1)
                    return;

                thingData.thing.addFrameGroupState(improvedAnimations, duration);
                thingData.addFrameGroupSprites();
            }

            return;
        }

        public static var REMOVE_FRAME_GROUPS:uint = 0;
        public static var ADD_FRAME_GROUPS:uint = 1;
    }
}
