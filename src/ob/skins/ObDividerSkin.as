package ob.skins
{

import flash.display.Graphics;

import mx.skins.ProgrammaticSkin;

import ob.theme.Theme;

/**
 * 1px divider drawn inside the existing DividedBox hit area so pane layout stays put.
 */
public class ObDividerSkin extends ProgrammaticSkin
{
    public function ObDividerSkin()
    {
        super();
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        var g:Graphics = graphics;
        g.clear();
        g.beginFill(Theme.BORDER);
        if (unscaledWidth <= unscaledHeight)
        {
            var x:Number = Math.round((unscaledWidth - 1) / 2);
            g.drawRect(x, 0, 1, unscaledHeight);
        }
        else
        {
            var y:Number = Math.round((unscaledHeight - 1) / 2);
            g.drawRect(0, y, unscaledWidth, 1);
        }
        g.endFill();
    }
}
}
