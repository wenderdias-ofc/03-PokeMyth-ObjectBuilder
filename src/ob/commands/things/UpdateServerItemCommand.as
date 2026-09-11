/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.items.ServerItemData;

    public class UpdateServerItemCommand extends WorkerCommand
    {
        /**
         * @param data Server item fields to apply
         * @param refreshClientId Client ID whose editor view should refresh (defaults to data.clientId)
         */
        public function UpdateServerItemCommand(data:ServerItemData, refreshClientId:uint = 0)
        {
            super(data, refreshClientId);
        }
    }
}
