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

package otlib.utils
{
    import flash.events.ErrorEvent;
    import flash.events.Event;
    import flash.events.EventDispatcher;
    import flash.events.IOErrorEvent;
    import flash.events.ProgressEvent;
    import flash.filesystem.File;
    import flash.filesystem.FileMode;
    import flash.filesystem.FileStream;
    import flash.utils.Endian;

    import nail.errors.NullArgumentError;
    import nail.utils.FileUtil;

    import otlib.core.Version;
    import otlib.core.LegacyVersionMigration;
    import otlib.core.ClientVersion;
    import otlib.core.ClientFeatures;
    import otlib.resources.Resources;

    [Event(name="complete", type="flash.events.Event")]
    [Event(name="progress", type="flash.events.ProgressEvent")]
    [Event(name="error", type="flash.events.ErrorEvent")]

    [ResourceBundle("strings")]

    public class ClientInfoLoader extends EventDispatcher
    {
        // --------------------------------------------------------------------------
        // PROPERTIES
        // --------------------------------------------------------------------------

        private var m_otfi:File;
        private var m_dat:File;
        private var m_spr:File;
        private var m_clientInfo:ClientInfo;
        private var m_total:uint;
        private var m_loaded:uint;
        private var m_otfiLoaded:Boolean;

        // --------------------------------------
        // Getters / Setters
        // --------------------------------------

        public function get clientInfo():ClientInfo
        {
            return m_clientInfo;
        }

        // --------------------------------------------------------------------------
        // CONSTRUCTOR
        // --------------------------------------------------------------------------

        public function ClientInfoLoader()
        {
        }

        // --------------------------------------------------------------------------
        // METHODS
        // --------------------------------------------------------------------------

        // --------------------------------------
        // Public
        // --------------------------------------

        public function load(dat:File, spr:File, extended:Boolean):void
        {
            if (!dat)
                throw new NullArgumentError("dat");

            if (!spr)
                throw new NullArgumentError("spr");

            if (!dat.exists)
                dispatchEvent(createErrorEvent(Resources.getString("datFileNotFound")));

            if (!spr.exists)
                dispatchEvent(createErrorEvent(Resources.getString("sprFileNotFound")));

            // Seachs for otfi file
            var result:Vector.<File> = FileUtil.findExtension(dat, "otfi");
            if (result.length != 0)
                m_otfi = result[0];

            m_dat = dat;
            m_spr = spr;
            m_clientInfo = new ClientInfo();
            m_clientInfo.features = new ClientFeatures();
            m_clientInfo.features.extended = extended;
            m_otfiLoaded = false;
            m_total = 3;

            loadNext();
        }

        // --------------------------------------
        // Private
        // --------------------------------------

        private function loadNext():void
        {
            m_loaded++;

            dispatchEvent(new ProgressEvent(ProgressEvent.PROGRESS, false, false, m_loaded, m_total));

            if (m_loaded == 1)
                loadOTFI();
            else if (m_loaded == 2)
                loadDat();
            else if (m_loaded == 3)
                loadSpr();
            else
                dispatchEvent(new Event(Event.COMPLETE));
        }

        private function loadOTFI():void
        {
            if (m_otfi)
            {
                var otfi:OTFI = new OTFI();
                if (otfi.load(m_otfi))
                {
                    m_clientInfo.features.extended = otfi.extended;
                    m_clientInfo.features.transparency = otfi.transparency;
                    m_clientInfo.features.improvedAnimations = otfi.improvedAnimations;
                    m_clientInfo.features.frameGroups = otfi.frameGroups;
                    m_clientInfo.features.metadataController = otfi.metadataController;
                    m_clientInfo.features.attributeServer = otfi.attributeServer;
                    m_clientInfo.spriteSize = otfi.spriteSize;
                    m_clientInfo.spriteDataSize = otfi.spriteDataSize;
                    m_otfiLoaded = true;
                }
            }

            loadNext();
        }

        private function loadDat():void
        {
            var stream:FileStream = new FileStream();
            stream.endian = Endian.LITTLE_ENDIAN;
            stream.addEventListener(ProgressEvent.PROGRESS, metadataProgressHandler);
            stream.addEventListener(IOErrorEvent.IO_ERROR, ioErrorHandler);
            stream.openAsync(m_dat, FileMode.READ);
        }

        private function loadSpr():void
        {
            var stream:FileStream = new FileStream();
            stream.endian = Endian.LITTLE_ENDIAN;
            stream.addEventListener(ProgressEvent.PROGRESS, spritesProgressHandler);
            stream.addEventListener(IOErrorEvent.IO_ERROR, ioErrorHandler);
            stream.openAsync(m_spr, FileMode.READ);
        }

        // --------------------------------------
        // Event Handlers
        // --------------------------------------

        private function readMetadaInfo(stream:FileStream):void
        {
            m_clientInfo.datSignature = stream.readUnsignedInt();

            if (ClientVersion.isRejectedPokeMythDatSignature(m_clientInfo.datSignature))
            {
                m_clientInfo.maxItemId = 0;
                m_clientInfo.maxOutfitId = 0;
                m_clientInfo.maxNpcId = 0;
                m_clientInfo.maxPokemonId = 0;
                m_clientInfo.maxPokemonAddonId = 0;
                m_clientInfo.maxPokemonAbilityId = 0;
                m_clientInfo.maxEffectId = 0;
                m_clientInfo.maxMissileId = 0;
                dispatchEvent(createErrorEvent(Resources.getString(
                    "datSignatureRejected",
                    m_clientInfo.datSignature.toString(16).toUpperCase())));
                return;
            }

            m_clientInfo.maxItemId = stream.readUnsignedShort();
            var secondCount:uint = stream.readUnsignedShort();
            var thirdCount:uint = stream.readUnsignedShort();
            var fourthCount:uint = stream.readUnsignedShort();

            m_clientInfo.maxOutfitId = secondCount;
            m_clientInfo.maxPokemonAddonId = 0;
            m_clientInfo.maxPokemonAbilityId = 0;

            if (ClientVersion.isReadablePokeMythDatSignature(m_clientInfo.datSignature))
            {
                var total:uint = ClientVersion.isLegacy65DatSignature(m_clientInfo.datSignature)
                    ? ClientVersion.LEGACY65_DAT_SECTION_COUNT
                    : ClientVersion.DAT_SECTION_COUNT;
                var counts:Vector.<uint> = new Vector.<uint>();
                counts.push(m_clientInfo.maxItemId);
                counts.push(secondCount);
                counts.push(thirdCount);
                counts.push(fourthCount);
                while (counts.length < total)
                    counts.push(stream.readUnsignedShort());

                if (ClientVersion.isLegacy65DatSignature(m_clientInfo.datSignature))
                {
                    m_clientInfo.maxOutfitId = counts[1];
                    m_clientInfo.maxNpcId = counts[2];
                    m_clientInfo.maxPokemonId = counts[3];
                    m_clientInfo.maxPokemonAddonId = counts[4];
                    m_clientInfo.maxPokemonAbilityId = counts[5];
                    m_clientInfo.maxEffectId = counts[6];
                    m_clientInfo.maxMissileId = counts[7];
                }
                else
                {
                    m_clientInfo.maxOutfitId = counts[42];
                    m_clientInfo.maxNpcId = counts[43];
                    m_clientInfo.maxPokemonId = counts[44];
                    m_clientInfo.maxPokemonAddonId = counts[52];
                    m_clientInfo.maxPokemonAbilityId = counts[63];
                    m_clientInfo.maxEffectId = counts[64];
                    m_clientInfo.maxMissileId = counts[66];
                }
            }
            else
            {
                // Classic Tibia 4 sections: Item, Outfit, Effect, Missile
                m_clientInfo.maxEffectId = thirdCount;
                m_clientInfo.maxMissileId = fourthCount;
                m_clientInfo.maxNpcId = 0;
                m_clientInfo.maxPokemonId = 0;
            }

            loadNext();
        }

        private function readSpritesInfo(stream:FileStream):void
        {
            m_clientInfo.sprSignature = stream.readUnsignedInt();

            var version:Version = LegacyVersionMigration.resolveForImport(
                    m_clientInfo.datSignature,
                    m_clientInfo.sprSignature);

            if (ClientVersion.isRejectedPokeMythDatSignature(m_clientInfo.datSignature))
            {
                m_clientInfo.maxItemId = 0;
                m_clientInfo.maxOutfitId = 0;
                m_clientInfo.maxNpcId = 0;
                m_clientInfo.maxPokemonId = 0;
                m_clientInfo.maxPokemonAddonId = 0;
                m_clientInfo.maxPokemonAbilityId = 0;
                m_clientInfo.maxEffectId = 0;
                m_clientInfo.maxMissileId = 0;
                m_clientInfo.maxSpriteId = 0;

                dispatchEvent(createErrorEvent(Resources.getString(
                    "datSignatureRejected",
                    m_clientInfo.datSignature.toString(16).toUpperCase())));
                return;
            }

            if (!version
                    && ClientVersion.isReadablePokeMythDatSignature(m_clientInfo.datSignature)
                    && m_clientInfo.sprSignature == ClientVersion.SPR_SIGNATURE)
            {
                version = ClientVersion.createVersion();
            }

            if (!version)
            {
                m_clientInfo.maxItemId = 0;
                m_clientInfo.maxOutfitId = 0;
                m_clientInfo.maxNpcId = 0;
                m_clientInfo.maxPokemonId = 0;
                m_clientInfo.maxPokemonAddonId = 0;
                m_clientInfo.maxPokemonAbilityId = 0;
                m_clientInfo.maxEffectId = 0;
                m_clientInfo.maxMissileId = 0;
                m_clientInfo.maxSpriteId = 0;

                dispatchEvent(createErrorEvent(Resources.getString("unsupportedVersion")));
                return;
            }

            m_clientInfo.clientVersion = version.value;
            m_clientInfo.clientVersionStr = version.valueStr;

            // Official PokeMyth 333 (unique signatures).
            var isOfficial333:Boolean = (ClientVersion.isReadablePokeMythDatSignature(m_clientInfo.datSignature) &&
                m_clientInfo.sprSignature == ClientVersion.SPR_SIGNATURE);

            if (isOfficial333 && !ClientVersion.isCurrent(version.value))
            {
                var official:Version = ClientVersion.createVersion();
                m_clientInfo.clientVersion = official.value;
                m_clientInfo.clientVersionStr = official.valueStr;
            }

            var features:ClientFeatures = isOfficial333 || ClientVersion.isCurrent(version.value)
                ? LegacyVersionMigration.featuresForCurrent()
                : LegacyVersionMigration.featuresForLegacy(version.value);

            if (m_otfiLoaded)
            {
                // OTFI is source of truth for feature flags when present.
                // Keep extended true if version band requires it for sprite header size.
                if (features.extended)
                    m_clientInfo.features.extended = true;
            }
            else
            {
                m_clientInfo.features.extended = features.extended || m_clientInfo.extended;
                m_clientInfo.features.improvedAnimations = features.improvedAnimations;
                m_clientInfo.features.frameGroups = features.frameGroups;
                if (isOfficial333 || ClientVersion.isCurrent(version.value))
                    m_clientInfo.features.transparency = true;
            }

            if (m_clientInfo.features.extended || isOfficial333 || version.value >= 960)
                m_clientInfo.maxSpriteId = stream.readUnsignedInt();
            else
                m_clientInfo.maxSpriteId = stream.readUnsignedShort();

            loadNext();
        }

        private function metadataProgressHandler(event:ProgressEvent):void
        {
            var stream:FileStream = event.target as FileStream;
            // First 8 PokeMyth counts (20 bytes) are enough for the Open Assets preview.
            if (stream.bytesAvailable >= 20)
                readMetadaInfo(stream);

            stream.removeEventListener(ProgressEvent.PROGRESS, metadataProgressHandler);
            stream.removeEventListener(IOErrorEvent.IO_ERROR, ioErrorHandler);
            stream.close();
        }

        private function spritesProgressHandler(event:ProgressEvent):void
        {
            var stream:FileStream = event.target as FileStream;
            if (stream.bytesAvailable >= 8)
                readSpritesInfo(stream);

            stream.removeEventListener(ProgressEvent.PROGRESS, spritesProgressHandler);
            stream.removeEventListener(IOErrorEvent.IO_ERROR, ioErrorHandler);
            stream.close();
        }

        private function ioErrorHandler(event:IOErrorEvent):void
        {
            m_clientInfo = null;
            dispatchEvent(createErrorEvent(event.text, event.errorID));
        }

        private function createErrorEvent(text:String, id:uint = 0):ErrorEvent
        {
            return new ErrorEvent(ErrorEvent.ERROR, false, false, text, id);
        }
    }
}
