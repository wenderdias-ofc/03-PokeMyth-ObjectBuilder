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
    import flash.display.BitmapData;
    import flash.utils.ByteArray;

    import otlib.animation.FrameGroup;
    import otlib.components.IListObject;
    import otlib.things.FrameGroupType;
    import otlib.things.ThingType;

    public class ThingListItem implements IListObject
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        public var thing:ThingType;
        public var frameGroup:FrameGroup;
        public var pixels:ByteArray;

        /** Server ID from items.otb (if loaded), 0 if not available */
        public var serverId:uint;

        /** True when items.otb has an entry for this client item */
        public var hasOtbEntry:Boolean;

        /** True when OTB flags differ from DAT */
        public var otbOutOfSync:Boolean;

        /** True when OTB was loaded for the current session */
        public var otbLoaded:Boolean;

        /** Cached cropped bitmap for grid renderer (cropped to non-transparent bounds) */
        public var croppedBitmap:BitmapData;

        private var _gridThumb:BitmapData;
        private var _gridThumbSize:uint = 0;

        private var _bitmap:BitmapData;

        // --------------------------------------
        // Getters / Setters
        // --------------------------------------

        public function get id():uint
        {
            return thing ? thing.id : 0;
        }

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ThingListItem()
        {
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        // --------------------------------------
        // Public
        // --------------------------------------

        public function get hasThumbnail():Boolean
        {
            return _bitmap != null || (pixels != null && pixels.length > 0);
        }

        public function getBitmap(backgroundColor:uint = 0x00000000):BitmapData
        {
            if (pixels && thing && frameGroup && !_bitmap)
            {
                pixels.position = 0;
                var bw:int = int(frameGroup.width) * SpriteExtent.DEFAULT_SIZE;
                var bh:int = int(frameGroup.height) * SpriteExtent.DEFAULT_SIZE;
                if (bw < 1)
                    bw = SpriteExtent.DEFAULT_SIZE;
                if (bh < 1)
                    bh = SpriteExtent.DEFAULT_SIZE;
                if (bw > 512)
                    bw = 512;
                if (bh > 512)
                    bh = 512;
                if (pixels.length == bw * bh * 4)
                {
                    _bitmap = new BitmapData(bw, bh, true, backgroundColor);
                    _bitmap.setPixels(_bitmap.rect, pixels);
                }
                pixels.clear();
                pixels = null;
            }
            return _bitmap;
        }

        /**
         * Pre-scaled square thumbnail for grid cells. Always returns size×size (or null).
         */
        public function getGridThumbnail(size:uint):BitmapData
        {
            if (size < 1)
                size = 1;

            if (_gridThumb && _gridThumbSize == size)
                return _gridThumb;

            // Keep previous thumb until a new one is ready so a layout size-flicker
            // never leaves BitmapImage pointing at a disposed BitmapData (blank cells).
            var previous:BitmapData = _gridThumb;

            var full:BitmapData = getBitmap();
            if (!full)
                return previous;

            if (!croppedBitmap)
            {
                var cropped:BitmapData = BitmapUtils.cropToTransparency(full);
                if (cropped && cropped != full)
                    croppedBitmap = cropped;
            }

            var source:BitmapData = croppedBitmap ? croppedBitmap : full;
            var next:BitmapData = BitmapUtils.scaleToFit(source, size);
            if (!next)
                return previous;

            _gridThumb = next;
            _gridThumbSize = size;
            if (previous && previous != next)
                previous.dispose();
            return _gridThumb;
        }

        /**
         * Disposes all resources held by this item.
         * Call this when the item is removed from the list to prevent memory leaks.
         */
        public function dispose():void
        {
            if (_bitmap)
            {
                _bitmap.dispose();
                _bitmap = null;
            }
            if (croppedBitmap)
            {
                croppedBitmap.dispose();
                croppedBitmap = null;
            }
            if (_gridThumb)
            {
                _gridThumb.dispose();
                _gridThumb = null;
            }
            _gridThumbSize = 0;
            if (pixels)
            {
                pixels.clear();
                pixels = null;
            }
            thing = null;
            frameGroup = null;
        }
    }
}
