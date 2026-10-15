/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    /** Reads server-item clones without writing the OTB. */
    public class GetServerItemSnapshotsCommand extends WorkerCommand
    {
        public function GetServerItemSnapshotsCommand(serverIds:Vector.<uint>)
        {
            super(serverIds);
        }
    }
}
