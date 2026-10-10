package ob.skins
{

import flash.events.MouseEvent;

import spark.skins.spark.DefaultItemRenderer;

import ob.theme.Theme;
import ob.ui.Motion;

/**
 * Default list row with a gold border when selected.
 * Hover fill fades; the row itself is not resized.
 */
public class ObListItemRenderer extends DefaultItemRenderer
{
    private var _hover:Number = 0;

    public function ObListItemRenderer()
    {
        super();
        addEventListener(MouseEvent.ROLL_OVER, hoverOn);
        addEventListener(MouseEvent.ROLL_OUT, hoverOff);
    }

    private function hoverOn(event:MouseEvent):void
    {
        fade(1);
    }

    private function hoverOff(event:MouseEvent):void
    {
        fade(0);
    }

    private function fade(to:Number):void
    {
        var from:Number = _hover;
        Motion.play(Motion.HOVER_MS, function(t:Number):void
        {
            _hover = from + (to - from) * t;
            if (stage)
                invalidateDisplayList();
        });
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        super.updateDisplayList(unscaledWidth, unscaledHeight);
        if (_hover > 0 && !selected && unscaledWidth > 1 && unscaledHeight > 1)
        {
            graphics.beginFill(Theme.HOVER, 0.45 * _hover);
            graphics.drawRect(0, 0, unscaledWidth, unscaledHeight);
            graphics.endFill();
        }
        if (selected)
        {
            graphics.lineStyle(1, Theme.ACCENT, 1, true);
            graphics.drawRect(0.5, 0.5, Math.max(0, unscaledWidth - 1), Math.max(0, unscaledHeight - 1));
        }
    }
}
}
