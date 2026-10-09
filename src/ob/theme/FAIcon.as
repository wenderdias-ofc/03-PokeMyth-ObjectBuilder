package ob.theme
{

import flash.events.Event;

import spark.components.Label;

/**
 * Single Font Awesome glyph. Does not replace PNG icons; later parts use this component.
 * Defaults live on the instance so CSS does not need a type selector before this class is used.
 */
public class FAIcon extends Label
{
    private var _icon:String = "";
    private var _accent:Boolean = false;
    private var _colorSet:Boolean = false;

    public function FAIcon()
    {
        super();
        setStyle("fontFamily", Theme.FONT_AWESOME);
        setStyle("fontLookup", "embeddedCFF");
        setStyle("color", Theme.TEXT_SECONDARY);
        setStyle("fontSize", Theme.FONT_SIZE);
        setStyle("textAlign", "center");
        setStyle("verticalAlign", "middle");
        setStyle("paddingLeft", 0);
        setStyle("paddingRight", 0);
        setStyle("paddingTop", 0);
        setStyle("paddingBottom", 0);
        mouseEnabled = false;
        mouseChildren = false;
        addEventListener(Event.ADDED_TO_STAGE, addedToStageHandler);
    }

    /**
     * Square measured box so constraints and rotation share a known center
     * on the first validation pass, before a later state change remeasures.
     */
    override protected function measure():void
    {
        super.measure();
        var box:Number = glyphBox();
        measuredWidth = box;
        measuredHeight = box;
        measuredMinWidth = box;
        measuredMinHeight = box;
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        super.updateDisplayList(unscaledWidth, unscaledHeight);
        transformX = unscaledWidth / 2;
        transformY = unscaledHeight / 2;
    }

    public function get icon():String
    {
        return _icon;
    }

    public function set icon(value:String):void
    {
        _icon = value ? value : "";
        text = FAIcons.glyph(_icon);
    }

    public function get size():Number
    {
        return Number(getStyle("fontSize"));
    }

    public function set size(value:Number):void
    {
        setStyle("fontSize", value);
        invalidateSize();
        invalidateDisplayList();
    }

    public function get accent():Boolean
    {
        return _accent;
    }

    public function set accent(value:Boolean):void
    {
        _accent = value;
        if (!_colorSet)
            setStyle("color", value ? Theme.ACCENT : Theme.TEXT_SECONDARY);
    }

    public function get color():uint
    {
        return uint(getStyle("color"));
    }

    public function set color(value:uint):void
    {
        _colorSet = true;
        setStyle("color", value);
    }

    override public function styleChanged(styleProp:String):void
    {
        super.styleChanged(styleProp);
        var all:Boolean = !styleProp || styleProp == "styleName";
        if ((all || styleProp == "fontFamily") && getStyle("fontFamily") != Theme.FONT_AWESOME)
            setStyle("fontFamily", Theme.FONT_AWESOME);
        if ((all || styleProp == "fontLookup") && getStyle("fontLookup") != "embeddedCFF")
            setStyle("fontLookup", "embeddedCFF");
        if ((all || styleProp == "color") && !_colorSet && !_accent && uint(getStyle("color")) != Theme.TEXT_SECONDARY)
            setStyle("color", Theme.TEXT_SECONDARY);
        if (all || styleProp == "fontSize")
            invalidateSize();
    }

    private function addedToStageHandler(event:Event):void
    {
        invalidateSize();
        invalidateDisplayList();
    }

    private function glyphBox():Number
    {
        var box:Number = Number(getStyle("fontSize"));
        if (isNaN(box) || box <= 0)
            box = Theme.FONT_SIZE;
        return box;
    }
}
}
