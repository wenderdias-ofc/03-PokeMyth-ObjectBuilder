/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.items.ServerItemData;

    /** Writes every pending Item Editor clone, or nothing if one is invalid. */
    public class ApplyPendingServerItemsCommand extends WorkerCommand
    {
        public function ApplyPendingServerItemsCommand(items:Vector.<ServerItemData>, focusServerId:uint = 0)
        {
            super(items, focusServerId);
        }
    }
}
