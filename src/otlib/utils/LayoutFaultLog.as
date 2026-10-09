package otlib.utils
{
    import nail.logging.Log;

    /** One objectbuilder.log line per distinct layout fault, so a bad cell cannot spam. */
    public class LayoutFaultLog
    {
        private static var _seen:Object = {};

        public static function once(where:String, error:Error):void
        {
            if (!error)
                return;
            var key:String = where + "|" + error.errorID + "|" + error.message;
            if (_seen[key])
                return;
            _seen[key] = true;
            Log.warn(where + ": " + error.errorID + " " + error.message + (error.getStackTrace() ? " | " + error.getStackTrace() : ""));
        }
    }
}
