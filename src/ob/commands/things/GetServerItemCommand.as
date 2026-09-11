/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    /** Loads OTB + items.lua fields for a server ID without requiring a valid client/DAT thing. */
    public class GetServerItemCommand extends WorkerCommand
    {
        public function GetServerItemCommand(serverId:uint)
        {
            super(serverId);
        }
    }
}
