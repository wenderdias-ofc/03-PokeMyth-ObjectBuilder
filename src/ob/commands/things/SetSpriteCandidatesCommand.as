/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class SetSpriteCandidatesCommand extends WorkerCommand
    {
        public function SetSpriteCandidatesCommand(candidates:Array)
        {
            super(candidates);
        }
    }
}
