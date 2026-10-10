package ob.theme
{
    import mx.controls.Button;
    import mx.controls.CheckBox;
    import mx.controls.ComboBox;
    import mx.controls.DataGrid;
    import mx.controls.Label;
    import mx.controls.List;
    import mx.controls.Menu;
    import mx.controls.MenuBar;
    import mx.controls.NumericStepper;
    import mx.controls.RadioButton;
    import mx.controls.Text;
    import mx.controls.TextArea;
    import mx.controls.TextInput;
    import mx.core.UITextField;

    /**
     * Keeps MX text controls in the link so ObjectBuilder.css can set InterMx
     * (embedAsCFF false) without an unused-type-selector warning.
     */
    public class MxTextFontLink
    {
        public static const CLASSES:Array = [
            Button, TextInput, TextArea, ComboBox, List, DataGrid,
            Label, Text, CheckBox, RadioButton, NumericStepper,
            Menu, MenuBar, UITextField
        ];
    }
}
