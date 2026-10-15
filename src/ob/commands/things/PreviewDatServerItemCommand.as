/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    /** Builds a DAT snapshot for one server id without writing the OTB. */
    public class PreviewDatServerItemCommand extends WorkerCommand
    {
        public function PreviewDatServerItemCommand(serverId:uint)
        {
            super(serverId);
        }
    }
}
