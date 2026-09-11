package otlib.core
{
    import otlib.things.MetadataReader;
    import otlib.things.MetadataReader6;
    import otlib.things.MetadataWriter;
    import otlib.things.MetadataWriter6;

    /**
     * Singleton registry for metadata controllers.
     * Default reader/writer is MetadataReader6 / MetadataWriter6 (property flag schema).
     * Classic versions use LegacyVersionMigration.createLegacyReader for the correct reader.
     * DAT header section count (4 vs 8) is handled by ThingTypeStorage, not the reader class.
     */
    public class MetadataControllerStorage
    {
        private static var _instance:MetadataControllerStorage;

        private var _controllers:Vector.<MetadataControllerDescriptor>;
        private var _defaultController:MetadataControllerDescriptor;

        public function MetadataControllerStorage()
        {
            _controllers = new Vector.<MetadataControllerDescriptor>();
            _defaultController = new MetadataControllerDescriptor("default", null, null);
            _controllers.push(_defaultController);
        }

        public static function getInstance():MetadataControllerStorage
        {
            if (!_instance)
                _instance = new MetadataControllerStorage();
            return _instance;
        }

        public function register(name:String, readerClass:Class, writerClass:Class):void
        {
            for each (var desc:MetadataControllerDescriptor in _controllers)
            {
                if (desc.name == name)
                    return;
            }
            _controllers.push(new MetadataControllerDescriptor(name, readerClass, writerClass));
        }

        public function getList():Array
        {
            var result:Array = [];
            for each (var desc:MetadataControllerDescriptor in _controllers)
            {
                result.push(desc);
            }
            return result;
        }

        public function getByName(name:String):MetadataControllerDescriptor
        {
            for each (var desc:MetadataControllerDescriptor in _controllers)
            {
                if (desc.name == name)
                    return desc;
            }
            return _defaultController;
        }

        public function get defaultController():MetadataControllerDescriptor
        {
            return _defaultController;
        }

        /**
         * Create a MetadataReader for the given client version.
         */
        public function createReader(controllerName:String, version:uint):MetadataReader
        {
            var desc:MetadataControllerDescriptor = getByName(controllerName);
            if (desc.readerClass != null)
                return new desc.readerClass() as MetadataReader;

            if (version > 0)
                return LegacyVersionMigration.createLegacyReader(version);

            return new MetadataReader6();
        }

        /**
         * Create a MetadataWriter for the given client version.
         * Property-flag writers: Writer6 covers 10.10+ and PokeMyth 333.
         */
        public function createWriter(controllerName:String, version:uint):MetadataWriter
        {
            var desc:MetadataControllerDescriptor = getByName(controllerName);
            if (desc.writerClass != null)
                return new desc.writerClass() as MetadataWriter;

            if (version > 0)
                return LegacyVersionMigration.createLegacyWriter(version);

            return new MetadataWriter6();
        }
    }
}
