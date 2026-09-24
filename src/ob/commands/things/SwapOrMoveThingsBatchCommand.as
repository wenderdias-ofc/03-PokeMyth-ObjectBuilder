package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class SwapOrMoveThingsBatchCommand extends WorkerCommand
    {
        public function SwapOrMoveThingsBatchCommand(sourceCategories:Array,
                sourceIds:Vector.<uint>,
                targetCategories:Array,
                targetIds:Vector.<uint>)
        {
            super(sourceCategories, sourceIds, targetCategories, targetIds);
        }
    }
}
