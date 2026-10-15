/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.items.ServerItemData;

    /**
     * Checks a client-id range against the DAT and the server list.
     * otherPending holds buffered edits for server ids outside the selection.
     */
    public class ValidateClientIdRangeCommand extends WorkerCommand
    {
        public function ValidateClientIdRangeCommand(serverIds:Vector.<uint>,
                startId:uint,
                endId:uint,
                category:String,
                otherPending:Vector.<ServerItemData>)
        {
            super(serverIds, startId, endId, category, otherPending);
        }
    }
}
