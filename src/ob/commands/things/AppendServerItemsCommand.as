/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    /** Append N placeholder server items (CID 100) after max SID. */
    public class AppendServerItemsCommand extends WorkerCommand
    {
        public function AppendServerItemsCommand(count:uint)
        {
            super(count);
        }
    }
}
