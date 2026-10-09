package ob.skins
{

import flash.display.Graphics;

import mx.skins.ProgrammaticSkin;

import ob.theme.Theme;

/**
 * Rounded track for mx.controls.ProgressBar.
 */
public class ObProgressTrackSkin extends ProgrammaticSkin
{
    public function ObProgressTrackSkin()
    {
        super();
    }

    override protected function measure():void
    {
        measuredWidth = 100;
        measuredHeight = 10;
        measuredMinWidth = 10;
        measuredMinHeight = 10;
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        var g:Graphics = graphics;
        g.clear();
        if (unscaledWidth <= 0 || unscaledHeight <= 0)
            return;
        var radius:Number = Math.min(Theme.RADIUS_CHIP, unscaledHeight);
        g.beginFill(Theme.FIELD);
        g.drawRoundRect(0, 0, unscaledWidth, unscaledHeight, radius, radius);
        g.endFill();
        g.lineStyle(1, Theme.BORDER, 1, true);
        g.drawRoundRect(0.5, 0.5, Math.max(0, unscaledWidth - 1), Math.max(0, unscaledHeight - 1), radius, radius);
    }
}
}
