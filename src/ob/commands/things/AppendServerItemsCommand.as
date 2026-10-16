/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.items.ServerItemData;

    /**
     * Append N placeholder server items after max SID.
     * startId 0 keeps client id 100 and category item.
     * A filled range is checked before anything is created.
     */
    public class AppendServerItemsCommand extends WorkerCommand
    {
        public function AppendServerItemsCommand(count:uint,
                startId:uint = 0,
                endId:uint = 0,
                category:String = null,
                otherPending:Vector.<ServerItemData> = null)
        {
            super(count, startId, endId, category, otherPending);
        }
    }
}
