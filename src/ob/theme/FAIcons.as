package ob.theme
{

import flash.utils.Dictionary;

/**
 * Font Awesome 7 Pro Regular codepoints used by the theme.
 * Names match the glyph names in FontAwesomePro-Regular-400.ttf.
 */
public final class FAIcons
{
    private static var _map:Dictionary;

    public static function glyph(name:String):String
    {
        if (!name)
            return "";
        var cp:int = codepoint(name);
        if (cp == 0)
            return "";
        return String.fromCharCode(cp);
    }

    public static function codepoint(name:String):int
    {
        ensure();
        if (_map[name] === undefined)
            return 0;
        return int(_map[name]);
    }

    private static function ensure():void
    {
        if (_map)
            return;
        _map = new Dictionary();
        _map["folder"] = 0xF07B;
        _map["folder-open"] = 0xF07C;
        _map["chevron-right"] = 0xF054;
        _map["chevron-up"] = 0xF077;
        _map["chevron-down"] = 0xF078;
        _map["magnifying-glass"] = 0xF002;
        _map["filter"] = 0xF0B0;
        _map["gear"] = 0xF013;
        _map["xmark"] = 0xF00D;
        _map["minus"] = 0xF068;
        _map["window-maximize"] = 0xF2D0;
        _map["window-restore"] = 0xF2D2;
        _map["list"] = 0xF03A;
        _map["grid-2"] = 0xE196;
        _map["table-cells"] = 0xF00A;
        _map["image"] = 0xF03E;
        _map["cube"] = 0xF1B2;
        _map["sliders"] = 0xF1DE;
        _map["floppy-disk"] = 0xF0C7;
        _map["rotate-left"] = 0xF2EA;
        _map["trash"] = 0xF1F8;
        _map["plus"] = 0xF067;
        _map["circle-check"] = 0xF058;
    }
}
}
