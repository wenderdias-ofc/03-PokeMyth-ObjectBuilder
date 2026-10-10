package ob.components
{

/**
 * One visible row in the asset library tree.
 * Groups expand. Only DAT sections are selectable.
 */
public final class AssetLibraryRow
{
    public var key:String;
    public var label:String;
    public var tooltip:String;
    public var count:uint;
    public var depth:int;
    public var expandable:Boolean;
    public var expanded:Boolean;
    public var selectable:Boolean;
    /** Sidebar root that is only a group. Click selects its first DAT section. */
    public var familyRoot:Boolean;
    public var group:Boolean;
    public var ancestor:Boolean;
    public var iconName:String;

    public function AssetLibraryRow()
    {
    }
}
}
