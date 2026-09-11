/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.components.renders
{
    import spark.components.Label;
    import spark.components.supportClasses.ItemRenderer;

    public class SpriteCandidateItemRenderer extends ItemRenderer
    {
        private var _label:Label;

        override protected function createChildren():void
        {
            super.createChildren();
            _label = new Label();
            _label.left = 4;
            _label.right = 4;
            _label.verticalCenter = 0;
            addElement(_label);
        }

        override public function set data(value:Object):void
        {
            super.data = value;

            if (value)
            {
                var clientId:uint = uint(value.clientId);
                var distance:Number = Number(value.distance);
                _label.text = "Client " + clientId + "  (distance: " + distance.toFixed(4) + ")";
            }
            else
            {
                _label.text = "";
            }
        }
    }
}
