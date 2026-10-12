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
        _map["file"] = 0xF15B;
        _map["folder"] = 0xF07B;
        _map["folder-open"] = 0xF07C;
        _map["chevron-left"] = 0xF053;
        _map["chevron-right"] = 0xF054;
        _map["chevron-up"] = 0xF077;
        _map["chevron-down"] = 0xF078;
        _map["magnifying-glass"] = 0xF002;
        _map["magnifying-glass-plus"] = 0xF00E;
        _map["magnifying-glass-minus"] = 0xF010;
        _map["filter"] = 0xF0B0;
        _map["gear"] = 0xF013;
        _map["xmark"] = 0xF00D;
        _map["minus"] = 0xF068;
        _map["window-minimize"] = 0xF2D1;
        _map["window-maximize"] = 0xF2D0;
        _map["window-restore"] = 0xF2D2;
        _map["list"] = 0xF03A;
        _map["rectangle-list"] = 0xF022;
        _map["grid-2"] = 0xE196;
        _map["table-cells"] = 0xF00A;
        _map["image"] = 0xF03E;
        _map["cube"] = 0xF1B2;
        _map["cubes"] = 0xF1B3;
        _map["sliders"] = 0xF1DE;
        _map["floppy-disk"] = 0xF0C7;
        _map["file-export"] = 0xF56E;
        _map["file-import"] = 0xF56F;
        _map["rotate-left"] = 0xF2EA;
        _map["trash"] = 0xF1F8;
        _map["plus"] = 0xF067;
        _map["circle-check"] = 0xF058;
        _map["circle-info"] = 0xF05A;
        _map["eye"] = 0xF06E;
        _map["play"] = 0xF04B;
        _map["pause"] = 0xF04C;
        _map["backward"] = 0xF04A;
        _map["forward"] = 0xF04E;
        _map["backward-fast"] = 0xF049;
        _map["forward-fast"] = 0xF050;
        _map["copy"] = 0xF0C5;
        _map["paste"] = 0xF0EA;
        _map["pen-to-square"] = 0xF044;
        _map["clone"] = 0xF24D;
        _map["right-left"] = 0xF362;
        _map["shuffle"] = 0xF074;
        _map["download"] = 0xF019;
        _map["upload"] = 0xF093;
        _map["box-open"] = 0xF49E;
        _map["shirt"] = 0xF553;
        _map["user"] = 0xF007;
        _map["person-chalkboard"] = 0xE53D;
        _map["paw"] = 0xF1B0;
        _map["puzzle-piece"] = 0xF12E;
        _map["bolt"] = 0xF0E7;
        _map["person-running"] = 0xF70C;
        _map["feather"] = 0xF52D;
        _map["water"] = 0xF773;
        _map["horse"] = 0xF6F0;
        _map["swords"] = 0xF71D;
        _map["sparkles"] = 0xF890;
        _map["bullseye-arrow"] = 0xF648;
        _map["circle"] = 0xF111;
    }
}
}
