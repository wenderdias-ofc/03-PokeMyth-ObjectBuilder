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

package ob.utils
{
    import flash.filesystem.File;
    import flash.filesystem.FileMode;
    import flash.filesystem.FileStream;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    import by.blooddy.crypto.MD5;

    /**
     * Light content fingerprint for a DAT/SPR client side.
     * Uses signatures, file sizes, and partial hashes (not full-file hashes).
     */
    public final class ClientSideFingerprint
    {
        private static const PARTIAL_BYTES:uint = 65536;

        public function ClientSideFingerprint()
        {
        }

        /**
         * Full side token: sigs + sizes + partial hashes.
         * Used for the reference side of a Dual pair.
         */
        private static function fingerprintSide(datFile:File, sprFile:File):String
        {
            var datSig:uint = readSignature(datFile);
            var sprSig:uint = readSignature(sprFile);
            var datSize:Number = fileSize(datFile);
            var sprSize:Number = fileSize(sprFile);
            var datHash:String = partialHash(datFile);
            var sprHash:String = partialHash(sprFile);
            return [
                "d" + datSig.toString(16),
                "s" + sprSig.toString(16),
                "dz" + datSize,
                "sz" + sprSize,
                "dh" + datHash,
                "sh" + sprHash
            ].join(":");
        }

        /**
         * Destination identity that survives migrate/save content changes:
         * signatures only (same client version family).
         */
        private static function fingerprintDestStable(datFile:File, sprFile:File):String
        {
            var datSig:uint = readSignature(datFile);
            var sprSig:uint = readSignature(sprFile);
            return "d" + datSig.toString(16) + ":s" + sprSig.toString(16);
        }

        /**
         * Pair key = full ref fingerprint + stable dest signatures.
         * Path-independent; moving folders still matches.
         */
        public static function pairKey(refDat:File, refSpr:File, destDat:File, destSpr:File):String
        {
            var refFp:String = fingerprintSide(refDat, refSpr);
            var destFp:String = fingerprintDestStable(destDat, destSpr);
            var token:ByteArray = new ByteArray();
            token.writeUTFBytes(refFp + "|" + destFp);
            var digest:String = MD5.hashBytes(token);
            token.clear();
            return digest;
        }

        private static function fileSize(file:File):Number
        {
            if (!file || !file.exists)
                return 0;
            return file.size;
        }

        private static function readSignature(file:File):uint
        {
            if (!file || !file.exists || file.size < 4)
                return 0;

            var stream:FileStream = new FileStream();
            try
            {
                stream.open(file, FileMode.READ);
                stream.endian = Endian.LITTLE_ENDIAN;
                return stream.readUnsignedInt();
            }
            catch (error:Error)
            {
                return 0;
            }
            finally
            {
                try { stream.close(); } catch (closeError:Error) {}
            }
            return 0;
        }

        private static function partialHash(file:File):String
        {
            if (!file || !file.exists || file.size == 0)
                return "0";

            var stream:FileStream = new FileStream();
            var bytes:ByteArray = new ByteArray();
            try
            {
                stream.open(file, FileMode.READ);
                var headLen:uint = Math.min(PARTIAL_BYTES, file.size);
                stream.readBytes(bytes, 0, headLen);

                if (file.size > PARTIAL_BYTES * 2)
                {
                    stream.position = file.size - PARTIAL_BYTES;
                    stream.readBytes(bytes, bytes.length, PARTIAL_BYTES);
                }
                else if (file.size > PARTIAL_BYTES)
                {
                    var rest:uint = file.size - PARTIAL_BYTES;
                    stream.position = PARTIAL_BYTES;
                    stream.readBytes(bytes, bytes.length, rest);
                }

                return MD5.hashBytes(bytes);
            }
            catch (error:Error)
            {
                return "err";
            }
            finally
            {
                try { stream.close(); } catch (closeError:Error) {}
                bytes.clear();
            }
            return "0";
        }
    }
}
