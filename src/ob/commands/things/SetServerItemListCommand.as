/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.utils.ServerItemListItem;

    public class SetServerItemListCommand extends WorkerCommand
    {
        public function SetServerItemListCommand(selectedIds:Vector.<uint>, items:Vector.<ServerItemListItem>,
                forceUpdate:Boolean = false, prevPageId:int = -1, nextPageId:int = -1)
        {
            super(selectedIds, items, forceUpdate, prevPageId, nextPageId);
        }
    }
}
