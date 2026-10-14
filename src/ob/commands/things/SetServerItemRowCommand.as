/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.utils.ServerItemListItem;

    /** Updates one OTB list row already on the current page. */
    public class SetServerItemRowCommand extends WorkerCommand
    {
        public function SetServerItemRowCommand(item:ServerItemListItem)
        {
            super(item);
        }
    }
}
