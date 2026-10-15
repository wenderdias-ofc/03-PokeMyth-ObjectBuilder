/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.items.ServerItemData;

    public class SetDatPreviewCommand extends WorkerCommand
    {
        public function SetDatPreviewCommand(data:ServerItemData)
        {
            super(data);
        }
    }
}
