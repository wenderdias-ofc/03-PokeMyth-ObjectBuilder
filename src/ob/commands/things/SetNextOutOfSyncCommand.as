/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class SetNextOutOfSyncCommand extends WorkerCommand
    {
        public function SetNextOutOfSyncCommand(serverId:uint, clientId:uint, category:String)
        {
            super(serverId, clientId, category);
        }
    }
}
