/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class ReloadServerItemCommand extends WorkerCommand
    {
        public function ReloadServerItemCommand(clientId:uint, datCategory:String = null)
        {
            super(clientId, datCategory);
        }
    }
}
