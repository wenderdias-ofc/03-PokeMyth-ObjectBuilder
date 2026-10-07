package otlib.things
{
    import flash.display.BitmapData;
    import flash.geom.Point;
    import flash.geom.Rectangle;
    import flash.utils.ByteArray;

    import otlib.animation.FrameGroup;
    import otlib.utils.SpriteExtent;

    /**
     * One horizontal or vertical shift per frame-group and pattern cell
     * (patternX / patternY / patternZ), from the union opaque box of every
     * animation frame and layer. The set is skipped when that shift would clip.
     */
    public final class PixelAligner
    {
        public static const CENTER:uint = 1;
        public static const FLOOR:uint = 2;
        public static const CENTER_THEN_FLOOR:uint = 3;

        public function PixelAligner()
        {
        }

        public static function center(groupCount:uint, frameGroupAt:Function,
                transparent:Boolean, tiles:IPixelTileStore):PixelAlignResult
        {
            return align(groupCount, frameGroupAt, transparent, tiles, centerShift);
        }

        public static function floor(groupCount:uint, frameGroupAt:Function,
                transparent:Boolean, tiles:IPixelTileStore):PixelAlignResult
        {
            return align(groupCount, frameGroupAt, transparent, tiles, floorShift);
        }

        public static function centerThenFloor(groupCount:uint, frameGroupAt:Function,
                transparent:Boolean, tiles:IPixelTileStore):PixelAlignResult
        {
            var first:PixelAlignResult = center(groupCount, frameGroupAt, transparent, tiles);
            var second:PixelAlignResult = floor(groupCount, frameGroupAt, transparent, tiles);
            var combined:PixelAlignResult = new PixelAlignResult();
            combined.changed = first.changed || second.changed;
            combined.skippedSets = first.skippedSets + second.skippedSets;
            combined.skippedFrames = first.skippedFrames + second.skippedFrames;
            return combined;
        }

        public static function alignMode(mode:uint, groupCount:uint, frameGroupAt:Function,
                transparent:Boolean, tiles:IPixelTileStore):PixelAlignResult
        {
            if (mode == FLOOR)
                return floor(groupCount, frameGroupAt, transparent, tiles);
            if (mode == CENTER_THEN_FLOOR)
                return centerThenFloor(groupCount, frameGroupAt, transparent, tiles);
            return center(groupCount, frameGroupAt, transparent, tiles);
        }

        /**
         * Horizontal center of the opaque union on the same axis the editor uses:
         * pixel (gridWidth - 1) >> 1. Y is unchanged.
         */
        private static function centerShift(bounds:Rectangle, grid:Rectangle):Point
        {
            var minX:int = bounds.x;
            var maxX:int = bounds.x + bounds.width - 1;
            var contentMid:int = (minX + maxX) >> 1;
            var gridMid:int = (int(grid.width) - 1) >> 1;
            return new Point(gridMid - contentMid, 0);
        }

        private static function floorShift(bounds:Rectangle, grid:Rectangle):Point
        {
            var maxY:int = bounds.y + bounds.height - 1;
            return new Point(0, (int(grid.height) - 1) - maxY);
        }

        private static function align(groupCount:uint, frameGroupAt:Function,
                transparent:Boolean, tiles:IPixelTileStore, shiftFor:Function):PixelAlignResult
        {
            var result:PixelAlignResult = new PixelAlignResult();
            if (frameGroupAt == null || tiles == null || groupCount == 0)
                return result;

            var emptyColor:uint = transparent ? 0x00FF00FF : 0xFFFF00FF;
            var grid:Rectangle = new Rectangle();
            for (var g:uint = 0; g < groupCount; g++)
            {
                var frameGroup:FrameGroup = frameGroupAt(g) as FrameGroup;
                if (!frameGroup)
                    continue;
                for (var z:uint = 0; z < frameGroup.patternZ; z++)
                {
                    for (var y:uint = 0; y < frameGroup.patternY; y++)
                    {
                        for (var x:uint = 0; x < frameGroup.patternX; x++)
                        {
                            var bounds:Rectangle = unionDirectionBounds(
                                    frameGroup, g, x, y, z, grid, emptyColor, tiles);
                            if (!bounds || grid.width <= 0)
                                continue;
                            var shift:Point = shiftFor(bounds, grid) as Point;
                            var dx:int = shift.x;
                            var dy:int = shift.y;
                            var minX:int = bounds.x;
                            var minY:int = bounds.y;
                            var maxX:int = bounds.x + bounds.width - 1;
                            var maxY:int = bounds.y + bounds.height - 1;
                            if (minX + dx < 0 || maxX + dx >= grid.width
                                    || minY + dy < 0 || maxY + dy >= grid.height)
                            {
                                result.skippedSets++;
                                result.skippedFrames += frameGroup.frames;
                                continue;
                            }
                            if (dx == 0 && dy == 0)
                                continue;
                            for (var f:uint = 0; f < frameGroup.frames; f++)
                            {
                                for (var l:uint = 0; l < frameGroup.layers; l++)
                                {
                                    if (translateFrame(frameGroup, g, l, x, y, z, f, dx, dy, emptyColor, tiles))
                                        result.changed = true;
                                }
                            }
                        }
                    }
                }
            }
            return result;
        }

        private static function unionDirectionBounds(frameGroup:FrameGroup, groupType:uint,
                patX:uint, patY:uint, patZ:uint, outSize:Rectangle,
                emptyColor:uint, tiles:IPixelTileStore):Rectangle
        {
            var union:Rectangle = null;
            outSize.width = 0;
            outSize.height = 0;
            for (var f:uint = 0; f < frameGroup.frames; f++)
            {
                for (var l:uint = 0; l < frameGroup.layers; l++)
                {
                    var composite:BitmapData = composeFrameBitmap(
                            frameGroup, groupType, l, patX, patY, patZ, f, emptyColor, tiles);
                    outSize.width = composite.width;
                    outSize.height = composite.height;
                    var bounds:Rectangle = measureContentBounds(composite);
                    composite.dispose();
                    if (!bounds)
                        continue;
                    if (!union)
                        union = bounds;
                    else
                    {
                        var x0:Number = Math.min(union.x, bounds.x);
                        var y0:Number = Math.min(union.y, bounds.y);
                        var x1:Number = Math.max(union.x + union.width, bounds.x + bounds.width);
                        var y1:Number = Math.max(union.y + union.height, bounds.y + bounds.height);
                        union = new Rectangle(x0, y0, x1 - x0, y1 - y0);
                    }
                }
            }
            return union;
        }

        private static function translateFrame(frameGroup:FrameGroup, groupType:uint,
                layer:uint, patX:uint, patY:uint, patZ:uint, frame:uint,
                dx:int, dy:int, emptyColor:uint, tiles:IPixelTileStore):Boolean
        {
            if (dx == 0 && dy == 0)
                return false;

            var size:uint = SpriteExtent.DEFAULT_SIZE;
            var fgWidth:uint = frameGroup.width;
            var fgHeight:uint = frameGroup.height;
            var composite:BitmapData = composeFrameBitmap(
                    frameGroup, groupType, layer, patX, patY, patZ, frame, emptyColor, tiles);
            var bounds:Rectangle = measureContentBounds(composite);
            if (!bounds)
            {
                composite.dispose();
                return false;
            }
            var minX:int = bounds.x;
            var minY:int = bounds.y;
            var maxX:int = bounds.x + bounds.width - 1;
            var maxY:int = bounds.y + bounds.height - 1;
            if (minX + dx < 0 || maxX + dx >= composite.width || minY + dy < 0 || maxY + dy >= composite.height)
            {
                composite.dispose();
                return false;
            }

            var shifted:BitmapData = new BitmapData(composite.width, composite.height, true, emptyColor);
            shifted.copyPixels(composite, composite.rect, new Point(dx, dy));
            composite.dispose();

            var wrote:Boolean = false;
            var rect32:Rectangle = new Rectangle(0, 0, size, size);
            var region:Rectangle = new Rectangle(0, 0, size, size);
            var tile:BitmapData = new BitmapData(size, size, true, emptyColor);
            var origin:Point = new Point();
            for (var w:uint = 0; w < fgWidth; w++)
            {
                for (var h:uint = 0; h < fgHeight; h++)
                {
                    var index:int = frameGroup.getSpriteIndex(w, h, layer, patX, patY, patZ, frame);
                    region.x = (fgWidth - w - 1) * size;
                    region.y = (fgHeight - h - 1) * size;
                    tile.fillRect(rect32, emptyColor);
                    tile.copyPixels(shifted, region, origin);

                    var sid:uint = tiles.spriteId(groupType, frameGroup, index);
                    var current:BitmapData = tiles.readSprite(groupType, frameGroup, index);
                    var skip:Boolean = false;
                    if (sid == 0 && !hasContent(tile))
                        skip = true;
                    else if (current && samePixels(current, tile))
                        skip = true;
                    if (current)
                        current.dispose();
                    if (skip)
                        continue;

                    var tilePixels:ByteArray = tile.getPixels(rect32);
                    if (tiles.writeSprite(groupType, frameGroup, index, tilePixels))
                        wrote = true;
                }
            }
            tile.dispose();
            shifted.dispose();
            return wrote;
        }

        private static function composeFrameBitmap(frameGroup:FrameGroup,
                groupType:uint, layer:uint, patX:uint, patY:uint, patZ:uint, frame:uint,
                emptyColor:uint, tiles:IPixelTileStore):BitmapData
        {
            var size:uint = SpriteExtent.DEFAULT_SIZE;
            var fgWidth:uint = frameGroup.width;
            var fgHeight:uint = frameGroup.height;
            var composite:BitmapData = new BitmapData(fgWidth * size, fgHeight * size, true, emptyColor);
            var rect32:Rectangle = new Rectangle(0, 0, size, size);
            var pt:Point = new Point();
            for (var w:uint = 0; w < fgWidth; w++)
            {
                for (var h:uint = 0; h < fgHeight; h++)
                {
                    var index:int = frameGroup.getSpriteIndex(w, h, layer, patX, patY, patZ, frame);
                    var bmp:BitmapData = tiles.readSprite(groupType, frameGroup, index);
                    if (!bmp)
                        continue;
                    pt.x = (fgWidth - w - 1) * size;
                    pt.y = (fgHeight - h - 1) * size;
                    composite.copyPixels(bmp, rect32, pt);
                    bmp.dispose();
                }
            }
            return composite;
        }

        private static function measureContentBounds(bmp:BitmapData):Rectangle
        {
            var minX:int = bmp.width;
            var minY:int = bmp.height;
            var maxX:int = -1;
            var maxY:int = -1;
            for (var y:int = 0; y < bmp.height; y++)
            {
                for (var x:int = 0; x < bmp.width; x++)
                {
                    if (!isContentPixel(bmp.getPixel32(x, y)))
                        continue;
                    if (x < minX) minX = x;
                    if (y < minY) minY = y;
                    if (x > maxX) maxX = x;
                    if (y > maxY) maxY = y;
                }
            }
            if (maxX < 0)
                return null;
            return new Rectangle(minX, minY, (maxX - minX) + 1, (maxY - minY) + 1);
        }

        private static function hasContent(bmp:BitmapData):Boolean
        {
            return measureContentBounds(bmp) != null;
        }

        private static function isContentPixel(pixel:uint):Boolean
        {
            return (pixel >>> 24) > 0 && pixel != 0xFFFF00FF;
        }

        private static function samePixels(a:BitmapData, b:BitmapData):Boolean
        {
            if (!a || !b || a.width != b.width || a.height != b.height)
                return false;
            var rect:Rectangle = new Rectangle(0, 0, a.width, a.height);
            var pa:ByteArray = a.getPixels(rect);
            var pb:ByteArray = b.getPixels(rect);
            if (pa.length != pb.length)
                return false;
            pa.position = 0;
            pb.position = 0;
            var length:uint = pa.length;
            for (var i:uint = 0; i < length; i++)
            {
                if (pa[i] != pb[i])
                    return false;
            }
            return true;
        }
    }
}
