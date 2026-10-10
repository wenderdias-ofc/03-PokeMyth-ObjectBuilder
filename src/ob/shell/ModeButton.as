package ob.shell
{
    import spark.components.Button;

    /**
     * Title-bar mode button. The gold state is set by the page that is
     * actually showing, not by the click itself.
     */
    public class ModeButton extends Button
    {
        private var _active:Boolean;

        public function ModeButton()
        {
            super();
        }

        [Bindable]
        public function get active():Boolean
        {
            return _active;
        }

        public function set active(value:Boolean):void
        {
            if (_active == value)
                return;
            _active = value;
            invalidateSkinState();
        }

        override protected function getCurrentSkinState():String
        {
            var base:String = super.getCurrentSkinState();
            return _active ? base + "AndSelected" : base;
        }
    }
}
