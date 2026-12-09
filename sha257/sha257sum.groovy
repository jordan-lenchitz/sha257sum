import java.nio.file.Files
import java.nio.file.Paths
import java.nio.charset.StandardCharsets

int[] H_INIT = [
    0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
    0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
] as int[]

int[] K_CONST = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
] as int[]

byte[][] SALTS = [
    'jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA',
    'jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB',
    'jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC',
    'jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD',
    'jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE',
    'jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF',
    'jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG',
    'jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH',
    'jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II',
    'jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ'
].collect { it.getBytes(StandardCharsets.US_ASCII) } as byte[][]

int rotr(int x, int n) {
    return (x >>> n) | (x << (32 - n))
}

String sha256Hex(byte[] data, int[] hInit, int[] kConst) {
    int[] h = hInit.clone()
    int len = data.length
    long bitLen = (long) len * 8L
    int padZeros = (55 - (len % 64) + 64) % 64
    int total = len + 1 + padZeros + 8
    byte[] msg = new byte[total]
    System.arraycopy(data, 0, msg, 0, len)
    msg[len] = (byte) 0x80
    for (int i = 0; i < 8; i++) {
        msg[total - 8 + i] = (byte) ((bitLen >>> (56 - i * 8)) & 0xffL)
    }

    int[] w = new int[64]
    for (int offset = 0; offset < total; offset += 64) {
        for (int i = 0; i < 16; i++) {
            int base = offset + i * 4
            w[i] = ((msg[base] & 0xff) << 24) |
                   ((msg[base + 1] & 0xff) << 16) |
                   ((msg[base + 2] & 0xff) << 8) |
                   (msg[base + 3] & 0xff)
        }
        for (int i = 16; i < 64; i++) {
            int s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3)
            int s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10)
            w[i] = w[i - 16] + s0 + w[i - 7] + s1
        }

        int a = h[0], b = h[1], c = h[2], d = h[3]
        int e = h[4], f = h[5], g = h[6], hh = h[7]

        for (int i = 0; i < 64; i++) {
            int s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)
            int ch = (e & f) ^ ((~e) & g)
            int t1 = hh + s1 + ch + kConst[i] + w[i]
            int s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)
            int maj = (a & b) ^ (a & c) ^ (b & c)
            int t2 = s0 + maj

            hh = g; g = f; f = e; e = d + t1
            d = c; c = b; b = a; a = t1 + t2
        }

        h[0] += a; h[1] += b; h[2] += c; h[3] += d
        h[4] += e; h[5] += f; h[6] += g; h[7] += hh
    }

    StringBuilder sb = new StringBuilder(64)
    for (int i = 0; i < 8; i++) {
        sb.append(String.format('%08x', h[i]))
    }
    return sb.toString()
}

byte[] interleave(byte[] a, byte[] b) {
    byte[] out = new byte[a.length + b.length]
    int maxLen = Math.max(a.length, b.length)
    int pos = 0
    for (int i = 0; i < maxLen; i++) {
        if (i < a.length) out[pos++] = a[i]
        if (i < b.length) out[pos++] = b[i]
    }
    return out
}

if (args.length == 0) {
    return
}

byte[] buf = (args[0] == '-f' && args.length >= 2)
    ? Files.readAllBytes(Paths.get(args[1]))
    : args[0].getBytes(StandardCharsets.UTF_8)

for (int i = 0; i < 35; i++) {
    String hex = sha256Hex(buf, H_INIT, K_CONST)
    String mod = hex.substring(0, 56) + hex.substring(56, 64).reverse()
    buf = interleave(mod.getBytes(StandardCharsets.US_ASCII), SALTS[i % 10])
}

String finalHex = sha256Hex(buf, H_INIT, K_CONST)
println(finalHex.substring(0, 56) + finalHex.substring(56, 64).reverse())
