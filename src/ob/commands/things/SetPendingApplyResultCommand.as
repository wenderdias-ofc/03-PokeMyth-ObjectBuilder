/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class SetPendingApplyResultCommand extends WorkerCommand
    {
        public function SetPendingApplyResultCommand(success:Boolean, failedId:uint = 0)
        {
            super(success, failedId);
        }
    }
}
