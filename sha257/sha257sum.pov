// Pure POV-Ray 3.7 SDL implementation of sha257sum.
// Renders a 1x1 black pixel while computing all 35 rounds of SHA-257 in scene macros.
#version 3.7;

#include "_pov_in.inc"

#declare P2 = array[33] {
  1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192, 16384, 32768,
  65536, 131072, 262144, 524288, 1048576, 2097152, 4194304, 8388608,
  16777216, 33554432, 67108864, 134217728, 268435456, 536870912,
  1073741824, 2147483648, 4294967296
};

#declare XOR4 = array[16][16] {
  { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9,10,11,12,13,14,15},
  { 1, 0, 3, 2, 5, 4, 7, 6, 9, 8,11,10,13,12,15,14},
  { 2, 3, 0, 1, 6, 7, 4, 5,10,11, 8, 9,14,15,12,13},
  { 3, 2, 1, 0, 7, 6, 5, 4,11,10, 9, 8,15,14,13,12},
  { 4, 5, 6, 7, 0, 1, 2, 3,12,13,14,15, 8, 9,10,11},
  { 5, 4, 7, 6, 1, 0, 3, 2,13,12,15,14, 9, 8,11,10},
  { 6, 7, 4, 5, 2, 3, 0, 1,14,15,12,13,10,11, 8, 9},
  { 7, 6, 5, 4, 3, 2, 1, 0,15,14,13,12,11,10, 9, 8},
  { 8, 9,10,11,12,13,14,15, 0, 1, 2, 3, 4, 5, 6, 7},
  { 9, 8,11,10,13,12,15,14, 1, 0, 3, 2, 5, 4, 7, 6},
  {10,11, 8, 9,14,15,12,13, 2, 3, 0, 1, 6, 7, 4, 5},
  {11,10, 9, 8,15,14,13,12, 3, 2, 1, 0, 7, 6, 5, 4},
  {12,13,14,15, 8, 9,10,11, 4, 5, 6, 7, 0, 1, 2, 3},
  {13,12,15,14, 9, 8,11,10, 5, 4, 7, 6, 1, 0, 3, 2},
  {14,15,12,13,10,11, 8, 9, 6, 7, 4, 5, 2, 3, 0, 1},
  {15,14,13,12,11,10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0}
};

#declare AND4 = array[16][16] {
  {0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0},
  {0,1,0,1,0,1,0,1,0,1,0,1,0,1,0,1},
  {0,0,2,2,0,0,2,2,0,0,2,2,0,0,2,2},
  {0,1,2,3,0,1,2,3,0,1,2,3,0,1,2,3},
  {0,0,0,0,4,4,4,4,0,0,0,0,4,4,4,4},
  {0,1,0,1,4,5,4,5,0,1,0,1,4,5,4,5},
  {0,0,2,2,4,4,6,6,0,0,2,2,4,4,6,6},
  {0,1,2,3,4,5,6,7,0,1,2,3,4,5,6,7},
  {0,0,0,0,0,0,0,0,8,8,8,8,8,8,8,8},
  {0,1,0,1,0,1,0,1,8,9,8,9,8,9,8,9},
  {0,0,2,2,0,0,2,2,8,8,10,10,8,8,10,10},
  {0,1,2,3,0,1,2,3,8,9,10,11,8,9,10,11},
  {0,0,0,0,4,4,4,4,8,8,8,8,12,12,12,12},
  {0,1,0,1,4,5,4,5,8,9,8,9,12,13,12,13},
  {0,0,2,2,4,4,6,6,8,8,10,10,12,12,14,14},
  {0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15}
};

#declare SHA_K = array[64] {
  1116352408, 1899447441, 3049323471, 3921009573,  961987163, 1508970993, 2453635748, 2870763221,
  3624381080,  310598401,  607225278, 1426881987, 1925078388, 2162078206, 2614888103, 3248222580,
  3835390401, 4022224774,  264347078,  604807628,  770255983, 1249150122, 1555081692, 1996064986,
  2554220882, 2821834349, 2952996808, 3210313671, 3336571891, 3584528711,  113926993,  338241895,
   666307205,  773529912, 1294757372, 1396182291, 1695183700, 1986661051, 2177026350, 2456956037,
  2730485921, 2820302411, 3259730800, 3345764771, 3516065817, 3600352804, 4094571909,  275423344,
   430227734,  506948616,  659060556,  883997877,  958139571, 1322822218, 1537002063, 1747873779,
  1955562222, 2024104815, 2227730452, 2361852424, 2428436474, 2756734187, 3204031479, 3329325298
};

#declare SALTS = array[10] {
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
};

#declare HEX_CHARS = "0123456789abcdef";

#macro U32Mod(X)
  mod(X, 4294967296)
#end

#macro U32Shr(X, N)
  floor(X / P2[N])
#end

#macro U32Rotr(X, N)
  (floor(X / P2[N]) + mod(X, P2[N]) * P2[32 - N])
#end

#macro U32Xor(A, B)
  ( XOR4[mod(A, 16)][mod(B, 16)]
  + XOR4[mod(floor(A / 16), 16)][mod(floor(B / 16), 16)] * 16
  + XOR4[mod(floor(A / 256), 16)][mod(floor(B / 256), 16)] * 256
  + XOR4[mod(floor(A / 4096), 16)][mod(floor(B / 4096), 16)] * 4096
  + XOR4[mod(floor(A / 65536), 16)][mod(floor(B / 65536), 16)] * 65536
  + XOR4[mod(floor(A / 1048576), 16)][mod(floor(B / 1048576), 16)] * 1048576
  + XOR4[mod(floor(A / 16777216), 16)][mod(floor(B / 16777216), 16)] * 16777216
  + XOR4[mod(floor(A / 268435456), 16)][mod(floor(B / 268435456), 16)] * 268435456 )
#end

#macro U32And(A, B)
  ( AND4[mod(A, 16)][mod(B, 16)]
  + AND4[mod(floor(A / 16), 16)][mod(floor(B / 16), 16)] * 16
  + AND4[mod(floor(A / 256), 16)][mod(floor(B / 256), 16)] * 256
  + AND4[mod(floor(A / 4096), 16)][mod(floor(B / 4096), 16)] * 4096
  + AND4[mod(floor(A / 65536), 16)][mod(floor(B / 65536), 16)] * 65536
  + AND4[mod(floor(A / 1048576), 16)][mod(floor(B / 1048576), 16)] * 1048576
  + AND4[mod(floor(A / 16777216), 16)][mod(floor(B / 16777216), 16)] * 16777216
  + AND4[mod(floor(A / 268435456), 16)][mod(floor(B / 268435456), 16)] * 268435456 )
#end

#macro U32Hex(X)
  #local _s = "";
  #local _i = 7;
  #while (_i >= 0)
    #local _nib = mod(floor(X / P2[_i * 4]), 16);
    #local _s = concat(_s, substr(HEX_CHARS, _nib + 1, 1));
    #local _i = _i - 1;
  #end
  _s
#end

#macro HexVal(C)
  #local _c = asc(C);
  #if (_c >= 48 & _c <= 57)
    #local _v = _c - 48;
  #else
    #if (_c >= 97 & _c <= 102)
      #local _v = _c - 87;
    #else
      #local _v = _c - 55;
    #end
  #end
  _v
#end

#macro RevLast8(S)
  concat(
    substr(S, 1, 56),
    substr(S, 64, 1), substr(S, 63, 1), substr(S, 62, 1), substr(S, 61, 1),
    substr(S, 60, 1), substr(S, 59, 1), substr(S, 58, 1), substr(S, 57, 1)
  )
#end

#macro Sha256Bytes(Buf, Len)
  #local _nblocks = floor((Len + 9 + 63) / 64);
  #local _total = _nblocks * 64;
  #local _pad = array[_total];
  #local _i = 0;
  #while (_i < _total)
    #local _pad[_i] = 0;
    #local _i = _i + 1;
  #end
  #local _i = 0;
  #while (_i < Len)
    #local _pad[_i] = Buf[_i];
    #local _i = _i + 1;
  #end
  #local _pad[Len] = 128;
  #local _bits = Len * 8;
  #local _pad[_total - 1] = mod(_bits, 256);
  #local _pad[_total - 2] = mod(floor(_bits / 256), 256);
  #local _pad[_total - 3] = mod(floor(_bits / 65536), 256);
  #local _pad[_total - 4] = mod(floor(_bits / 16777216), 256);

  #local _h0 = 1779033703;
  #local _h1 = 3144134277;
  #local _h2 = 1013904242;
  #local _h3 = 2773480762;
  #local _h4 = 1359893119;
  #local _h5 = 2600822924;
  #local _h6 =  528734635;
  #local _h7 = 1541459225;

  #local _w = array[64];
  #local _blk = 0;
  #while (_blk < _nblocks)
    #local _off = _blk * 64;
    #local _i = 0;
    #while (_i < 16)
      #local _w[_i] = _pad[_off + _i*4]*16777216 + _pad[_off + _i*4 + 1]*65536 + _pad[_off + _i*4 + 2]*256 + _pad[_off + _i*4 + 3];
      #local _i = _i + 1;
    #end
    #while (_i < 64)
      #local _w15 = _w[_i - 15];
      #local _s0 = U32Xor(U32Xor(U32Rotr(_w15, 7), U32Rotr(_w15, 18)), U32Shr(_w15, 3));
      #local _w2 = _w[_i - 2];
      #local _s1 = U32Xor(U32Xor(U32Rotr(_w2, 17), U32Rotr(_w2, 19)), U32Shr(_w2, 10));
      #local _w[_i] = U32Mod(_w[_i - 16] + _s0 + _w[_i - 7] + _s1);
      #local _i = _i + 1;
    #end

    #local _a = _h0; #local _b = _h1; #local _c = _h2; #local _d = _h3;
    #local _e = _h4; #local _f = _h5; #local _g = _h6; #local _h = _h7;

    #local _i = 0;
    #while (_i < 64)
      #local _S1 = U32Xor(U32Xor(U32Rotr(_e, 6), U32Rotr(_e, 11)), U32Rotr(_e, 25));
      #local _ch = U32Xor(U32And(_e, _f), U32And(4294967295 - _e, _g));
      #local _t1 = U32Mod(_h + _S1 + _ch + SHA_K[_i] + _w[_i]);
      #local _S0 = U32Xor(U32Xor(U32Rotr(_a, 2), U32Rotr(_a, 13)), U32Rotr(_a, 22));
      #local _maj = U32Xor(U32Xor(U32And(_a, _b), U32And(_a, _c)), U32And(_b, _c));
      #local _t2 = U32Mod(_S0 + _maj);

      #local _h = _g; #local _g = _f; #local _f = _e;
      #local _e = U32Mod(_d + _t1);
      #local _d = _c; #local _c = _b; #local _b = _a;
      #local _a = U32Mod(_t1 + _t2);
      #local _i = _i + 1;
    #end

    #local _h0 = U32Mod(_h0 + _a);
    #local _h1 = U32Mod(_h1 + _b);
    #local _h2 = U32Mod(_h2 + _c);
    #local _h3 = U32Mod(_h3 + _d);
    #local _h4 = U32Mod(_h4 + _e);
    #local _h5 = U32Mod(_h5 + _f);
    #local _h6 = U32Mod(_h6 + _g);
    #local _h7 = U32Mod(_h7 + _h);
    #local _blk = _blk + 1;
  #end

  concat(U32Hex(_h0), U32Hex(_h1), U32Hex(_h2), U32Hex(_h3),
         U32Hex(_h4), U32Hex(_h5), U32Hex(_h6), U32Hex(_h7))
#end

#declare InLen = floor(strlen(INPUT_HEX) / 2);
#declare BufCap = (InLen > 256 ? InLen : 256);
#declare Buf = array[BufCap];
#declare I = 0;
#while (I < InLen)
  #declare Buf[I] = HexVal(substr(INPUT_HEX, I*2 + 1, 1)) * 16 + HexVal(substr(INPUT_HEX, I*2 + 2, 1));
  #declare I = I + 1;
#end

#declare Round = 0;
#while (Round < 35)
  #declare Dig = RevLast8(Sha256Bytes(Buf, InLen));
  #declare Salt = SALTS[mod(Round, 10)];
  #declare SLen = strlen(Salt);
  #declare MLen = (64 > SLen ? 64 : SLen);
  #declare Out = 0;
  #declare K = 0;
  #while (K < MLen)
    #if (K < 64)
      #declare Buf[Out] = asc(substr(Dig, K + 1, 1));
      #declare Out = Out + 1;
    #end
    #if (K < SLen)
      #declare Buf[Out] = asc(substr(Salt, K + 1, 1));
      #declare Out = Out + 1;
    #end
    #declare K = K + 1;
  #end
  #declare InLen = Out;
  #declare Round = Round + 1;
#end

#declare FinalDig = RevLast8(Sha256Bytes(Buf, InLen));
#debug concat(FinalDig, "\n")

camera { location <0, 0, -1> look_at <0, 0, 0> }
