/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class SetCreatedThingIdsCommand extends WorkerCommand
    {
        public function SetCreatedThingIdsCommand(ids:Vector.<uint>, category:String)
        {
            super(ids, category);
        }
    }
}
