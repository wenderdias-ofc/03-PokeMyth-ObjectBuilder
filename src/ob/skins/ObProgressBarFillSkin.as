package ob.skins
{

import flash.display.Graphics;

import mx.skins.ProgrammaticSkin;

import ob.theme.Theme;

/**
 * Gold fill for mx.controls.ProgressBar. The control sizes this skin to the loaded fraction.
 */
public class ObProgressBarFillSkin extends ProgrammaticSkin
{
    public function ObProgressBarFillSkin()
    {
        super();
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        var g:Graphics = graphics;
        g.clear();
        if (unscaledWidth <= 0 || unscaledHeight <= 0)
            return;
        var radius:Number = Math.min(Theme.RADIUS_CHIP, unscaledHeight);
        g.beginFill(Theme.ACCENT);
        g.drawRoundRect(0, 0, unscaledWidth, unscaledHeight, radius, radius);
        g.endFill();
    }
}
}
