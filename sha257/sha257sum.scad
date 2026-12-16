// sha257sum in OpenSCAD
// Usage:
//   openscad -o /dev/null --export-format echo -D 'input_str="kevin"' sha257sum.scad
//   openscad -o /dev/null --export-format echo -D 'input_hex="6b6576696e"' sha257sum.scad

input_str = "";
input_hex = undef;

MOD32 = 4294967296;
POW2 = [for (i = [0:31]) pow(2, i)];
HEX_CHARS = "0123456789abcdef";

function to_bits(x) = [for (i = [0:31]) floor(x / POW2[i]) % 2];
function to_int(v) = v * POW2;

function rotr(v, n) = [for (i = [0:31]) v[(i + n) % 32]];
function shr(v, n)  = [for (i = [0:31]) i + n < 32 ? v[i + n] : 0];
function xor3(a, b, c) = [for (i = [0:31]) (a[i] + b[i] + c[i]) % 2];
function ch(e, f, g)   = [for (i = [0:31]) e[i] == 1 ? f[i] : g[i]];
function maj(a, b, c)  = [for (i = [0:31]) (a[i] + b[i] + c[i]) >= 2 ? 1 : 0];

function add2(a, b) = to_bits((to_int(a) + to_int(b)) % MOD32);
function add4(a, b, c, d) = to_bits((to_int(a) + to_int(b) + to_int(c) + to_int(d)) % MOD32);
function add5(a, b, c, d, e) = to_bits((to_int(a) + to_int(b) + to_int(c) + to_int(d) + to_int(e)) % MOD32);

K_INTS = [
  1116352408, 1899447441, 3049323471, 3921009573,  961987163, 1508970993, 2453635748, 2870763221,
  3624381080,  310598401,  607225278, 1426881987, 1925078388, 2162078206, 2614888103, 3248222580,
  3835390401, 4022224774,  264347078,  604807628,  770255983, 1249150122, 1555081692, 1996064986,
  2554220882, 2821834349, 2952996808, 3210313671, 3336571891, 3584528711,  113926993,  338241895,
   666307205,  773529912, 1294757372, 1396182291, 1695183700, 1986661051, 2177026350, 2456956037,
  2730485921, 2820302411, 3259730800, 3345764771, 3516065817, 3600352804, 4094571909,  275423344,
   430227734,  506948616,  659060556,  883997877,  958139571, 1322822218, 1537002063, 1747873779,
  1955562222, 2024104815, 2227730452, 2361852424, 2428436474, 2756734187, 3204031479, 3329325298
];
K_BITS = [for (k = K_INTS) to_bits(k)];

H_INIT = [
  to_bits(1779033703), to_bits(3144134277), to_bits(1013904242), to_bits(2773480762),
  to_bits(1359893119), to_bits(2600822924), to_bits(528734635),  to_bits(1541459225)
];

SALTS = [
  [for (c = "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA") ord(c)],
  [for (c = "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB") ord(c)],
  [for (c = "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC") ord(c)],
  [for (c = "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD") ord(c)],
  [for (c = "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE") ord(c)],
  [for (c = "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF") ord(c)],
  [for (c = "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG") ord(c)],
  [for (c = "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH") ord(c)],
  [for (c = "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II") ord(c)],
  [for (c = "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ") ord(c)]
];

function expand_w(w, i = 16) =
  i >= 64 ? w :
  let(
    s0 = xor3(rotr(w[i - 15], 7), rotr(w[i - 15], 18), shr(w[i - 15], 3)),
    s1 = xor3(rotr(w[i - 2], 17), rotr(w[i - 2], 19), shr(w[i - 2], 10)),
    wi = add4(w[i - 16], s0, w[i - 7], s1)
  )
  expand_w(concat(w, [wi]), i + 1);

function compress_rounds(st, w, i = 0) =
  i >= 64 ? st :
  let(
    a = st[0], b = st[1], c = st[2], d = st[3],
    e = st[4], f = st[5], g = st[6], h = st[7],
    S1 = xor3(rotr(e, 6), rotr(e, 11), rotr(e, 25)),
    t1 = add5(h, S1, ch(e, f, g), K_BITS[i], w[i]),
    S0 = xor3(rotr(a, 2), rotr(a, 13), rotr(a, 22)),
    t2 = add2(S0, maj(a, b, c))
  )
  compress_rounds([add2(t1, t2), a, b, c, add2(d, t1), e, f, g], w, i + 1);

function process_blocks(buf, h, off = 0) =
  off >= len(buf) ? h :
  let(
    w0 = [for (i = [0:15])
      to_bits(buf[off + i*4]*16777216 + buf[off + i*4 + 1]*65536 + buf[off + i*4 + 2]*256 + buf[off + i*4 + 3])
    ],
    w = expand_w(w0),
    st = compress_rounds(h, w),
    nh = [for (i = [0:7]) add2(h[i], st[i])]
  )
  process_blocks(buf, nh, off + 64);

function pad_msg(bytes) =
  let(
    mlen = len(bytes),
    bits = mlen * 8,
    rem = (mlen + 9) % 64,
    zpad = rem == 0 ? 0 : 64 - rem,
    len_bytes = [for (i = [0:7]) floor(bits / pow(256, 7 - i)) % 256]
  )
  concat(bytes, [128], [for (i = [0:1:zpad-1]) 0], len_bytes);

function word_to_hex_bytes(w) =
  let(val = to_int(w))
  [for (j = [0:7]) ord(HEX_CHARS[floor(val / pow(16, 7 - j)) % 16])];

function sha256_hex_bytes(bytes) =
  let(h = process_blocks(pad_msg(bytes), H_INIT))
  [for (w = h) for (b = word_to_hex_bytes(w)) b];

function reverse_suffix(h) =
  [for (i = [0:63]) i < 56 ? h[i] : h[63 - (i - 56)]];

function interleave(a, b) =
  let(la = len(a), lb = len(b), m = max(la, lb))
  [for (i = [0:m-1]) for (x = concat(i < la ? [a[i]] : [], i < lb ? [b[i]] : [])) x];

function sha257_rounds(cur, r = 0) =
  r >= 35 ? reverse_suffix(sha256_hex_bytes(cur)) :
  let(
    rev = reverse_suffix(sha256_hex_bytes(cur)),
    nxt = interleave(rev, SALTS[r % 10])
  )
  sha257_rounds(nxt, r + 1);

function hex_nibble(c) =
  let(o = ord(c))
  (o >= 48 && o <= 57) ? o - 48 :
  (o >= 97 && o <= 102) ? o - 87 :
  (o >= 65 && o <= 70) ? o - 55 : 0;

function hex_to_bytes(s) =
  len(s) == 0 ? [] :
  [for (i = [0:2:len(s)-2]) hex_nibble(s[i]) * 16 + hex_nibble(s[i + 1])];

function bytes_to_str(bs, i = 0, acc = "") =
  i >= len(bs) ? acc : bytes_to_str(bs, i + 1, str(acc, chr(bs[i])));

msg_bytes = is_undef(input_hex) ? [for (c = input_str) ord(c)] : hex_to_bytes(input_hex);
echo(bytes_to_str(sha257_rounds(msg_bytes)));
