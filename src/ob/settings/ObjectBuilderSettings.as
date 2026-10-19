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

package ob.settings
{
    import flash.filesystem.File;

    import mx.core.FlexGlobals;

    import nail.image.ImageFormat;
    import nail.utils.FileUtil;
    import nail.utils.isNullOrEmpty;

    import ob.core.IObjectBuilder;
    import ob.core.ClipboardAction;

    import otlib.core.IVersionStorage;
    import otlib.core.Version;
    import otlib.core.ClientFeatures;
    import otlib.core.PokeMythContract;
    import otlib.settings.Settings;
    import otlib.utils.OTFormat;
    import otlib.things.ThingCategory;

    public class ObjectBuilderSettings extends Settings
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        public var lastDirectory:String;
        public var lastIODirectory:String;
        public var lastServerItemsDirectory:String;
        public var exportThingFormat:String;
        public var exportSpriteFormat:String;
        public var datSignature:int;
        public var sprSignature:int;
        public var autosaveThingChanges:Boolean;
        public var maximized:Boolean = true;
        public var windowX:Number = NaN;
        public var windowY:Number = NaN;
        public var windowWidth:Number = NaN;
        public var windowHeight:Number = NaN;
        public var previewContainerWidth:Number = 0;
        public var thingListContainerWidth:Number = 0;
        public var spritesContainerWidth:Number = 0;
        public var showLibraryPanel:Boolean = true;
        public var showPreviewPanel:Boolean = true;
        public var showThingsPanel:Boolean = true;
        public var showSpritesPanel:Boolean = true;
        public var showInfoPanel:Boolean = true;
        public var showEditorPanel:Boolean = true;
        public var language:String = "en_US";
        public var extended:Boolean;
        public var transparency:Boolean;
        public var improvedAnimations:Boolean;
        public var frameGroups:Boolean;
        public var savingSpriteSheet:Number = 0;
        public var findWindowWidth:Number = 0;
        public var findWindowHeight:Number = 0;
        public var objectViewerWidth:Number = 0;
        public var objectViewerHeight:Number = 0;
        public var objectViewerMaximized:Boolean;
        public var objectsListAmount:Number = 100;
        public var spritesListAmount:Number = 100;
        public var exportWithTransparentBackground:Boolean = false;
        public var jpegQuality:Number = 100;
        public var hideEmptyObjects:Boolean = false;
        public var itemsDuration:Number = 500;
        public var outfitsDuration:Number = 300;
        public var npcsDuration:Number = 300;
        public var pokemonsDuration:Number = 300;
        public var effectsDuration:Number = 100;
        public var missilesDuration:Number = 75;
        public var thingListClipboardAction:uint = ClipboardAction.OBJECT;
        public var deleteAfterPaste:Boolean = false;
        public var lastAttributeServer:String = PokeMythContract.DEFAULT_ATTRIBUTE_SERVER;
        public var syncOtbOnAdd:Boolean = true;
        public var swapRecentIds:String = "";
        /** Newest first, comma-separated category keys. */
        public var moveRecentCategories:String = "";
        public var duplicateCopiesServerItem:Boolean = true;
        public var showLogPanel:Boolean = true;
        public var animationsEnabled:Boolean = true;
        /** Single-mode dock. Empty or corrupt falls back to the default layout. */
        public var dockLayoutJson:String = "";
        /** Dual-mode dock. Single dockLayoutJson is never written from Dual. */
        public var dualDockLayoutJson:String = "";
        public var dualReferenceView:uint = 0;
        public var dualDestinationView:uint = 0;
        public var dualReferenceTree:Number = 0.35;
        public var dualDestinationTree:Number = 0.35;
        public var largerWindowsFor4K:Boolean = false;
        public var previewZoom:Number = 1.0;
        // Ignored by Grid tabs (viewport fill). Kept for settings compatibility.
        public var objectsGridColumns:uint = 4;
        public var objectsGridIconSize:uint = 54;
        public var objectsActiveTab:uint = 0;
        public var spritesGridColumns:uint = 5;
        public var spritesGridIconSize:uint = 33;
        public var spritesActiveTab:uint = 0;
        public var exportBatchSize:uint = 50;

        // Get features as a single object for unified access
        public function get features():ClientFeatures
        {
            return new ClientFeatures(extended, transparency, improvedAnimations, frameGroups);
        }

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ObjectBuilderSettings()
        {
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        // --------------------------------------
        // Public
        // --------------------------------------

        public function migrateAttributeServer():Boolean
        {
            var normalized:String = PokeMythContract.normalizeAttributeServer(lastAttributeServer);
            if (normalized != lastAttributeServer)
            {
                lastAttributeServer = normalized;
                return true;
            }
            return false;
        }

        public function getLastDirectory():File
        {
            if (isNullOrEmpty(lastDirectory))
                return null;

            var directory:File;
            try
            {
                directory = new File(lastDirectory);
            }
            catch (error:Error)
            {
                return null;
            }
            return directory;
        }

        public function setLastDirectory(file:File):void
        {
            if (file)
            {
                this.lastDirectory = FileUtil.getDirectory(file).nativePath;
            }
        }

        public function getIODirectory():File
        {
            if (isNullOrEmpty(lastIODirectory))
                return null;

            var directory:File;
            try
            {
                directory = new File(lastIODirectory);
            }
            catch (error:Error)
            {
                return null;
            }
            return directory;
        }

        public function setIODirectory(file:File):void
        {
            if (file)
            {
                this.lastIODirectory = FileUtil.getDirectory(file).nativePath;
            }
        }

        public function getServerItemsDirectory():File
        {
            if (isNullOrEmpty(lastServerItemsDirectory))
                return null;

            var directory:File;
            try
            {
                directory = new File(lastServerItemsDirectory);
            }
            catch (error:Error)
            {
                return null;
            }
            return directory;
        }

        public function setServerItemsDirectory(file:File):void
        {
            if (file)
            {
                this.lastServerItemsDirectory = FileUtil.getDirectory(file).nativePath;
            }
        }

        public function getLastExportThingFormat():String
        {
            if (!isNullOrEmpty(exportThingFormat))
            {
                if (ImageFormat.hasImageFormat(exportThingFormat) || exportThingFormat == OTFormat.OBD)
                {
                    return exportThingFormat;
                }
            }
            return null;
        }

        public function setLastExportThingFormat(format:String):void
        {
            format = format ? format.toLowerCase() : "";
            this.exportThingFormat = format;
        }

        public function getLastExportThingVersion():Version
        {
            var versionStorage:IVersionStorage = IObjectBuilder(FlexGlobals.topLevelApplication).versionStorage;
            return versionStorage.getBySignatures(datSignature, sprSignature);
        }

        public function setLastExportThingVersion(version:Version):void
        {
            this.datSignature = !version ? 0 : version.datSignature;
            this.sprSignature = !version ? 0 : version.sprSignature;
        }

        public function getLastExportSpriteFormat():String
        {
            if (ImageFormat.hasImageFormat(exportSpriteFormat))
            {
                return exportSpriteFormat;
            }
            return null;
        }

        public function setLastExportSpriteFormat(format:String):void
        {
            format = !format ? "" : format.toLowerCase();
            this.exportSpriteFormat = format;
        }

        public function getLanguage():Array
        {
            return ["en_US"];
        }

        public function getDefaultDuration(category:String):uint
        {
            switch (category)
            {
                case ThingCategory.ITEM:
                    return itemsDuration;

                case ThingCategory.OUTFIT:
                    return outfitsDuration;

                case ThingCategory.NPC:
                    return npcsDuration;

                case ThingCategory.POKEMON:
                    return pokemonsDuration;

                case ThingCategory.POKEMON_ADDON:
                case ThingCategory.POKEMON_COMBAT:
                case ThingCategory.POKEMON_ABILITY:
                    return pokemonsDuration;

                case ThingCategory.EFFECT:
                case ThingCategory.VISUAL_EFFECT:
                    return effectsDuration;

                case ThingCategory.MISSILE:
                    return missilesDuration;
            }

            if (ThingCategory.isPokemonFamily(category))
                return pokemonsDuration;
            if (ThingCategory.isItemFamily(category))
                return itemsDuration;
            if (ThingCategory.isEffect(category))
                return effectsDuration;
            if (ThingCategory.isMissileFamily(category))
                return missilesDuration;

            return 0;
        }
    }
}
