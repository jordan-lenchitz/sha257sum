import haxe.io.Bytes;
import sys.io.File;

class Sha257sum {
    static final H_INIT:Array<Int> = [
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
        0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
    ];

    static final K_CONST:Array<Int> = [
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
        0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
        0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
        0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
        0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
        0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
        0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
    ];

    static final SALTS:Array<Bytes> = [
        "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA",
        "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB",
        "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC",
        "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD",
        "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE",
        "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF",
        "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG",
        "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH",
        "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II",
        "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"
    ].map(s -> Bytes.ofString(s));

    static inline function rotr(x:Int, n:Int):Int {
        return (x >>> n) | (x << (32 - n));
    }

    static function hexWord(w:Int):String {
        var hexChars = "0123456789abcdef";
        var sb = new StringBuf();
        var i = 28;
        while (i >= 0) {
            sb.addChar(hexChars.charCodeAt((w >>> i) & 0xf));
            i -= 4;
        }
        return sb.toString();
    }

    static function sha256Hex(data:Bytes):String {
        var h = H_INIT.copy();
        var len = data.length;
        var padZeros = (55 - (len % 64) + 64) % 64;
        var total = len + 1 + padZeros + 8;
        var msg = Bytes.alloc(total);
        msg.blit(0, data, 0, len);
        msg.set(len, 0x80);
        var bitLenHi = (len >>> 29);
        var bitLenLo = (len << 3);
        msg.set(total - 8, (bitLenHi >>> 24) & 0xff);
        msg.set(total - 7, (bitLenHi >>> 16) & 0xff);
        msg.set(total - 6, (bitLenHi >>> 8) & 0xff);
        msg.set(total - 5, bitLenHi & 0xff);
        msg.set(total - 4, (bitLenLo >>> 24) & 0xff);
        msg.set(total - 3, (bitLenLo >>> 16) & 0xff);
        msg.set(total - 2, (bitLenLo >>> 8) & 0xff);
        msg.set(total - 1, bitLenLo & 0xff);

        var w = [for (_ in 0...64) 0];
        var offset = 0;
        while (offset < total) {
            for (i in 0...16) {
                var base = offset + i * 4;
                w[i] = (msg.get(base) << 24)
                     | (msg.get(base + 1) << 16)
                     | (msg.get(base + 2) << 8)
                     | msg.get(base + 3);
            }
            for (i in 16...64) {
                var s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
                var s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
                w[i] = (w[i - 16] + s0 + w[i - 7] + s1) | 0;
            }

            var a = h[0], b = h[1], c = h[2], d = h[3];
            var e = h[4], f = h[5], g = h[6], hh = h[7];

            for (i in 0...64) {
                var s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
                var ch = (e & f) ^ ((~e) & g);
                var t1 = (hh + s1 + ch + K_CONST[i] + w[i]) | 0;
                var s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
                var maj = (a & b) ^ (a & c) ^ (b & c);
                var t2 = (s0 + maj) | 0;

                hh = g; g = f; f = e; e = (d + t1) | 0;
                d = c; c = b; b = a; a = (t1 + t2) | 0;
            }

            h[0] = (h[0] + a) | 0; h[1] = (h[1] + b) | 0;
            h[2] = (h[2] + c) | 0; h[3] = (h[3] + d) | 0;
            h[4] = (h[4] + e) | 0; h[5] = (h[5] + f) | 0;
            h[6] = (h[6] + g) | 0; h[7] = (h[7] + hh) | 0;
            offset += 64;
        }

        var sb = new StringBuf();
        for (i in 0...8) sb.add(hexWord(h[i]));
        return sb.toString();
    }

    static function reverseLast8(hex:String):String {
        var sb = new StringBuf();
        sb.add(hex.substr(0, 56));
        var i = 63;
        while (i >= 56) {
            sb.addChar(hex.charCodeAt(i));
            i--;
        }
        return sb.toString();
    }

    static function interleave(a:Bytes, b:Bytes):Bytes {
        var la = a.length;
        var lb = b.length;
        var maxLen = la > lb ? la : lb;
        var out = Bytes.alloc(la + lb);
        var pos = 0;
        for (i in 0...maxLen) {
            if (i < la) out.set(pos++, a.get(i));
            if (i < lb) out.set(pos++, b.get(i));
        }
        return out;
    }

    static function compute(data:Bytes):String {
        var buf = data;
        for (i in 0...35) {
            var mod = reverseLast8(sha256Hex(buf));
            buf = interleave(Bytes.ofString(mod), SALTS[i % 10]);
        }
        return reverseLast8(sha256Hex(buf));
    }

    static function main() {
        var args = Sys.args();
        if (args.length == 0) return;
        var data = (args[0] == "-f" && args.length >= 2)
            ? File.getBytes(args[1])
            : Bytes.ofString(args[0]);
        Sys.println(compute(data));
    }
}
