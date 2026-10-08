package ob.theme
{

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
        mouseEnabled = false;
        mouseChildren = false;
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
    }
}
}
