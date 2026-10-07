package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    import otlib.things.PixelAlignReport;

    public class BatchPixelAlignResultCommand extends WorkerCommand
    {
        public function BatchPixelAlignResultCommand(report:PixelAlignReport)
        {
            super(report);
        }
    }
}
