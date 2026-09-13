package otlib.core
{
    /**
     * PokeMyth 3.33 (id 333) asset/map contract shared by ObjectBuilder.
     * Source of truth: PokeMyth-Server + PokeMyth-OTClient (read-only).
     *
     * DAT sections (37): Item, Outfit, Npc, Pokemon, PokemonAddon, PokemonAbility,
     * VisualEffect, Missile, then item-family / effect / missile leaves.
     * OTB: major 3 / minor 59
     * Features: extended (U32 sprites), transparency, frame-durations, frame-groups
     */
    public final class PokeMythContract
    {
        public static const CLIENT_ID:uint = ClientVersion.CURRENT; // 333
        public static const CLIENT_STR:String = ClientVersion.CURRENT_STR; // "3.33"

        public static const DAT_SIGNATURE:uint = ClientVersion.DAT_SIGNATURE; // 0x504D2533
        public static const DAT_SIGNATURE_V1:uint = ClientVersion.DAT_SIGNATURE_V1; // 0x504D1333
        public static const DAT_SIGNATURE_V0:uint = ClientVersion.DAT_SIGNATURE_V0; // 0x504D0333
        public static const SPR_SIGNATURE:uint = ClientVersion.SPR_SIGNATURE; // 0x504D5350

        public static const OTB_MAJOR:uint = 3;
        public static const OTB_MINOR:uint = ClientVersion.OTB_VERSION; // 59

        public static const DAT_SECTION_COUNT:uint = ClientVersion.DAT_SECTION_COUNT; // 37
        public static const DAT_SECTION_COUNT_V1:uint = ClientVersion.DAT_SECTION_COUNT_V1; // 17
        public static const DAT_SECTION_COUNT_V0:uint = ClientVersion.DAT_SECTION_COUNT_V0; // 8
        public static const CLASSIC_DAT_SECTION_COUNT:uint = 4;

        public static const ASSET_BASENAME:String = "PokeMyth";
        public static const DEFAULT_ATTRIBUTE_SERVER:String = "pms333";
        public static const LEGACY_ATTRIBUTE_SERVER:String = "pokemyth";

        public static function isCurrent(value:uint):Boolean
        {
            return ClientVersion.isCurrent(value);
        }

        public static function normalizeAttributeServer(value:String):String
        {
            if (!value || value.length == 0)
                return DEFAULT_ATTRIBUTE_SERVER;
            if (value == LEGACY_ATTRIBUTE_SERVER || value.toLowerCase() == "pokemyth")
                return DEFAULT_ATTRIBUTE_SERVER;
            return value;
        }
    }
}
