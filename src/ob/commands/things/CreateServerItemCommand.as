/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class CreateServerItemCommand extends WorkerCommand
    {
        public function CreateServerItemCommand(clientId:uint, datCategory:String = null)
        {
            super(clientId, datCategory);
        }
    }
}
