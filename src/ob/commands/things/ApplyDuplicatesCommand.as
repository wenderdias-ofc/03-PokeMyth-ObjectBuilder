package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class ApplyDuplicatesCommand extends WorkerCommand
    {
        public function ApplyDuplicatesCommand(target:String, category:String, groups:Array)
        {
            super(target, category, groups);
        }
    }
}
