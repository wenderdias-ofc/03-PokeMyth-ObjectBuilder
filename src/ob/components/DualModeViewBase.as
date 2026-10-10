/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Permission is hereby granted, free of charge, to any person obtaining a copy
*  of this software and associated documentation files (the "Software"), to deal
*  in the Software without restriction, including without limitation the rights
*  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
*  copies of the Software, and to permit persons to whom the Software is
*  furnished to do so, subject to the following conditions:
*
*  The above copyright notice and this permission notice shall be included in
*  all copies or substantial portions of the Software.
*
*  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
*  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
*  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
*  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
*  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
*  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
*  THE SOFTWARE.
*/

package ob.components
{
    import spark.components.Group;

    [Event(name="refCategoryChanged", type="flash.events.Event")]
    [Event(name="destCategoryChanged", type="flash.events.Event")]
    [Event(name="refSelectionChanged", type="flash.events.Event")]
    [Event(name="destSelectionChanged", type="flash.events.Event")]
    [Event(name="refPageRequested", type="flash.events.Event")]
    [Event(name="destPageRequested", type="flash.events.Event")]
    [Event(name="migrateReplace", type="flash.events.Event")]
    [Event(name="migrateNew", type="flash.events.Event")]
    [Event(name="detectMigrated", type="flash.events.Event")]
    [Event(name="unmarkMigrated", type="flash.events.Event")]
    [Event(name="clearMigrated", type="flash.events.Event")]
    [Event(name="showMigratedChanged", type="flash.events.Event")]
    [Event(name="hideEmptyChanged", type="flash.events.Event")]
    [Event(name="refSubCategoryChanged", type="flash.events.Event")]
    [Event(name="destSubCategoryChanged", type="flash.events.Event")]
    [Event(name="newObject", type="flash.events.Event")]
    [Event(name="replace", type="otlib.events.ThingListEvent")]
    [Event(name="export", type="otlib.events.ThingListEvent")]
    [Event(name="duplicate", type="otlib.events.ThingListEvent")]
    [Event(name="edit", type="otlib.events.ThingListEvent")]
    [Event(name="bulkEdit", type="otlib.events.ThingListEvent")]
    [Event(name="pixelAlignCenter", type="otlib.events.ThingListEvent")]
    [Event(name="pixelAlignFloor", type="otlib.events.ThingListEvent")]
    [Event(name="pixelAlignBoth", type="otlib.events.ThingListEvent")]
    [Event(name="changeCategory", type="otlib.events.ThingListEvent")]
    [Event(name="remove", type="otlib.events.ThingListEvent")]
    [Event(name="copyObject", type="otlib.events.ThingListEvent")]
    [Event(name="pasteObject", type="otlib.events.ThingListEvent")]
    [Event(name="copyPatterns", type="otlib.events.ThingListEvent")]
    [Event(name="pastePatterns", type="otlib.events.ThingListEvent")]
    [Event(name="copyProperties", type="otlib.events.ThingListEvent")]
    [Event(name="pasteProperties", type="otlib.events.ThingListEvent")]
    [Event(name="copyAttributes", type="otlib.events.ThingListEvent")]
    [Event(name="pasteAttributes", type="otlib.events.ThingListEvent")]
    [Event(name="moveToSubcategory", type="otlib.events.ThingListEvent")]
    [Event(name="swapWithId", type="otlib.events.ThingListEvent")]
    [Event(name="undoSwapWithId", type="otlib.events.ThingListEvent")]
    [Event(name="dockChanged", type="flash.events.Event")]
    [Event(name="metricsHold", type="flash.events.Event")]
    [Event(name="metricsRelease", type="flash.events.Event")]
    [Event(name="panelMoved", type="ob.dock.DockMoveEvent")]
    [Event(name="panelDragCancelled", type="flash.events.Event")]
    [Event(name="paneLayoutChanged", type="flash.events.Event")]

    public class DualModeViewBase extends Group
    {
        public function DualModeViewBase()
        {
            super();
        }
    }
}
