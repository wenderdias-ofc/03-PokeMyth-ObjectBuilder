/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.items.ServerItemData;

    /** Delivers ServerItemData for a server slot (including placeholder CID slots). */
    public class SetServerItemDataCommand extends WorkerCommand
    {
        public function SetServerItemDataCommand(data:ServerItemData)
        {
            super(data);
        }
    }
}
