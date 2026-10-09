package ob.skins
{

import flash.display.Graphics;

import mx.skins.ProgrammaticSkin;

import ob.theme.Theme;

/**
 * Flat title strip for mx.controls.Alert. Replaces the Halo TitleBackground gradient.
 */
public class ObAlertTitleBackgroundSkin extends ProgrammaticSkin
{
    public function ObAlertTitleBackgroundSkin()
    {
        super();
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        var g:Graphics = graphics;
        g.clear();
        if (unscaledWidth <= 0 || unscaledHeight <= 0)
            return;
        g.beginFill(Theme.PANEL_HEADER);
        g.drawRect(0, 0, unscaledWidth, unscaledHeight);
        g.endFill();
        g.beginFill(Theme.BORDER);
        g.drawRect(0, Math.max(0, unscaledHeight - 1), unscaledWidth, 1);
        g.endFill();
    }
}
}
