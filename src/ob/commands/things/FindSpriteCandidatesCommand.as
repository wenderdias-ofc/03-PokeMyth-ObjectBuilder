/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*/

package ob.commands.things
{
    import com.mignari.workers.WorkerCommand;

    public class FindSpriteCandidatesCommand extends WorkerCommand
    {
        public function FindSpriteCandidatesCommand(clientId:uint, maxResults:uint = 20)
        {
            super(clientId, maxResults);
        }
    }
}
