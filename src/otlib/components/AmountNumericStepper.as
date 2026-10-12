/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Permission is hereby granted, free of charge, to any person obtaining a copy
*  of this software and associated documentation files (the "Software"), to deal
*  in the Software without restriction, including without limitation the rights
*  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
*  copies of the Software, and to permit persons to whom the Software is
*  furnished to do so, subject to the following conditions:
*
*  The above copyright notice and this permission notice shall be included in
*  all copies or substantial portions of the Software.
*
*  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
*  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
*  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
*  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
*  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
*  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
*  THE SOFTWARE.
*/

package otlib.components
{
    import flash.events.Event;
    import flash.events.KeyboardEvent;
    import flash.ui.Keyboard;

    import mx.events.FlexEvent;

    import spark.components.Button;
    import spark.components.NumericStepper;
    import spark.formatters.NumberFormatter;

    public class AmountNumericStepper extends NumericStepper
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        [SkinPart(required="true", type="spark.components.Button")]
        public var firstButton:Button;

        [SkinPart(required="true", type="spark.components.Button")]
        public var previousAmountButton:Button;

        [SkinPart(required="true", type="spark.components.Button")]
        public var nextAmountButton:Button;

        [SkinPart(required="true", type="spark.components.Button")]
        public var lastButton:Button;

        private var _dataFormatter:NumberFormatter;
        private var _amount:uint;
        private var _lastDisplayedIdCallback:Function;
        private var _firstDisplayedIdCallback:Function;
        private var _prevDisplayedIdCallback:Function;
        private var _nextDisplayedIdCallback:Function;
        private var _prevItemIdCallback:Function;
        private var _nextItemIdCallback:Function;

        // --------------------------------------
        // Getters / Setters
        // --------------------------------------

        public function get amount():uint
        {
            return _amount;
        }
        public function set amount(value:uint):void
        {
            if (_amount != value)
            {
                _amount = value;
            }
        }

        public function get lastDisplayedIdCallback():Function
        {
            return _lastDisplayedIdCallback;
        }
        public function set lastDisplayedIdCallback(value:Function):void
        {
            _lastDisplayedIdCallback = value;
        }

        public function get firstDisplayedIdCallback():Function
        {
            return _firstDisplayedIdCallback;
        }
        public function set firstDisplayedIdCallback(value:Function):void
        {
            _firstDisplayedIdCallback = value;
        }

        public function get prevDisplayedIdCallback():Function
        {
            return _prevDisplayedIdCallback;
        }
        public function set prevDisplayedIdCallback(value:Function):void
        {
            _prevDisplayedIdCallback = value;
        }

        public function get nextDisplayedIdCallback():Function
        {
            return _nextDisplayedIdCallback;
        }
        public function set nextDisplayedIdCallback(value:Function):void
        {
            _nextDisplayedIdCallback = value;
        }

        public function get prevItemIdCallback():Function
        {
            return _prevItemIdCallback;
        }
        public function set prevItemIdCallback(value:Function):void
        {
            _prevItemIdCallback = value;
        }

        public function get nextItemIdCallback():Function
        {
            return _nextItemIdCallback;
        }
        public function set nextItemIdCallback(value:Function):void
        {
            _nextItemIdCallback = value;
        }

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function AmountNumericStepper()
        {
            _amount = 100;
            _dataFormatter = new NumberFormatter();
            this.valueParseFunction = this.parseFunction;
            this.focusEnabled = false;
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        // --------------------------------------
        // Override Protected
        // --------------------------------------

        /**
         *  @private
         */
        override protected function partAdded(partName:String, instance:Object):void
        {
            super.partAdded(partName, instance);

            if (instance == firstButton)
            {
                firstButton.focusEnabled = false;
                firstButton.addEventListener(FlexEvent.BUTTON_DOWN, fistButtonDownHandler);
                firstButton.autoRepeat = false;
            }
            else if (instance == previousAmountButton)
            {
                previousAmountButton.focusEnabled = false;
                previousAmountButton.addEventListener(FlexEvent.BUTTON_DOWN, previousAmountButtonDownHandler);
                previousAmountButton.autoRepeat = false;
            }
            else if (instance == nextAmountButton)
            {
                nextAmountButton.focusEnabled = false;
                nextAmountButton.addEventListener(FlexEvent.BUTTON_DOWN, nextAmountButtonButtonDownHandler);
                nextAmountButton.autoRepeat = false;
            }
            else if (instance == lastButton)
            {
                lastButton.focusEnabled = false;
                lastButton.addEventListener(FlexEvent.BUTTON_DOWN, lastButtonDownHandler);
                lastButton.autoRepeat = false;
            }
        }

        // --------------------------------------
        // Private
        // --------------------------------------

        private function parseFunction(text:String):Number
        {
            return _dataFormatter.parseNumber(text);
        }

        // --------------------------------------
        // Event Handlers
        // --------------------------------------

        override protected function incrementButton_buttonDownHandler(event:Event):void
        {
            var current:Number = this.value;
            if (applyItemCallback(_nextItemIdCallback))
            {
                if (current != this.value)
                    dispatchEvent(new Event(Event.CHANGE));
                return;
            }
            super.incrementButton_buttonDownHandler(event);
        }

        override protected function decrementButton_buttonDownHandler(event:Event):void
        {
            var current:Number = this.value;
            if (applyItemCallback(_prevItemIdCallback))
            {
                if (current != this.value)
                    dispatchEvent(new Event(Event.CHANGE));
                return;
            }
            super.decrementButton_buttonDownHandler(event);
        }

        private function applyItemCallback(callback:Function):Boolean
        {
            if (callback == null)
                return false;
            var nextId:int = int(callback());
            if (nextId >= 0)
                this.value = nextId;
            return true;
        }

        private function resolveFirstValue():Number
        {
            if (_firstDisplayedIdCallback != null)
            {
                var firstId:uint = uint(_firstDisplayedIdCallback());
                if (firstId != 0)
                    return firstId;
            }
            return minimum;
        }

        private function resolveLastValue():Number
        {
            if (_lastDisplayedIdCallback != null)
            {
                var lastId:uint = uint(_lastDisplayedIdCallback());
                if (lastId != 0)
                    return lastId;
            }
            return maximum;
        }

        public function goFirst():void
        {
            fistButtonDownHandler(null);
        }

        public function goPreviousPage():void
        {
            previousAmountButtonDownHandler(null);
        }

        public function goNextPage():void
        {
            nextAmountButtonButtonDownHandler(null);
        }

        public function goLast():void
        {
            lastButtonDownHandler(null);
        }

        public function get atFirstPage():Boolean
        {
            return value <= minimum;
        }

        public function get atLastPage():Boolean
        {
            return value >= maximum;
        }

        protected function fistButtonDownHandler(event:FlexEvent):void
        {
            var current:Number = this.value;
            this.value = resolveFirstValue();

            if (current != this.value)
                dispatchEvent(new Event(Event.CHANGE));
        }

        protected function previousAmountButtonDownHandler(event:FlexEvent):void
        {
            var current:Number = this.value;

            // Priority: Explicit Pagination -> Heuristic -> Page Math
            if (_prevDisplayedIdCallback != null)
            {
                var prevId:int = _prevDisplayedIdCallback();
                if (prevId >= 0 && prevId >= minimum)
                {
                    this.value = prevId;
                    if (current != this.value)
                        dispatchEvent(new Event(Event.CHANGE));
                    return;
                }
            }

            // Standard Page Math
            var pageNumber:int = Math.floor((value - minimum) / _amount);
            var prevPageStart:Number = minimum + Math.max(0, pageNumber - 1) * _amount;
            this.value = Math.max(minimum, prevPageStart);

            if (current != this.value)
                dispatchEvent(new Event(Event.CHANGE));
        }

        protected function nextAmountButtonButtonDownHandler(event:FlexEvent):void
        {
            var current:Number = this.value;

            // Priority: Explicit Pagination -> Heuristic -> Page Math
            if (_nextDisplayedIdCallback != null)
            {
                var nextId:int = _nextDisplayedIdCallback();
                if (nextId >= 0 && nextId <= maximum)
                {
                    this.value = nextId;
                    if (current != this.value)
                        dispatchEvent(new Event(Event.CHANGE));
                    return;
                }
            }

            // Fallback: page-based calculation
            var pageNum:int = Math.floor((value - minimum) / _amount);
            var nextStart:Number = minimum + (pageNum + 1) * _amount;
            this.value = Math.min(maximum, nextStart);

            if (current != this.value)
                dispatchEvent(new Event(Event.CHANGE));
        }

        protected function lastButtonDownHandler(event:FlexEvent):void
        {
            var current:Number = this.value;
            this.value = resolveLastValue();

            if (current != this.value)
                dispatchEvent(new Event(Event.CHANGE));
        }

        /**
         *  @private
         *  Handles keyboard input. Up arrow increments. Down arrow
         *  decrements. Home and End keys set the value to maximum
         *  and minimum respectively.
         */
        override protected function keyDownHandler(event:KeyboardEvent):void
        {
            if (event.isDefaultPrevented())
                return;

            var current:Number = this.value;

            switch (event.keyCode)
            {
                case Keyboard.DOWN:
                case Keyboard.LEFT:
                    if (!applyItemCallback(_prevItemIdCallback))
                        changeValueByStep(false);
                    event.preventDefault();
                    break;
                case Keyboard.UP:
                case Keyboard.RIGHT:
                    if (!applyItemCallback(_nextItemIdCallback))
                        changeValueByStep(true);
                    event.preventDefault();
                    break;
                case Keyboard.HOME:
                    this.value = resolveFirstValue();
                    event.preventDefault();
                    break;
                case Keyboard.END:
                    this.value = resolveLastValue();
                    event.preventDefault();
                    break;
            }

            if (this.value != current)
                dispatchEvent(new Event(Event.CHANGE));
        }
    }
}
