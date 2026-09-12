/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  DropDownList for item-family DAT sections: custom rows, header skip, own-ID badges.
*/

package otlib.components
{
    import mx.collections.IList;
    import mx.core.ClassFactory;
    import mx.core.UIComponent;
    import mx.resources.ResourceManager;

    import spark.components.DropDownList;
    import spark.components.List;
    import spark.events.IndexChangeEvent;

    import otlib.components.renders.ItemFamilyPickerRenderer;

    [ResourceBundle("strings")]
    public class ItemFamilyPicker extends DropDownList
    {
        public function ItemFamilyPicker()
        {
            super();
            itemRenderer = new ClassFactory(ItemFamilyPickerRenderer);
            labelFunction = closedLabel;
            requireSelection = true;
            addEventListener(IndexChangeEvent.CHANGING, changingHandler);
            var tip:String = ResourceManager.getInstance().getString("strings", "itemFamilyPickerTooltip");
            if (tip && tip.length > 0)
                toolTip = tip;
        }

        public static function closedLabel(item:Object):String
        {
            if (!item)
                return "";
            if (item.closedLabel)
                return String(item.closedLabel);
            if (item.label)
                return String(item.label);
            return "";
        }

        public static function isSelectable(item:Object):Boolean
        {
            return item && item.enabled && item.data;
        }

        public function selectKey(key:String):int
        {
            var list:IList = dataProvider as IList;
            if (!list)
                return -1;

            var idx:int = 0;
            var i:int;
            for (i = 0; i < list.length; i++)
            {
                var row:Object = list.getItemAt(i);
                if (isSelectable(row) && String(row.data) == key)
                {
                    idx = i;
                    break;
                }
            }
            if (selectedIndex != idx)
                selectedIndex = idx;
            return idx;
        }

        private function changingHandler(event:IndexChangeEvent):void
        {
            var list:IList = dataProvider as IList;
            if (!list || event.newIndex < 0 || event.newIndex >= list.length)
                return;

            if (isSelectable(list.getItemAt(event.newIndex)))
                return;

            event.preventDefault();
            var dir:int = event.newIndex >= event.oldIndex ? 1 : -1;
            var next:int = nearestSelectable(event.newIndex, dir);
            if (next < 0)
                next = nearestSelectable(event.newIndex, -dir);
            if (next >= 0 && next != selectedIndex)
                callLater(applyIndex, [next]);
        }

        private function applyIndex(index:int):void
        {
            if (selectedIndex != index)
                selectedIndex = index;
        }

        private function nearestSelectable(from:int, dir:int):int
        {
            var list:IList = dataProvider as IList;
            if (!list)
                return -1;
            var i:int = from + dir;
            while (i >= 0 && i < list.length)
            {
                if (isSelectable(list.getItemAt(i)))
                    return i;
                i += dir;
            }
            return -1;
        }

        override protected function partAdded(partName:String, instance:Object):void
        {
            super.partAdded(partName, instance);
            if (partName == "dropDown")
            {
                if (instance is List)
                    List(instance).requestedMaxRowCount = 18;
                if (instance is UIComponent)
                    UIComponent(instance).maxHeight = 420;
            }
        }
    }
}
