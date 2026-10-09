package ob.skins
{

import flash.display.Graphics;

import mx.skins.ProgrammaticSkin;

import ob.theme.Theme;

/**
 * Gold focus ring for mx Alert buttons.
 */
public class ObAlertFocusSkin extends ProgrammaticSkin
{
    public function ObAlertFocusSkin()
    {
        super();
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        var g:Graphics = graphics;
        g.clear();
        if (unscaledWidth <= 0 || unscaledHeight <= 0)
            return;
        g.lineStyle(1, Theme.ACCENT, 1, true);
        g.drawRoundRect(0.5, 0.5, Math.max(0, unscaledWidth - 1), Math.max(0, unscaledHeight - 1),
                Theme.RADIUS_CHIP * 2, Theme.RADIUS_CHIP * 2);
    }
}
}
