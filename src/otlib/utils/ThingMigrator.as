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
    import flash.utils.ByteArray;

    import otlib.animation.FrameGroup;
    import otlib.sprites.SpriteStorage;
    import otlib.things.FrameGroupType;
    import otlib.things.ThingCategory;
    import otlib.things.ThingType;
    import otlib.things.ThingTypeStorage;

    /**
     * Copies a ThingType and its sprites from a source storage pair into a destination pair.
     */
    public class ThingMigrator
    {
        /**
         * Imports sprites used by sourceThing into destSprites and returns a cloned ThingType
         * with remapped sprite indices and destCategory set.
         */
        public static function cloneWithSprites(sourceThing:ThingType,
                sourceSprites:SpriteStorage,
                destSprites:SpriteStorage,
                destCategory:String):ThingType
        {
            if (!sourceThing || !sourceSprites || !destSprites)
                return null;

            if (!ThingCategory.getCategory(destCategory))
                return null;

            var spriteMap:Object = {};
            for (var groupType:uint = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                var fg:FrameGroup = sourceThing.getFrameGroup(groupType);
                if (!fg || !fg.spriteIndex)
                    continue;

                for (var s:uint = 0; s < fg.spriteIndex.length; s++)
                {
                    var srcSpriteId:uint = fg.spriteIndex[s];
                    if (srcSpriteId == 0 || spriteMap.hasOwnProperty(srcSpriteId.toString()))
                        continue;

                    var srcPixels:ByteArray = sourceSprites.getPixels(srcSpriteId);
                    if (!srcPixels)
                        continue;

                    if (srcPixels.length != SpriteExtent.DEFAULT_DATA_SIZE)
                    {
                        throw new Error("Sprite dimension mismatch: source sprite " + srcSpriteId +
                                " has " + srcPixels.length + " bytes, expected " + SpriteExtent.DEFAULT_DATA_SIZE);
                    }

                    var addResult:ChangeResult = destSprites.addSprite(srcPixels);
                    if (addResult.done && addResult.list && addResult.list.length > 0)
                    {
                        spriteMap[srcSpriteId.toString()] = addResult.list[0].id;
                    }
                }
            }

            var clonedThing:ThingType = sourceThing.clone();
            clonedThing.category = destCategory;

            for (groupType = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                fg = clonedThing.getFrameGroup(groupType);
                if (!fg || !fg.spriteIndex)
                    continue;

                for (s = 0; s < fg.spriteIndex.length; s++)
                {
                    var oldId:uint = fg.spriteIndex[s];
                    if (oldId != 0 && spriteMap.hasOwnProperty(oldId.toString()))
                    {
                        fg.spriteIndex[s] = spriteMap[oldId.toString()];
                    }
                }
            }

            return clonedThing;
        }

        /**
         * Replace an existing destination thing (keeps destId) with a full copy of sourceThing.
         */
        public static function replace(sourceThing:ThingType,
                sourceSprites:SpriteStorage,
                destThings:ThingTypeStorage,
                destSprites:SpriteStorage,
                destCategory:String,
                destId:uint):ChangeResult
        {
            var cloned:ThingType = cloneWithSprites(sourceThing, sourceSprites, destSprites, destCategory);
            if (!cloned)
                return new ChangeResult(null, false, "Failed to clone source thing");

            cloned.id = destId;
            return destThings.replaceThing(cloned, destCategory, destId);
        }

        /**
         * Append sourceThing as a new object in destCategory.
         */
        public static function addNew(sourceThing:ThingType,
                sourceSprites:SpriteStorage,
                destThings:ThingTypeStorage,
                destSprites:SpriteStorage,
                destCategory:String):ChangeResult
        {
            var cloned:ThingType = cloneWithSprites(sourceThing, sourceSprites, destSprites, destCategory);
            if (!cloned)
                return new ChangeResult(null, false, "Failed to clone source thing");

            return destThings.addThing(cloned, destCategory);
        }

        /**
         * Count unique non-zero sprite IDs used by a thing (approx sprites that would be imported).
         */
        public static function countSprites(thing:ThingType):uint
        {
            if (!thing)
                return 0;

            var seen:Object = {};
            var count:uint = 0;
            for (var groupType:uint = FrameGroupType.DEFAULT; groupType <= FrameGroupType.WALKING; groupType++)
            {
                var fg:FrameGroup = thing.getFrameGroup(groupType);
                if (!fg || !fg.spriteIndex)
                    continue;

                for (var s:uint = 0; s < fg.spriteIndex.length; s++)
                {
                    var id:uint = fg.spriteIndex[s];
                    if (id == 0 || seen.hasOwnProperty(id.toString()))
                        continue;
                    seen[id.toString()] = true;
                    count++;
                }
            }
            return count;
        }
    }
}
