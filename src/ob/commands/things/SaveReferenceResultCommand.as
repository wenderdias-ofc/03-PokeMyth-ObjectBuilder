package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class SaveReferenceResultCommand extends WorkerCommand
    {
        public function SaveReferenceResultCommand(ok:Boolean, message:String)
        {
            super(ok, message);
        }
    }
}
