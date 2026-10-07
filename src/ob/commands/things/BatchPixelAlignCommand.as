package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class BatchPixelAlignCommand extends WorkerCommand
    {
        public function BatchPixelAlignCommand(category:String, ids:Vector.<uint>,
                mode:uint, wholeCategory:Boolean, focusId:uint)
        {
            super(category, ids, mode, wholeCategory, focusId);
        }
    }
}
