/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  Data-driven category descriptor (mirrors RME CategoryDefinition).
*/

package otlib.things
{
    public class CategoryDefinition
    {
        /** Wire / DAT section index within the profile order. */
        public var id:uint;

        /** Stable key used in storage/UI ("item", "visualEffect", ...). */
        public var key:String;

        /** Display name. */
        public var name:String;

        public var firstClientId:uint;

        public var isDatSection:Boolean;

        public var hasSprites:Boolean;

        public var hasAnimation:Boolean;

        /** Frame groups / multi-direction (outfit-like). */
        public var hasDirection:Boolean;

        public var usesOtbClientId:Boolean;

        /**
         * Render mode: "item" | "outfitColorized" | "creatureLook" | "effect" | "missile" | "none"
         */
        public var renderMode:String;

        /**
         * Palette: "mapItem" | "creatureNpc" | "creaturePokemon" | "browseOnly" | "none"
         */
        public var paletteType:String;

        /**
         * When true, shares the effects dictionary (classic "effect" vs "visualEffect").
         */
        public var sharesEffectStorage:Boolean;

        /** Pokemon / PokemonAddon / PokemonAbility (no trainer color mask). */
        public var isPokemonFamily:Boolean;

        /** Item section or an item-family leaf (item flags, OTB, no directions). */
        public var isItemFamily:Boolean;

        /** Shown in the left-hand category dropdown (not item-family leaves). */
        public var showInSidebar:Boolean;

        /** Dropdown group label for item-family leaves ("Corpses", ""). */
        public var uiGroup:String;

        public function CategoryDefinition(
            id:uint = 0,
            key:String = null,
            name:String = null,
            firstClientId:uint = 1,
            isDatSection:Boolean = true,
            hasSprites:Boolean = true,
            hasAnimation:Boolean = true,
            hasDirection:Boolean = false,
            usesOtbClientId:Boolean = false,
            renderMode:String = "none",
            paletteType:String = "none",
            sharesEffectStorage:Boolean = false,
            isPokemonFamily:Boolean = false,
            isItemFamily:Boolean = false,
            showInSidebar:Boolean = true,
            uiGroup:String = "")
        {
            this.id = id;
            this.key = key;
            this.name = name;
            this.firstClientId = firstClientId;
            this.isDatSection = isDatSection;
            this.hasSprites = hasSprites;
            this.hasAnimation = hasAnimation;
            this.hasDirection = hasDirection;
            this.usesOtbClientId = usesOtbClientId;
            this.renderMode = renderMode;
            this.paletteType = paletteType;
            this.sharesEffectStorage = sharesEffectStorage;
            this.isPokemonFamily = isPokemonFamily;
            this.isItemFamily = isItemFamily;
            this.showInSidebar = showInSidebar;
            this.uiGroup = uiGroup ? uiGroup : "";
        }

        public function clone():CategoryDefinition
        {
            return new CategoryDefinition(
                id, key, name, firstClientId, isDatSection, hasSprites, hasAnimation,
                hasDirection, usesOtbClientId, renderMode, paletteType, sharesEffectStorage,
                isPokemonFamily, isItemFamily, showInSidebar, uiGroup);
        }
    }
}
