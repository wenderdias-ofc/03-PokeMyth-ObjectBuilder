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
    import com.mignari.workers.IWorkerCommunicator;

    import flash.events.MouseEvent;

    import mx.core.FlexGlobals;
    import mx.events.FlexEvent;

    import spark.components.Button;
    import spark.components.SkinnableContainer;
    import spark.components.ToggleButton;

    import nail.logging.Log;

    import ob.commands.SetClientInfoCommand;
    import ob.core.IObjectBuilder;

    import otlib.utils.ClientInfo;

    public class Toolbar extends SkinnableContainer
    {
        [SkinPart(required="true", type="spark.components.Button")]
        public var newButton:Button;

        [SkinPart(required="true", type="spark.components.Button")]
        public var openButton:Button;

        [SkinPart(required="true", type="spark.components.Button")]
        public var compileButton:Button;

        [SkinPart(required="true", type="spark.components.Button")]
        public var compileAsButton:Button;

        [SkinPart(required="true", type="spark.components.Button")]
        public var openLogWindowButton:Button;

        [SkinPart(required="true", type="spark.components.ToggleButton")]
        public var objectBuilderPageButton:ToggleButton;

        [SkinPart(required="true", type="spark.components.ToggleButton")]
        public var itemEditorPageButton:ToggleButton;

        private var m_application:IObjectBuilder;
        private var m_communicator:IWorkerCommunicator;

        public function get communicator():IWorkerCommunicator
        {
            return m_communicator;
        }
        public function set communicator(value:IWorkerCommunicator):void
        {
            if (m_communicator)
            {
                m_communicator.unregisterCallback(SetClientInfoCommand, clientInfoCallback);
                m_communicator = null;
            }

            m_communicator = value;

            if (m_communicator)
                m_communicator.registerCallback(SetClientInfoCommand, clientInfoCallback);
        }

        public function Toolbar()
        {
            addEventListener(FlexEvent.CREATION_COMPLETE, creationCompleteHandler);
        }

        /** Syncs page tab selection with the main ViewStack index (0 = OB, 1 = Item Editor). */
        public function requestObjectBuilderPage():void
        {
            if (!m_application)
                m_application = IObjectBuilder(FlexGlobals.topLevelApplication);
            m_application.showObjectBuilderPage();
            setActivePage(0);
        }

        public function requestItemEditorPage():void
        {
            if (!m_application)
                m_application = IObjectBuilder(FlexGlobals.topLevelApplication);
            m_application.showItemEditorPage();
        }

        public function setActivePage(index:int):void
        {
            if (objectBuilderPageButton)
                objectBuilderPageButton.selected = (index == 0);
            if (itemEditorPageButton)
                itemEditorPageButton.selected = (index == 1);
        }

        override protected function partAdded(partName:String, instance:Object):void
        {
            super.partAdded(partName, instance);

            if (instance == newButton ||
                    instance == openButton ||
                    instance == compileButton ||
                    instance == compileAsButton ||
                    instance == openLogWindowButton)
            {
                // Use currentTarget in the handler — icon clicks set target to the BitmapImage child.
                Button(instance).addEventListener(MouseEvent.CLICK, buttonClickHandler);
            }
            else if (instance == objectBuilderPageButton || instance == itemEditorPageButton)
            {
                ToggleButton(instance).addEventListener(MouseEvent.CLICK, pageTabClickHandler);
            }
        }

        private function clientInfoCallback(info:ClientInfo):void
        {
            if (!m_application)
                m_application = IObjectBuilder(FlexGlobals.topLevelApplication);

            compileButton.enabled = (m_application.clientChanged && !m_application.clientIsTemporary);
            compileAsButton.enabled = m_application.clientLoaded;
            // Keep clickable whenever a client is loaded so the user always gets feedback
            // (showItemEditorPage shows an alert if OTB is missing).
            if (itemEditorPageButton)
                itemEditorPageButton.enabled = m_application.clientLoaded;
        }

        protected function creationCompleteHandler(event:FlexEvent):void
        {
            m_application = IObjectBuilder(FlexGlobals.topLevelApplication);
            setActivePage(0);
        }

        protected function buttonClickHandler(event:MouseEvent):void
        {
            if (!m_application)
                m_application = IObjectBuilder(FlexGlobals.topLevelApplication);

            // IconButtonSkin: click target is often the icon, not the Button.
            var button:Object = event.currentTarget;

            try
            {
                switch (button)
                {
                    case newButton:
                        m_application.createNewProject();
                        break;
                    case openButton:
                        m_application.openProject();
                        break;
                    case compileButton:
                        m_application.compileProject();
                        break;
                    case compileAsButton:
                        m_application.compileProjectAs();
                        break;
                    case openLogWindowButton:
                        m_application.openLogWindow();
                        break;
                }
            }
            catch (error:Error)
            {
                Log.error("Toolbar action failed: " + error.message, error.getStackTrace(), error.errorID);
            }
        }

        protected function pageTabClickHandler(event:MouseEvent):void
        {
            if (!m_application)
                m_application = IObjectBuilder(FlexGlobals.topLevelApplication);

            var button:Object = event.currentTarget;

            try
            {
                if (button == objectBuilderPageButton)
                {
                    m_application.showObjectBuilderPage();
                }
                else if (button == itemEditorPageButton)
                {
                    m_application.showItemEditorPage();
                }
            }
            catch (error:Error)
            {
                Log.error("Toolbar page switch failed: " + error.message, error.getStackTrace(), error.errorID);
                setActivePage(0);
            }
        }
    }
}
