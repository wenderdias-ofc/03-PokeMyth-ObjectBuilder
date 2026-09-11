/*
*  Shared browser-preview policy for Single and Dual modes.
*  Mirrors ObjectBuilder setThingData preview configuration (direction, blend, frame group, autoplay).
*/
package otlib.utils
{
    import nail.errors.AbstractClassError;

    import otlib.animation.FrameGroup;
    import otlib.components.ThingDataView;
    import otlib.things.FrameGroupType;
    import otlib.things.ThingCategory;
    import otlib.things.ThingData;

    public final class ThingPreviewPolicy
    {
        public function ThingPreviewPolicy()
        {
            throw new AbstractClassError(ThingPreviewPolicy);
        }

        /**
         * Apply standard browser-preview configuration to a ThingDataView.
         * - Directional categories: patternX = 2 (south), no blend layer
         * - Others: patternX = 0, blend layer on
         * - Prefer WALKING frame group, else DEFAULT
         * - Autoplay animation
         */
        public static function apply(view:ThingDataView, data:ThingData):void
        {
            if (!view)
                return;

            if (!data)
            {
                view.thingData = null;
                return;
            }

            // Warm bitmap cache (same as single-mode setThingData)
            data.getBitmap(new FrameGroup());

            view.thingData = data;

            if (ThingCategory.hasDirectionalSprites(data.category))
            {
                view.patternX = 2;
                view.drawBlendLayer = false;
            }
            else
            {
                view.patternX = 0;
                view.drawBlendLayer = true;
            }

            var frameGroupType:uint = FrameGroupType.WALKING;
            if (data.thing && !data.thing.getFrameGroup(frameGroupType))
                frameGroupType = FrameGroupType.DEFAULT;

            view.frameGroupType = frameGroupType;
            view.play();
        }

        /** Whether trainer-style colorize UI can apply (layered outfit frame group). */
        public static function canColorize(data:ThingData):Boolean
        {
            if (!data || !data.thing)
                return false;
            var fg:FrameGroup = data.thing.getFrameGroup(FrameGroupType.DEFAULT);
            return fg != null && fg.layers > 1;
        }

        /** Directional categories that show colorize chrome (outfit-like). */
        public static function isColorizeCategory(data:ThingData):Boolean
        {
            return data != null && ThingCategory.hasDirectionalSprites(data.category);
        }
    }
}
