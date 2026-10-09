package ob.skins
{

import flash.display.Graphics;

import mx.controls.Alert;
import mx.controls.Button;
import mx.skins.ProgrammaticSkin;

import ob.theme.Theme;

/**
 * Dark button chrome for mx Alert. The Alert's default button (Enter) uses the gold fill.
 */
public class ObAlertButtonSkin extends ProgrammaticSkin
{
    public function ObAlertButtonSkin()
    {
        super();
    }

    override protected function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
    {
        var down:Boolean = name == "downSkin" || name == "selectedDownSkin";
        var over:Boolean = name == "overSkin" || name == "selectedOverSkin";
        var disabled:Boolean = name != null && name.indexOf("disabled") != -1;
        var button:Button = parent as Button;
        var primary:Boolean = button && button.owner is Alert && isDefaultButton(button, Alert(button.owner));

        var fill:uint = Theme.FIELD;
        var border:uint = Theme.BORDER;
        var labelColor:uint = Theme.TEXT_PRIMARY;
        if (primary)
        {
            fill = down ? Theme.ACCENT_PRESSED : (over ? Theme.ACCENT_HOVER : Theme.ACCENT);
            border = fill;
            labelColor = Theme.ACCENT_TEXT;
        }
        else if (down)
        {
            fill = Theme.PRESSED;
        }
        else if (over)
        {
            fill = Theme.HOVER;
        }

        var g:Graphics = graphics;
        g.clear();
        if (unscaledWidth <= 0 || unscaledHeight <= 0)
            return;
        g.lineStyle(1, border, disabled ? 0.6 : 1, true);
        g.beginFill(fill, disabled ? 0.6 : 1);
        g.drawRoundRect(0, 0, unscaledWidth, unscaledHeight, Theme.RADIUS_CHIP * 2, Theme.RADIUS_CHIP * 2);
        g.endFill();

        if (button && uint(button.getStyle("color")) != labelColor)
            button.setStyle("color", labelColor);
    }

    /**
     * Same choice AlertForm makes: the flag when that button exists, otherwise the first button.
     */
    private function isDefaultButton(button:Button, alert:Alert):Boolean
    {
        if (alert.defaultButton)
            return alert.defaultButton == button;

        var flags:uint = alert.buttonFlags;
        var flag:uint = alert.defaultButtonFlag;
        if ((flags & flag) == 0)
        {
            if ((flags & Alert.OK) != 0)
                flag = Alert.OK;
            else if ((flags & Alert.YES) != 0)
                flag = Alert.YES;
            else if ((flags & Alert.NO) != 0)
                flag = Alert.NO;
            else
                flag = Alert.CANCEL;
        }

        if (flag == Alert.OK)
            return button.name == "OK";
        if (flag == Alert.YES)
            return button.name == "YES";
        if (flag == Alert.NO)
            return button.name == "NO";
        return button.name == "CANCEL";
    }
}
}
