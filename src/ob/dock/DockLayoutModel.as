package ob.dock
{
    import flash.utils.Dictionary;

    /**
     * Single-mode dock document. Fractions and weights are normalized.
     * fromJson never throws; a bad document returns null.
     */
    public class DockLayoutModel
    {
        public static const SCHEMA:int = 4;
        public static const PROFILE:String = "single";
        public static const COLUMN_COUNT:int = 4;

        public static const LIBRARY:String = "library";
        public static const PREVIEW:String = "preview";
        public static const OBJECTS:String = "objects";
        public static const EDITOR:String = "editor";
        public static const SPRITES:String = "sprites";
        public static const LOG:String = "log";
        public static const REF_LIBRARY:String = "refLibrary";
        public static const REF_PREVIEW:String = "refPreview";
        public static const REF_OBJECTS:String = "refObjects";
        public static const DEST_LIBRARY:String = "destLibrary";
        public static const DEST_PREVIEW:String = "destPreview";
        public static const DEST_OBJECTS:String = "destObjects";
        public static const DUAL_PROFILE:String = "dual";

        public var columns:Vector.<Number> = new Vector.<Number>(COLUMN_COUNT, true);
        public var stacks:Vector.<Vector.<String>> = new Vector.<Vector.<String>>(COLUMN_COUNT, true);
        public var weights:Vector.<Vector.<Number>> = new Vector.<Vector.<Number>>(COLUMN_COUNT, true);
        public var footer:Vector.<String> = new Vector.<String>();
        public var footerWeight:Number = 0.18;

        private var _hidden:Dictionary = new Dictionary();
        private var _dual:Boolean = false;

        public function DockLayoutModel()
        {
            var i:int;
            for (i = 0; i < COLUMN_COUNT; i++)
            {
                columns[i] = 0.25;
                stacks[i] = new Vector.<String>();
                weights[i] = new Vector.<Number>();
            }
        }

        public static function createDefault():DockLayoutModel
        {
            var model:DockLayoutModel = new DockLayoutModel();
            model.columns[0] = 0;
            model.columns[1] = 0.50;
            model.columns[2] = 0.32;
            model.columns[3] = 0.18;
            model.stacks[0].push(LIBRARY, PREVIEW);
            model.weights[0].push(0.40, 0.60);
            model.stacks[1].push(OBJECTS);
            model.weights[1].push(1);
            model.stacks[2].push(EDITOR);
            model.weights[2].push(1);
            model.stacks[3].push(SPRITES);
            model.weights[3].push(1);
            model.footer.push(LOG);
            model.footerWeight = 0.18;
            model.normalize();
            return model;
        }

        /** Four columns: each side has a library over its preview, then its object list. */
        public static function createDual():DockLayoutModel
        {
            var model:DockLayoutModel = new DockLayoutModel();
            model._dual = true;
            model.columns[0] = 0;
            model.columns[1] = 0.50;
            model.columns[2] = 0;
            model.columns[3] = 0.50;
            model.stacks[0].push(REF_LIBRARY, REF_PREVIEW);
            model.weights[0].push(0.40, 0.60);
            model.stacks[1].push(REF_OBJECTS);
            model.weights[1].push(1);
            model.stacks[2].push(DEST_LIBRARY, DEST_PREVIEW);
            model.weights[2].push(0.40, 0.60);
            model.stacks[3].push(DEST_OBJECTS);
            model.weights[3].push(1);
            model.footer.push(LOG);
            model.footerWeight = 0.18;
            model.normalize();
            return model;
        }

        public static function fromJson(text:String):DockLayoutModel
        {
            return parse(text, false);
        }

        public static function fromDualJson(text:String):DockLayoutModel
        {
            return parse(text, true);
        }

        public function get dual():Boolean
        {
            return _dual;
        }

        private static function parse(text:String, dual:Boolean):DockLayoutModel
        {
            if (!text || text.length == 0)
                return null;
            var data:Object;
            try
            {
                data = JSON.parse(text);
            }
            catch (error:Error)
            {
                return null;
            }
            if (!data)
                return null;
            if (int(data.v) != SCHEMA)
                return null;
            var profile:String = data.profile ? String(data.profile) : "";
            if (!dual && profile == DUAL_PROFILE)
                return null;
            if (dual && profile == PROFILE)
                return null;
            var model:DockLayoutModel = new DockLayoutModel();
            model._dual = dual;
            readNumbers(data.columns, model.columns, COLUMN_COUNT);
            var stackSource:Object = data.stacks;
            var weightSource:Object = data.weights;
            var c:int;
            for (c = 0; c < COLUMN_COUNT; c++)
            {
                var ids:Array = stackSource is Array ? stackSource[c] as Array : null;
                if (ids)
                {
                    for (var k:int = 0; k < ids.length; k++)
                    {
                        var id:String = String(ids[k]);
                        if (model.isKnown(id))
                            model.stacks[c].push(id);
                    }
                }
                var wlist:Array = null;
                if (weightSource)
                {
                    if (weightSource is Array)
                        wlist = weightSource[c] as Array;
                    else
                        wlist = weightSource[String(c)] as Array;
                }
                if (wlist)
                {
                    for (var w:int = 0; w < wlist.length; w++)
                        model.weights[c].push(numberOr(wlist[w], 0));
                }
            }
            var foot:Array = data.footer as Array;
            if (foot)
            {
                for (var f:int = 0; f < foot.length; f++)
                {
                    var fid:String = String(foot[f]);
                    if (model.isKnown(fid))
                        model.footer.push(fid);
                }
            }
            model.footerWeight = numberOr(data.footerWeight, 0.18);
            var hidden:Array = data.hidden as Array;
            if (hidden)
            {
                for (var h:int = 0; h < hidden.length; h++)
                {
                    var hid:String = String(hidden[h]);
                    if (model.isKnown(hid))
                        model._hidden[hid] = true;
                }
            }
            model.ensurePlaced();
            model.normalize();
            return model;
        }

        public function toJson():String
        {
            normalize();
            var stackOut:Array = [];
            var weightOut:Array = [];
            for (var c:int = 0; c < COLUMN_COUNT; c++)
            {
                stackOut.push(vectorToArray(stacks[c]));
                weightOut.push(vectorToArray(weights[c]));
            }
            var hiddenOut:Array = [];
            for each (var id:String in idList())
            {
                if (_hidden[id])
                    hiddenOut.push(id);
            }
            var doc:Object = {
                v: SCHEMA,
                profile: _dual ? DUAL_PROFILE : PROFILE,
                columns: vectorToArray(columns),
                stacks: stackOut,
                weights: weightOut,
                footer: vectorToArray(footer),
                footerWeight: footerWeight,
                hidden: hiddenOut
            };
            return JSON.stringify(doc);
        }

        public function isHidden(id:String):Boolean
        {
            return _hidden[id] == true;
        }

        public function setHidden(id:String, value:Boolean):void
        {
            if (!isKnown(id))
                return;
            if (value)
                _hidden[id] = true;
            else
                delete _hidden[id];
        }

        public function columnOf(id:String):int
        {
            for (var c:int = 0; c < COLUMN_COUNT; c++)
            {
                if (stacks[c].indexOf(id) >= 0)
                    return c;
            }
            return -1;
        }

        public function indexInColumn(id:String):int
        {
            var column:int = columnOf(id);
            if (column < 0)
                return -1;
            return stacks[column].indexOf(id);
        }

        public function footerIndex(id:String):int
        {
            return footer.indexOf(id);
        }

        /**
         * Move a panel. column &lt; 0 inserts into the footer.
         * Returns false when the panel stays where it already is.
         */
        public function place(id:String, column:int, index:int):Boolean
        {
            if (!isKnown(id))
                return false;
            var fromColumn:int = columnOf(id);
            var fromIndex:int = fromColumn >= 0 ? stacks[fromColumn].indexOf(id) : footer.indexOf(id);
            if (fromIndex < 0)
                return false;
            if (fromColumn == column && fromIndex == index)
                return false;
            if (fromColumn >= 0)
            {
                stacks[fromColumn].splice(fromIndex, 1);
                if (fromIndex < weights[fromColumn].length)
                    weights[fromColumn].splice(fromIndex, 1);
                if (column == fromColumn && index > fromIndex)
                    index--;
            }
            else
            {
                footer.splice(fromIndex, 1);
            }
            if (column < 0)
            {
                if (index < 0 || index > footer.length)
                    index = footer.length;
                footer.splice(index, 0, id);
            }
            else
            {
                var opening:Boolean = !columnHasVisible(column);
                if (index < 0 || index > stacks[column].length)
                    index = stacks[column].length;
                stacks[column].splice(index, 0, id);
                weights[column].splice(index, 0, 1);
                if (opening || isNaN(columns[column]) || columns[column] <= 0)
                    columns[column] = 0.25;
            }
            normalize();
            return true;
        }

        /**
         * Exchange two panels. Column width fractions move with the panel only
         * when each panel is the only one in its column. A footer slot swaps
         * the panel into that slot and leaves column fractions alone.
         */
        public function swapPanels(a:String, b:String):Boolean
        {
            if (!a || !b || a == b || !isKnown(a) || !isKnown(b))
                return false;
            var ca:int = columnOf(a);
            var cb:int = columnOf(b);
            var ia:int = ca >= 0 ? indexInColumn(a) : footerIndex(a);
            var ib:int = cb >= 0 ? indexInColumn(b) : footerIndex(b);
            if (ia < 0 || ib < 0)
                return false;
            if (ca >= 0)
                stacks[ca][ia] = b;
            else
                footer[ia] = b;
            if (cb >= 0)
                stacks[cb][ib] = a;
            else
                footer[ib] = a;
            if (ca >= 0 && cb >= 0 && ca != cb
                    && stacks[ca].length == 1 && stacks[cb].length == 1)
            {
                var widthA:Number = columns[ca];
                columns[ca] = columns[cb];
                columns[cb] = widthA;
            }
            normalize();
            return true;
        }

        public function visibleColumnCount():int
        {
            var n:int = 0;
            for (var c:int = 0; c < COLUMN_COUNT; c++)
            {
                if (columnHasVisible(c))
                    n++;
            }
            return n;
        }

        public static function minWidth(id:String):Number
        {
            switch (id)
            {
                case LIBRARY:
                    return 220;
                case PREVIEW:
                    return 165;
                case OBJECTS:
                case SPRITES:
                    return 190;
                case EDITOR:
                    return 310;
                case LOG:
                    return 200;
                case REF_LIBRARY:
                case DEST_LIBRARY:
                    return 220;
                case REF_PREVIEW:
                case DEST_PREVIEW:
                    return 165;
                case REF_OBJECTS:
                case DEST_OBJECTS:
                    return 190;
            }
            return 0;
        }

        public static function minHeight(id:String):Number
        {
            switch (id)
            {
                case LIBRARY:
                    return 120;
                case PREVIEW:
                    return 180;
                case OBJECTS:
                    return 160;
                case EDITOR:
                    return 200;
                case SPRITES:
                    return 160;
                case LOG:
                    return 30;
                case REF_LIBRARY:
                case DEST_LIBRARY:
                    return 120;
                case REF_PREVIEW:
                case DEST_PREVIEW:
                    return 180;
                case REF_OBJECTS:
                case DEST_OBJECTS:
                    return 160;
            }
            return 0;
        }

        public function columnMinWidth(column:int, scale:Number = 1):Number
        {
            if (column < 0 || column >= COLUMN_COUNT)
                return 0;
            if (!columnHasVisible(column))
                return 0;
            var maxMin:Number = 0;
            for (var i:int = 0; i < stacks[column].length; i++)
            {
                var id:String = stacks[column][i];
                if (isHidden(id))
                    continue;
                var w:Number = minWidth(id) * scale;
                if (w > maxMin)
                    maxMin = w;
            }
            return maxMin;
        }

        public function columnHasVisible(column:int):Boolean
        {
            if (column < 0 || column >= COLUMN_COUNT)
                return false;
            for (var i:int = 0; i < stacks[column].length; i++)
            {
                if (!isHidden(stacks[column][i]))
                    return true;
            }
            return false;
        }

        public function footerVisible():Boolean
        {
            for (var i:int = 0; i < footer.length; i++)
            {
                if (!isHidden(footer[i]))
                    return true;
            }
            return false;
        }

        public function summary():String
        {
            var cols:Array = [];
            for (var c:int = 0; c < COLUMN_COUNT; c++)
                cols.push(round3(columns[c]));
            var stackText:Array = [];
            for (c = 0; c < COLUMN_COUNT; c++)
                stackText.push(stacks[c].join("+"));
            var hiddenText:Array = [];
            for each (var id:String in idList())
            {
                if (isHidden(id))
                    hiddenText.push(id);
            }
            return "columns=" + cols.join(",")
                + " stacks=" + stackText.join("|")
                + " footer=" + footer.join("+")
                + " footerWeight=" + round3(footerWeight)
                + " hidden=" + hiddenText.join(",");
        }

        public function normalize():void
        {
            normalizeFractions(columns);
            var c:int;
            for (c = 0; c < COLUMN_COUNT; c++)
            {
                while (weights[c].length < stacks[c].length)
                    weights[c].push(1);
                if (weights[c].length > stacks[c].length)
                    weights[c].length = stacks[c].length;
                normalizeFractions(weights[c]);
            }
            if (footerWeight < 0.05)
                footerWeight = 0.05;
            if (footerWeight > 0.6)
                footerWeight = 0.6;
        }

        private function ensurePlaced():void
        {
            var seen:Dictionary = new Dictionary();
            var c:int;
            var i:int;
            for (c = 0; c < COLUMN_COUNT; c++)
            {
                var kept:Vector.<String> = new Vector.<String>();
                var keptW:Vector.<Number> = new Vector.<Number>();
                for (i = 0; i < stacks[c].length; i++)
                {
                    var id:String = stacks[c][i];
                    if (seen[id])
                        continue;
                    seen[id] = true;
                    kept.push(id);
                    keptW.push(i < weights[c].length ? weights[c][i] : 1);
                }
                stacks[c] = kept;
                weights[c] = keptW;
            }
            var keptFooter:Vector.<String> = new Vector.<String>();
            for (i = 0; i < footer.length; i++)
            {
                if (seen[footer[i]])
                    continue;
                seen[footer[i]] = true;
                keptFooter.push(footer[i]);
            }
            footer = keptFooter;
            var defaults:DockLayoutModel = _dual ? createDual() : createDefault();
            var ids:Array = _dual
                ? [REF_LIBRARY, REF_PREVIEW, REF_OBJECTS, DEST_LIBRARY, DEST_PREVIEW, DEST_OBJECTS, LOG]
                : [LIBRARY, PREVIEW, OBJECTS, EDITOR, SPRITES, LOG];
            for (i = 0; i < ids.length; i++)
            {
                if (seen[ids[i]])
                    continue;
                if (ids[i] == LOG)
                {
                    footer.push(LOG);
                    continue;
                }
                var col:int = defaults.columnOf(ids[i]);
                if (col < 0)
                    col = 0;
                if (ids[i] == LIBRARY || ids[i] == REF_LIBRARY || ids[i] == DEST_LIBRARY)
                {
                    stacks[col].splice(0, 0, ids[i]);
                    weights[col].splice(0, 0, 0.40);
                }
                else
                {
                    stacks[col].push(ids[i]);
                    weights[col].push(1);
                }
            }
        }

        private static function normalizeFractions(values:Vector.<Number>):void
        {
            if (!values || values.length == 0)
                return;
            var sum:Number = 0;
            var i:int;
            for (i = 0; i < values.length; i++)
            {
                if (isNaN(values[i]) || values[i] < 0)
                    values[i] = 0;
                sum += values[i];
            }
            if (sum <= 0)
            {
                var even:Number = 1 / values.length;
                for (i = 0; i < values.length; i++)
                    values[i] = even;
                return;
            }
            for (i = 0; i < values.length; i++)
                values[i] = values[i] / sum;
        }

        private static function readNumbers(source:Object, dest:Vector.<Number>, count:int):void
        {
            var list:Array = source as Array;
            for (var i:int = 0; i < count; i++)
                dest[i] = (list && i < list.length) ? numberOr(list[i], 0) : 0;
        }

        private static function numberOr(value:Object, fallback:Number):Number
        {
            var n:Number = Number(value);
            if (isNaN(n))
                return fallback;
            return n;
        }

        private function isKnown(id:String):Boolean
        {
            if (_dual)
                return id == REF_LIBRARY || id == REF_PREVIEW || id == REF_OBJECTS
                    || id == DEST_LIBRARY || id == DEST_PREVIEW || id == DEST_OBJECTS
                    || id == LOG;
            return id == LIBRARY || id == PREVIEW || id == OBJECTS
                || id == EDITOR || id == SPRITES || id == LOG;
        }

        private function idList():Array
        {
            if (_dual)
                return [REF_LIBRARY, REF_PREVIEW, REF_OBJECTS, DEST_LIBRARY, DEST_PREVIEW, DEST_OBJECTS, LOG];
            return [LIBRARY, PREVIEW, OBJECTS, EDITOR, SPRITES, LOG];
        }

        private static function vectorToArray(values:Object):Array
        {
            var out:Array = [];
            var n:int = values.length;
            for (var i:int = 0; i < n; i++)
                out.push(values[i]);
            return out;
        }

        private static function round3(n:Number):Number
        {
            return Math.round(n * 1000) / 1000;
        }
    }
}
