package ob.components
{

import flash.events.Event;
import flash.events.MouseEvent;

import mx.events.FlexEvent;

import spark.components.Button;
import spark.components.HGroup;

import ob.theme.FAIcons;
import ob.theme.Theme;

import otlib.components.AmountNumericStepper;

/**
 * First, previous, next, and last page. Dims at the ends without disabling,
 * so the tooltip still shows.
 */
public class ObjectPageBar extends HGroup
{
    private var _stepper:AmountNumericStepper;
    private var _first:Button;
    private var _prev:Button;
    private var _next:Button;
    private var _last:Button;

    public function ObjectPageBar()
    {
        super();
        gap = 2;
        verticalAlign = "middle";
        _first = iconButton("backward-fast", "First page", goFirst);
        _prev = iconButton("backward", "Previous page", goPrev);
        _next = iconButton("forward", "Next page", goNext);
        _last = iconButton("forward-fast", "Last page", goLast);
    }

    public function get stepper():AmountNumericStepper
    {
        return _stepper;
    }

    public function set stepper(value:AmountNumericStepper):void
    {
        if (_stepper)
        {
            _stepper.removeEventListener(Event.CHANGE, refresh);
            _stepper.removeEventListener(FlexEvent.VALUE_COMMIT, refresh);
        }
        _stepper = value;
        if (_stepper)
        {
            _stepper.addEventListener(Event.CHANGE, refresh);
            _stepper.addEventListener(FlexEvent.VALUE_COMMIT, refresh);
        }
        refresh(null);
    }

    public function refresh(event:Event = null):void
    {
        var first:Boolean = !_stepper || _stepper.atFirstPage;
        var last:Boolean = !_stepper || _stepper.atLastPage;
        paint(_first, first);
        paint(_prev, first);
        paint(_next, last);
        paint(_last, last);
    }

    private function paint(button:Button, dim:Boolean):void
    {
        if (!button)
            return;
        button.alpha = dim ? 0.35 : 1;
        button.buttonMode = !dim;
    }

    private function iconButton(iconName:String, tip:String, handler:Function):Button
    {
        var button:Button = new Button();
        button.width = 22;
        button.height = 22;
        button.styleName = "faIcon";
        button.label = FAIcons.glyph(iconName);
        button.toolTip = tip;
        button.setStyle("fontFamily", Theme.FONT_AWESOME);
        button.setStyle("fontSize", 12);
        button.addEventListener(MouseEvent.CLICK, handler);
        addElement(button);
        return button;
    }

    private function goFirst(event:MouseEvent):void
    {
        if (_stepper && !_stepper.atFirstPage)
            _stepper.goFirst();
    }

    private function goPrev(event:MouseEvent):void
    {
        if (_stepper && !_stepper.atFirstPage)
            _stepper.goPreviousPage();
    }

    private function goNext(event:MouseEvent):void
    {
        if (_stepper && !_stepper.atLastPage)
            _stepper.goNextPage();
    }

    private function goLast(event:MouseEvent):void
    {
        if (_stepper && !_stepper.atLastPage)
            _stepper.goLast();
    }
}
}
