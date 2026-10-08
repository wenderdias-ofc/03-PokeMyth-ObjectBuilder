package ob.skins
{

import spark.skins.spark.DefaultItemRenderer;

import ob.theme.Theme;

/**
 * Default list row with a gold border when selected.
 * Fill still comes from selectionColor / rollOverColor.
 */
public class ObListItemRenderer extends DefaultItemRenderer
{
    public function ObListItemRenderer()
    {
        super();
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        super.updateDisplayList(unscaledWidth, unscaledHeight);
        if (selected)
        {
            graphics.lineStyle(1, Theme.ACCENT, 1, true);
            graphics.drawRect(0.5, 0.5, Math.max(0, unscaledWidth - 1), Math.max(0, unscaledHeight - 1));
        }
    }
}
}
