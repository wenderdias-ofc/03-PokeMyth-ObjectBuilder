/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.components
{
    import mx.core.ClassFactory;

    import spark.layouts.HorizontalAlign;
    import spark.layouts.VerticalLayout;

    import otlib.components.renders.ServerItemListRenderer;
    import otlib.utils.ServerItemListItem;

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

        /**
         * Copies name, client id, category, and sync state onto the row with this
         * server id and refreshes that renderer. Replaces the thumbnail only when
         * the client id or category changed. Does not change scroll or selection.
         */
        public function updateItemInPlace(incoming:ServerItemListItem):void
        {
            if (!incoming || !dataProvider)
                return;

            var index:int = getIndexById(incoming.serverId);
            if (index < 0)
                return;

            var current:ServerItemListItem = dataProvider.getItemAt(index) as ServerItemListItem;
            if (!current)
                return;

            var currentCat:String = current.datCategory ? current.datCategory : "";
            var incomingCat:String = incoming.datCategory ? incoming.datCategory : "";
            var hasThumbnail:Boolean = incoming.pixels != null || incoming.thing != null || incoming.frameGroup != null;
            var lookChanged:Boolean = hasThumbnail
                    && (current.clientId != incoming.clientId || currentCat != incomingCat);
            if (!lookChanged
                    && current.name == incoming.name
                    && current.outOfSync == incoming.outOfSync
                    && current.dirty == incoming.dirty)
                return;

            current.name = incoming.name;
            current.outOfSync = incoming.outOfSync;
            current.dirty = incoming.dirty;
            if (lookChanged)
            {
                current.clientId = incoming.clientId;
                current.datCategory = incoming.datCategory;
                current.dispose();
                current.thing = incoming.thing;
                current.frameGroup = incoming.frameGroup;
                current.pixels = incoming.pixels;
            }
            dataProvider.itemUpdated(current);
        }

        public function noteRowChanged(row:ServerItemListItem):void
        {
            if (row && dataProvider)
                dataProvider.itemUpdated(row);
        }
    }
}
