/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.components
{
    import mx.core.ClassFactory;

    import spark.layouts.HorizontalAlign;
    import spark.layouts.VerticalLayout;

    import otlib.components.renders.ServerItemListRenderer;

    /**
     * OTB slot list sorted by Server ID (ascending).
     */
    public class ServerItemList extends ListBase
    {
        public function ServerItemList()
        {
            super();

            var layout:VerticalLayout = new VerticalLayout();
            layout.gap = 0;
            layout.horizontalAlign = HorizontalAlign.JUSTIFY;
            layout.useVirtualLayout = true;

            if (this.dataGroup)
                this.dataGroup.layout = layout;

            this.itemRenderer = new ClassFactory(ServerItemListRenderer);
            this.contextMenuEnabled = true;
            this.allowMultipleSelection = true;
        }
    }
}
