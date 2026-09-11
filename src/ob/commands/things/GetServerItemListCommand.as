/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class GetServerItemListCommand extends WorkerCommand
    {
        /**
         * @param targetServerId SID to page around (or 0)
         * @param filterText optional filter on SID / CID / name
         */
        public function GetServerItemListCommand(targetServerId:uint, filterText:String = null, filterCategory:String = null)
        {
            super(targetServerId, filterText, filterCategory);
        }
    }
}
