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

package otlib.items
{
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    import by.blooddy.crypto.MD5;

    import otlib.things.ThingCategory;
    import otlib.things.ThingType;
    import otlib.things.FrameGroupType;
    import otlib.sprites.Sprite;
    import otlib.sprites.SpriteStorage;
    import otlib.geom.Size;

    /**
     * Utility class for synchronizing flags between ThingType (tibia.dat)
     * and ServerItem (items.otb).
     *
     * This is the single source of truth for all flag mappings between
     * DAT properties and OTB properties. Mirrors item-editor behavior.
     *
     * ThingType is the source of truth for flags when editing.
     * ServerItem stores the mapping Server ID -> Client ID.
     */
    public class OtbSync
    {
        /**
         * Updates a ServerItem's flags and attributes from a ThingType.
         * Call this when "Reload Attributes" is used.
         *
         * This mirrors item-editor's ReloadItem behavior.
         * NOTE: Type is NOT synced by default - only flags.
         *
         * @param serverItem The server item to update
         * @param thingType The thing type with current flag values
         * @param syncType If true, also sync type. Use for new items only.
         * @param clientVersion Unused for 3.33 (always modern flag set). Kept for call-site compatibility.
         * @param spriteStorage SpriteStorage instance for sprite hash calculation (optional)
         */
        public static function syncFromThingType(serverItem:ServerItem, thingType:ThingType, syncType:Boolean = false, clientVersion:uint = 0, spriteStorage:SpriteStorage = null):void
        {
            if (!serverItem || !thingType)
                return;

            // ------------------------------------------------------------------
            // TYPE (only sync when creating new items)
            // ------------------------------------------------------------------
            if (syncType)
            {
                if (thingType.isGround)
                {
                    serverItem.type = ServerItemType.GROUND;
                }
                else if (thingType.isContainer)
                {
                    serverItem.type = ServerItemType.CONTAINER;
                }
                else if (thingType.isFluidContainer)
                {
                    serverItem.type = ServerItemType.FLUID;
                }
                else if (thingType.isFluid)
                {
                    serverItem.type = ServerItemType.SPLASH;
                }
                else
                {
                    serverItem.type = ServerItemType.NONE;
                }
            }

            // ------------------------------------------------------------------
            // SPRITE HASH (ItemEditor parity)
            // ------------------------------------------------------------------
            // Create hash if type is not deprecated and not NONE (unless needed)
            // Only if we have the callback to get sprites
            if (spriteStorage != null && serverItem.type != ServerItemType.DEPRECATED)
            {
                serverItem.spriteHash = spriteStorage.getSpriteHash(thingType);
                serverItem.spriteAssigned = true;
            }

            // ------------------------------------------------------------------
            // FLAGS (boolean properties stored as bits in OTB)
            // ------------------------------------------------------------------
            serverItem.unpassable = thingType.isUnpassable;
            serverItem.blockMissiles = thingType.blockMissile;
            serverItem.blockPathfinder = thingType.blockPathfind;
            serverItem.hasElevation = thingType.hasElevation;
            serverItem.multiUse = thingType.multiUse;
            serverItem.pickupable = thingType.pickupable;
            serverItem.movable = !thingType.isUnmoveable; // Note: inverted!
            serverItem.stackable = thingType.stackable;
            serverItem.readable = thingType.writable || thingType.writableOnce || (thingType.isLensHelp && thingType.lensHelp == 1112);
            serverItem.rotatable = thingType.rotatable;
            serverItem.hangable = thingType.hangable;
            serverItem.hookSouth = thingType.isVertical;
            serverItem.hookEast = thingType.isHorizontal;
            serverItem.ignoreLook = thingType.ignoreLook;
            serverItem.allowDistanceRead = false; // Not stored in DAT

            // ------------------------------------------------------------------
            // VERSION-SPECIFIC FLAG FILTERING (ItemEditor Parity)
            // ------------------------------------------------------------------

            // ForceUse and FullGround: always sync for 3.33 (modern).
            serverItem.forceUse = thingType.forceUse;
            serverItem.fullGround = thingType.isFullGround;

            // HasCharges: ItemEditor ignores in all plugins.
            serverItem.hasCharges = false;

            // IsAnimation: derived from frame count, not DAT animateAlways.
            var group:Object = thingType.getFrameGroup(FrameGroupType.DEFAULT);
            serverItem.isAnimation = (group && group.frames > 1);

            // ------------------------------------------------------------------
            // ATTRIBUTES (additional data with values)
            // ------------------------------------------------------------------

            serverItem.lightLevel = thingType.lightLevel;
            serverItem.lightColor = thingType.lightColor;

            if (thingType.isGround)
                serverItem.groundSpeed = thingType.groundSpeed;

            serverItem.minimapColor = thingType.miniMapColor;

            // Readable chars: Writable -> maxReadWriteChars, WritableOnce -> maxReadChars
            if (thingType.writable)
            {
                serverItem.maxReadWriteChars = thingType.maxReadWriteChars;
            }
            else
            {
                serverItem.maxReadWriteChars = 0;
            }

            if (thingType.writableOnce)
            {
                serverItem.maxReadChars = thingType.maxReadChars;
            }
            else
            {
                serverItem.maxReadChars = 0;
            }

            // Stack order (tile rendering order)
            if (thingType.isGroundBorder)
            {
                serverItem.stackOrder = TileStackOrder.BORDER;
                serverItem.hasStackOrder = true;
            }
            else if (thingType.isOnBottom)
            {
                serverItem.stackOrder = TileStackOrder.BOTTOM;
                serverItem.hasStackOrder = true;
            }
            else if (thingType.isOnTop)
            {
                serverItem.stackOrder = TileStackOrder.TOP;
                serverItem.hasStackOrder = true;
            }
            else
            {
                serverItem.stackOrder = TileStackOrder.NONE;
                serverItem.hasStackOrder = false;
            }

            // NAME (ItemEditor parity)
            // ItemEditor maps marketName -> Name (OTB attribute 0x1D)
            if (thingType.marketName && thingType.marketName.length > 0)
            {
                serverItem.name = thingType.marketName; // OTB name, NOT nameXml
            }

            // TRADE AS (ItemEditor parity)
            if (thingType.marketTradeAs != 0)
            {
                serverItem.tradeAs = thingType.marketTradeAs;
            }
        }

        /**
         * Creates a new ServerItem from a ThingType.
         * Used when creating missing items in OTB.
         * For new items, type IS synced from ThingType.
         *
         * @param thingType The thing type to create from
         * @param serverId The server ID to assign
         * @param clientVersion The client version for flag filtering
         * @param spriteStorage SpriteStorage for hash calculation
         * @return A new ServerItem with synced flags and type
         */
        public static function createFromThingType(thingType:ThingType, serverId:uint, clientVersion:uint = 0, spriteStorage:SpriteStorage = null):ServerItem
        {
            var item:ServerItem = new ServerItem();
            item.id = serverId;
            item.clientId = thingType.id;
            item.datCategory = ThingCategory.luaKey(thingType.category);

            // For NEW items, sync type too
            syncFromThingType(item, thingType, true, clientVersion, spriteStorage);

            return item;
        }

        /**
         * Checks if a ServerItem's synced flags match a ThingType.
         * Aligns with syncFromThingType (versioned forceUse/fullGround, animation, stack order).
         * Type is NOT compared — intentional OTB type overrides must not mark the item out of sync.
         */
        public static function flagsMatch(serverItem:ServerItem, thingType:ThingType, clientVersion:uint = 0):Boolean
        {
            if (!serverItem || !thingType)
                return false;

            if (serverItem.unpassable != thingType.isUnpassable)
                return false;
            if (serverItem.blockMissiles != thingType.blockMissile)
                return false;
            if (serverItem.blockPathfinder != thingType.blockPathfind)
                return false;
            if (serverItem.hasElevation != thingType.hasElevation)
                return false;
            if (serverItem.multiUse != thingType.multiUse)
                return false;
            if (serverItem.pickupable != thingType.pickupable)
                return false;
            if (serverItem.movable != !thingType.isUnmoveable)
                return false;
            if (serverItem.stackable != thingType.stackable)
                return false;
            if (serverItem.readable != (thingType.writable || thingType.writableOnce || (thingType.isLensHelp && thingType.lensHelp == 1112)))
                return false;

            if (thingType.writable && serverItem.maxReadWriteChars != thingType.maxReadWriteChars)
                return false;
            if (thingType.writableOnce && serverItem.maxReadChars != thingType.maxReadChars)
                return false;

            if (serverItem.rotatable != thingType.rotatable)
                return false;
            if (serverItem.hangable != thingType.hangable)
                return false;
            if (serverItem.hookEast != thingType.isHorizontal)
                return false;
            if (serverItem.hookSouth != thingType.isVertical)
                return false;
            if (serverItem.ignoreLook != thingType.ignoreLook)
                return false;

            if (serverItem.hasCharges)
                return false;

            var expectedForceUse:Boolean = thingType.forceUse;
            var expectedFullGround:Boolean = thingType.isFullGround;
            if (serverItem.forceUse != expectedForceUse)
                return false;
            if (serverItem.fullGround != expectedFullGround)
                return false;

            var group:Object = thingType.getFrameGroup(FrameGroupType.DEFAULT);
            var expectedAnim:Boolean = (group && group.frames > 1);
            if (serverItem.isAnimation != expectedAnim)
                return false;

            var expectedStackOrder:uint = TileStackOrder.NONE;
            var expectedHasStackOrder:Boolean = false;
            if (thingType.isGroundBorder)
            {
                expectedStackOrder = TileStackOrder.BORDER;
                expectedHasStackOrder = true;
            }
            else if (thingType.isOnBottom)
            {
                expectedStackOrder = TileStackOrder.BOTTOM;
                expectedHasStackOrder = true;
            }
            else if (thingType.isOnTop)
            {
                expectedStackOrder = TileStackOrder.TOP;
                expectedHasStackOrder = true;
            }

            if (serverItem.hasStackOrder != expectedHasStackOrder)
                return false;
            if (expectedHasStackOrder && serverItem.stackOrder != expectedStackOrder)
                return false;

            return true;
        }

        /**
         * Returns a map of field names to true when OTB value differs from DAT-derived value.
         */
        public static function fieldMismatches(serverItem:ServerItem,
                                               thingType:ThingType,
                                               clientVersion:uint = 0,
                                               spriteStorage:SpriteStorage = null):Object
        {
            var mismatches:Object = {};
            if (!serverItem || !thingType)
                return mismatches;

            var expected:ServerItem = createFromThingType(thingType, serverItem.id, clientVersion, spriteStorage);
            if (!expected)
                return mismatches;

            mismatches.unpassable = serverItem.unpassable != expected.unpassable;
            mismatches.blockMissiles = serverItem.blockMissiles != expected.blockMissiles;
            mismatches.blockPathfinder = serverItem.blockPathfinder != expected.blockPathfinder;
            mismatches.hasElevation = serverItem.hasElevation != expected.hasElevation;
            mismatches.forceUse = serverItem.forceUse != expected.forceUse;
            mismatches.multiUse = serverItem.multiUse != expected.multiUse;
            mismatches.pickupable = serverItem.pickupable != expected.pickupable;
            mismatches.movable = serverItem.movable != expected.movable;
            mismatches.stackable = serverItem.stackable != expected.stackable;
            mismatches.readable = serverItem.readable != expected.readable;
            mismatches.rotatable = serverItem.rotatable != expected.rotatable;
            mismatches.hangable = serverItem.hangable != expected.hangable;
            mismatches.hookEast = serverItem.hookEast != expected.hookEast;
            mismatches.hookSouth = serverItem.hookSouth != expected.hookSouth;
            mismatches.ignoreLook = serverItem.ignoreLook != expected.ignoreLook;
            mismatches.isAnimation = serverItem.isAnimation != expected.isAnimation;
            mismatches.fullGround = serverItem.fullGround != expected.fullGround;
            mismatches.groundSpeed = serverItem.groundSpeed != expected.groundSpeed;
            mismatches.lightLevel = serverItem.lightLevel != expected.lightLevel;
            mismatches.lightColor = serverItem.lightColor != expected.lightColor;
            mismatches.minimapColor = serverItem.minimapColor != expected.minimapColor;
            mismatches.tradeAs = serverItem.tradeAs != expected.tradeAs;
            mismatches.stackOrder = serverItem.stackOrder != expected.stackOrder;
            mismatches.type = serverItem.type != expected.type;
            mismatches.maxReadChars = serverItem.maxReadChars != expected.maxReadChars;
            mismatches.maxReadWriteChars = serverItem.maxReadWriteChars != expected.maxReadWriteChars;
            return mismatches;
        }

        /**
         * One row per differing fieldMismatches key, plus name and sprite hash.
         * Each object has field:String, otb:String, dat:String.
         * otbItem is the current form (or stored item). datThing is the client thing.
         */
        public static function collectSyncDiff(otbItem:ServerItem, datThing:ThingType, spriteHashMatch:Boolean):Array
        {
            var rows:Array = [];
            if (!otbItem || !datThing)
                return rows;

            var expected:ServerItem = createFromThingType(datThing, otbItem.id, 0, null);
            if (!expected)
                return rows;

            addDiff(rows, "unpassable", otbItem.unpassable, expected.unpassable);
            addDiff(rows, "blockMissiles", otbItem.blockMissiles, expected.blockMissiles);
            addDiff(rows, "blockPathfinder", otbItem.blockPathfinder, expected.blockPathfinder);
            addDiff(rows, "hasElevation", otbItem.hasElevation, expected.hasElevation);
            addDiff(rows, "forceUse", otbItem.forceUse, expected.forceUse);
            addDiff(rows, "multiUse", otbItem.multiUse, expected.multiUse);
            addDiff(rows, "pickupable", otbItem.pickupable, expected.pickupable);
            addDiff(rows, "movable", otbItem.movable, expected.movable);
            addDiff(rows, "stackable", otbItem.stackable, expected.stackable);
            addDiff(rows, "readable", otbItem.readable, expected.readable);
            addDiff(rows, "rotatable", otbItem.rotatable, expected.rotatable);
            addDiff(rows, "hangable", otbItem.hangable, expected.hangable);
            addDiff(rows, "hookEast", otbItem.hookEast, expected.hookEast);
            addDiff(rows, "hookSouth", otbItem.hookSouth, expected.hookSouth);
            addDiff(rows, "ignoreLook", otbItem.ignoreLook, expected.ignoreLook);
            addDiff(rows, "isAnimation", otbItem.isAnimation, expected.isAnimation);
            addDiff(rows, "fullGround", otbItem.fullGround, expected.fullGround);
            addNumberDiff(rows, "groundSpeed", otbItem.groundSpeed, expected.groundSpeed);
            addNumberDiff(rows, "lightLevel", otbItem.lightLevel, expected.lightLevel);
            addNumberDiff(rows, "lightColor", otbItem.lightColor, expected.lightColor);
            addNumberDiff(rows, "minimapColor", otbItem.minimapColor, expected.minimapColor);
            addNumberDiff(rows, "tradeAs", otbItem.tradeAs, expected.tradeAs);
            addNumberDiff(rows, "stackOrder", otbItem.stackOrder, expected.stackOrder);
            addNumberDiff(rows, "type", otbItem.type, expected.type);
            addNumberDiff(rows, "maxReadChars", otbItem.maxReadChars, expected.maxReadChars);
            addNumberDiff(rows, "maxReadWriteChars", otbItem.maxReadWriteChars, expected.maxReadWriteChars);

            var otbName:String = otbItem.name ? otbItem.name : "";
            var datName:String = datThing.marketName ? datThing.marketName : "";
            if (otbName != datName)
            {
                rows.push({ field: "name", otb: otbName, dat: datName });
            }
            if (!spriteHashMatch || rows.length > 0)
            {
                rows.push({
                    field: "spriteHash",
                    otb: spriteHashMatch ? "matches" : "differs",
                    dat: spriteHashMatch ? "matches" : "differs"
                });
            }
            return rows;
        }

        private static function addDiff(rows:Array, field:String, otbValue:Boolean, datValue:Boolean):void
        {
            if (otbValue == datValue)
                return;
            rows.push({ field: field, otb: otbValue ? "yes" : "no", dat: datValue ? "yes" : "no" });
        }

        private static function addNumberDiff(rows:Array, field:String, otbValue:uint, datValue:uint):void
        {
            if (otbValue == datValue)
                return;
            rows.push({ field: field, otb: String(otbValue), dat: String(datValue) });
        }
    }
}
