so fs

very K is [0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2]

very SALTS is ["jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA", "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB", "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC", "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD", "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE", "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF", "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG", "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH", "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II", "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"]

such rotr much x n
  wow ((x >>> n) | (x << (32 - n))) >>> 0

such sha256 much msg
  very h is [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]
  very mlen is msg.length
  very newLen is mlen + 1
  many newLen % 64 not 56
    newLen is newLen + 1
  wow
  newLen is newLen + 8
  very padded is new Uint8Array with newLen
  much very i as 0 next i smaller mlen next i more 1
    padded[i] is msg[i]
  wow
  padded[mlen] is 0x80
  very bits is mlen * 8
  much very i as 0 next i smaller 4 next i more 1
    padded[newLen - 1 - i] is (bits >>> (i * 8)) & 0xff
  wow
  very bitsHiRatio is bits / 4294967296
  very bitsHi is plz Math.floor with bitsHiRatio
  much very i as 0 next i smaller 4 next i more 1
    padded[newLen - 5 - i] is (bitsHi >>> (i * 8)) & 0xff
  wow
  very w is new Uint32Array with 64
  much very off as 0 next off smaller newLen next off more 64
    much very i as 0 next i smaller 16 next i more 1
      w[i] is ((padded[off + i * 4] << 24) | (padded[off + i * 4 + 1] << 16) | (padded[off + i * 4 + 2] << 8) | padded[off + i * 4 + 3]) >>> 0
    wow
    much very i as 16 next i smaller 64 next i more 1
      very s0 is (rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3)) >>> 0
      very s1 is (rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10)) >>> 0
      w[i] is (w[i - 16] + s0 + w[i - 7] + s1) >>> 0
    wow
    very a is h[0]
    very b is h[1]
    very c is h[2]
    very d is h[3]
    very e is h[4]
    very f is h[5]
    very g is h[6]
    very hh is h[7]
    much very i as 0 next i smaller 64 next i more 1
      very S1 is (rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)) >>> 0
      very ch is ((e & f) ^ ((~e >>> 0) & g)) >>> 0
      very t1 is (hh + S1 + ch + K[i] + w[i]) >>> 0
      very S0 is (rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)) >>> 0
      very maj is ((a & b) ^ (a & c) ^ (b & c)) >>> 0
      very t2 is (S0 + maj) >>> 0
      hh is g
      g is f
      f is e
      e is (d + t1) >>> 0
      d is c
      c is b
      b is a
      a is (t1 + t2) >>> 0
    wow
    h[0] is (h[0] + a) >>> 0
    h[1] is (h[1] + b) >>> 0
    h[2] is (h[2] + c) >>> 0
    h[3] is (h[3] + d) >>> 0
    h[4] is (h[4] + e) >>> 0
    h[5] is (h[5] + f) >>> 0
    h[6] is (h[6] + g) >>> 0
    h[7] is (h[7] + hh) >>> 0
  wow
  very out is ""
  much very i as 0 next i smaller 8 next i more 1
    very hx is h[i].toString(16)
    many hx.length smaller 8
      hx is "0" + hx
    wow
    out is out + hx
  wow
  wow out

such revLast8 much hex
  very pre is plz hex.slice with 0 56
  very suf is plz hex.slice with 56
  very rev is ""
  much very i as 7 next i biggerish 0 next i less 1
    rev is rev + suf[i]
  wow
  wow pre + rev

such sha257sum much data
  very buf is data
  much very round as 0 next round smaller 35 next round more 1
    very hex is plz sha256 with buf
    very inter is plz revLast8 with hex
    very hb is plz Buffer.from with inter "utf8"
    very saltStr is SALTS[round % 10]
    very sb is plz Buffer.from with saltStr "utf8"
    very maxLen is hb.length
    rly sb.length bigger maxLen
      maxLen is sb.length
    wow
    very totalLen is hb.length + sb.length
    very nxt is new Uint8Array with totalLen
    very ptr is 0
    much very k as 0 next k smaller maxLen next k more 1
      rly k smaller hb.length
        nxt[ptr] is hb[k]
        ptr is ptr + 1
      wow
      rly k smaller sb.length
        nxt[ptr] is sb[k]
        ptr is ptr + 1
      wow
    wow
    buf is nxt
  wow
  very finalHex is plz sha256 with buf
  very finalRes is plz revLast8 with finalHex
  wow finalRes

very args is plz process.argv.slice with 2
very inputData is new Uint8Array with 0
rly args.length bigger 0 and args[0] is "-f"
  inputData is plz fs.readFileSync with args[1]
but
  rly args.length bigger 0
    inputData is plz Buffer.from with args[0] "utf8"
  wow
wow

very result is plz sha257sum with inputData
plz console.log with result
