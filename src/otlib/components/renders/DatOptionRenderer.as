/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.components.renders
{
    import flash.display.DisplayObject;
    import flash.utils.Dictionary;

    import spark.skins.spark.DefaultItemRenderer;

    import ob.theme.Theme;

    /**
     * Drop-down row that paints the DAT value in green.
     * The DropDownList (or any ancestor) stores that index in <code>datIndex</code>.
     * The open list's item renderer owner is the inner List, so the lookup walks parents.
     */
    public class DatOptionRenderer extends DefaultItemRenderer
    {
        public static const datIndex:Dictionary = new Dictionary();

        override public function set data(value:Object):void
        {
            super.data = value;
            applyDatColor();
        }

        override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            super.updateDisplayList(unscaledWidth, unscaledHeight);
            applyDatColor();
        }

        private function applyDatColor():void
        {
            var want:int = -1;
            var node:DisplayObject = owner as DisplayObject;
            while (node)
            {
                if (datIndex[node] !== undefined)
                {
                    want = int(datIndex[node]);
                    break;
                }
                node = node.parent;
            }

            var match:Boolean = want >= 0 && itemIndex == want;
            setStyle("color", match ? Theme.SUCCESS : Theme.TEXT_PRIMARY);
        }
    }
}
