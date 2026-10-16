/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.items.ServerItemData;

    /**
     * Fill the first N missing SIDs between min and max.
     * startId 0 keeps client id 100 and category item.
     * A filled range is checked before anything is created.
     */
    public class FillServerIdGapsCommand extends WorkerCommand
    {
        public function FillServerIdGapsCommand(count:uint,
                startId:uint = 0,
                endId:uint = 0,
                category:String = null,
                otherPending:Vector.<ServerItemData> = null)
        {
            super(count, startId, endId, category, otherPending);
        }
    }
}
