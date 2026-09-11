/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    /** Fill the first N missing SIDs between min and max with CID 100 placeholders. */
    public class FillServerIdGapsCommand extends WorkerCommand
    {
        public function FillServerIdGapsCommand(count:uint)
        {
            super(count);
        }
    }
}
