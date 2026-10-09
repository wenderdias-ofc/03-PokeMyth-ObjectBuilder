package ob.skins
{

import flash.display.Graphics;

import mx.core.EdgeMetrics;
import mx.skins.Border;

import ob.theme.Theme;

/**
 * Dark chrome for mx.controls.Alert. Title text and buttons stay on the Alert itself.
 * Extends Border so borderMetrics is a real override (ProgrammaticSkin does not declare it).
 */
public class ObAlertSkin extends Border
{
    private static const HEADER:Number = 32;
    private static var _metrics:EdgeMetrics = new EdgeMetrics(8, HEADER, 8, 10);

    public function ObAlertSkin()
    {
        super();
    }

    override public function get borderMetrics():EdgeMetrics
    {
        return _metrics;
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        var g:Graphics = graphics;
        g.clear();
        if (unscaledWidth <= 0 || unscaledHeight <= 0)
            return;

        var radius:Number = Theme.RADIUS_PANEL * 2;
        g.lineStyle(1, Theme.BORDER, 1, true);
        g.beginFill(Theme.PANEL);
        g.drawRoundRect(0, 0, unscaledWidth, unscaledHeight, radius, radius);
        g.endFill();

        g.lineStyle(0, 0, 0);
        g.beginFill(Theme.PANEL_HEADER);
        g.drawRoundRect(1, 1, unscaledWidth - 2, HEADER - 1, radius, radius);
        g.endFill();
        g.beginFill(Theme.PANEL_HEADER);
        g.drawRect(1, HEADER * 0.5, unscaledWidth - 2, HEADER * 0.5);
        g.endFill();

        g.beginFill(Theme.BORDER);
        g.drawRect(1, HEADER - 1, unscaledWidth - 2, 1);
        g.endFill();
    }
}
}
