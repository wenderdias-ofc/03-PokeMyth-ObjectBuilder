package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class FindDuplicatesCommand extends WorkerCommand
    {
        public function FindDuplicatesCommand(target:String, category:String, spritesOnly:Boolean)
        {
            super(target, category, spritesOnly);
        }
    }
}
