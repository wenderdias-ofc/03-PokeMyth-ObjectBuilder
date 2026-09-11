/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class RemoveServerItemCommand extends WorkerCommand
    {
        public function RemoveServerItemCommand(serverIds:Vector.<uint>)
        {
            super(serverIds);
        }
    }
}
