package ob.dock
{
    import flash.utils.Dictionary;

    import nail.logging.Log;

    /** One warn per dock fault site so a layout exception cannot spam the log. */
    public class DockFaults
    {
        private static var _seen:Dictionary = new Dictionary();

        public static function once(where:String, error:Error):void
        {
            if (!error)
                return;
            var key:String = where + "|" + error.errorID + "|" + error.message;
            if (_seen[key])
                return;
            _seen[key] = true;
            Log.warn("Dock fault " + where + ": " + error.message);
        }
    }
}
