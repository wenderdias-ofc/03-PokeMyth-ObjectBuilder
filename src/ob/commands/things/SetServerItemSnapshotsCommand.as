/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.items.ServerItemData;

    public class SetServerItemSnapshotsCommand extends WorkerCommand
    {
        public function SetServerItemSnapshotsCommand(items:Vector.<ServerItemData>)
        {
            super(items);
        }
    }
}
