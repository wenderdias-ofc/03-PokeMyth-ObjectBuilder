/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package otlib.events
{
    import flash.events.Event;

    import otlib.items.ServerItemData;

    public class ServerItemPanelEvent extends Event
    {
        public static const SERVER_ITEM_ACTION:String = "serverItemAction";

        public var action:String;
        public var serverItemData:ServerItemData;

        public function ServerItemPanelEvent(action:String, serverItemData:ServerItemData = null)
        {
            super(SERVER_ITEM_ACTION, true, true);
            this.action = action;
            this.serverItemData = serverItemData;
        }

        override public function clone():Event
        {
            return new ServerItemPanelEvent(action, serverItemData);
        }
    }
}
