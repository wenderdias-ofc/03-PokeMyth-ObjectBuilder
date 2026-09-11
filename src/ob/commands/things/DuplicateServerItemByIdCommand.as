/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    /** Duplicate a server item by Server ID to the end of the OTB list. */
    public class DuplicateServerItemByIdCommand extends WorkerCommand
    {
        public function DuplicateServerItemByIdCommand(serverId:uint)
        {
            super(serverId);
        }
    }
}
