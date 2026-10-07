package otlib.things
{
    import flash.display.BitmapData;
    import flash.utils.ByteArray;

    import otlib.animation.FrameGroup;

    /**
     * Tile pixels for one thing. readSprite returns a bitmap the caller disposes.
     * writeSprite persists pixels only when the aligner has decided they differ.
     */
    public interface IPixelTileStore
    {
        function readSprite(groupType:uint, frameGroup:FrameGroup, index:int):BitmapData;

        function spriteId(groupType:uint, frameGroup:FrameGroup, index:int):uint;

        function writeSprite(groupType:uint, frameGroup:FrameGroup, index:int, pixels:ByteArray):Boolean;
    }
}
