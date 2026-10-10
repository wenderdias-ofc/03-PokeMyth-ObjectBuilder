package ob.ui
{
    import flash.events.TimerEvent;
    import flash.utils.Timer;
    import flash.utils.getTimer;

    import mx.states.Transition;

    import spark.effects.CompositeEffect;
    import spark.effects.Effect;
    import spark.skins.SparkSkin;

    import nail.logging.Log;

    /**
     * Short eased motion. A thrown animation turns the feature off
     * and logs one warning. Dock slides stay off until the first layout
     * has been applied and while a DAT load is in progress.
     */
    public class Motion
    {
        public static const MOVE_MS:int = 160;
        public static const HOVER_MS:int = 120;

        public static var enabled:Boolean = true;
        public static var dockReady:Boolean = false;
        public static var suspended:Boolean = false;

        private static var _failed:Boolean = false;
        private static var _skips:Object = {};

        public static function get hoverDuration():Number
        {
            return (enabled && !_failed) ? HOVER_MS : 0;
        }

        public static function get dockEnabled():Boolean
        {
            return enabled && dockReady && !suspended && !_failed;
        }

        public static function skip(reason:String):void
        {
            if (!reason || _skips[reason])
                return;
            _skips[reason] = true;
            Log.info("Dock animation skipped: " + reason);
        }

        public static function fail(error:Error):void
        {
            if (_failed)
                return;
            _failed = true;
            enabled = false;
            Log.warn("Dock animation skipped: " + (error ? error.message : "failed"));
        }

        /** Ease-out frame callback. onFrame receives 0..1. */
        public static function play(ms:int, onFrame:Function, onDone:Function = null):void
        {
            if (!enabled || _failed || ms < 1)
            {
                if (onFrame != null)
                    onFrame(1);
                if (onDone != null)
                    onDone();
                return;
            }
            var timer:Timer = new Timer(16);
            var start:int = getTimer();
            var tick:Function = function(event:TimerEvent):void
            {
                try
                {
                    var t:Number = (getTimer() - start) / ms;
                    if (t < 0)
                        t = 0;
                    if (t > 1)
                        t = 1;
                    var eased:Number = 1 - (1 - t) * (1 - t);
                    if (onFrame != null)
                        onFrame(eased);
                    if (t >= 1)
                    {
                        timer.removeEventListener(TimerEvent.TIMER, tick);
                        timer.stop();
                        if (onDone != null)
                            onDone();
                    }
                }
                catch (error:Error)
                {
                    timer.removeEventListener(TimerEvent.TIMER, tick);
                    timer.stop();
                    fail(error);
                    if (onDone != null)
                        onDone();
                }
            };
            timer.addEventListener(TimerEvent.TIMER, tick);
            timer.start();
        }

        public static function syncSkin(skin:SparkSkin):void
        {
            if (!skin || !skin.transitions)
                return;
            var ms:Number = hoverDuration;
            for (var i:int = 0; i < skin.transitions.length; i++)
            {
                var transition:Transition = skin.transitions[i] as Transition;
                if (!transition || !transition.effect)
                    continue;
                applyDuration(transition.effect as Effect, ms);
            }
        }

        private static function applyDuration(effect:Effect, ms:Number):void
        {
            if (!effect)
                return;
            if (effect.duration != ms)
                effect.duration = ms;
            var composite:CompositeEffect = effect as CompositeEffect;
            if (!composite || !composite.children)
                return;
            for (var i:int = 0; i < composite.children.length; i++)
                applyDuration(composite.children[i] as Effect, ms);
        }
    }
}
