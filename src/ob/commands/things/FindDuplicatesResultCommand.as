package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class FindDuplicatesResultCommand extends WorkerCommand
    {
        public function FindDuplicatesResultCommand(result:Object)
        {
            super(result);
        }
    }
}
