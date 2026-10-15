/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.items.ServerItemData;
    import otlib.utils.ServerItemListItem;

    public class SetClientIdRangeResultCommand extends WorkerCommand
    {
        public function SetClientIdRangeResultCommand(accepted:Boolean,
                message:String,
                snapshots:Vector.<ServerItemData>,
                previews:Vector.<ServerItemListItem>)
        {
            super(accepted, message, snapshots, previews);
        }
    }
}
