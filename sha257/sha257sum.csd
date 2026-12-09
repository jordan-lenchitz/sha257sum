<CsoundSynthesizer>
<CsOptions>
-n -m0 -d
</CsOptions>
<CsInstruments>
sr = 44100
ksmps = 64
nchnls = 1
0dbfs = 1

; Pure Csound implementation of sha257sum (0 audio output, i-rate hashing).
; Usage:
;   csound -n -m0 -d --omacro:INPUT_HEX=6b6576696e sha257sum.csd

giK[] fillarray \
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, \
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, \
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, \
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, \
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, \
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, \
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, \
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

giP2[] fillarray \
  1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192, 16384, 32768, \
  65536, 131072, 262144, 524288, 1048576, 2097152, 4194304, 8388608, 16777216, \
  33554432, 67108864, 134217728, 268435456, 536870912, 1073741824, 2147483648, 4294967296

opcode u32_mod, i, i
  ix xin
  ir = ix - floor(ix / 4294967296) * 4294967296
  xout ir
endop

opcode u32_rotr, i, ii
  ix, ish xin
  ip = giP2[ish]
  iq = giP2[32 - ish]
  ilo = ix - floor(ix / ip) * ip
  ihi = floor(ix / ip)
  xout ihi + ilo * iq
endop

opcode u32_shr, i, ii
  ix, ish xin
  xout floor(ix / giP2[ish])
endop

opcode u32_xor, i, ii
  ia, ib xin
  ir = 0
  ip = 1
  ik = 0
  while ik < 4 do
    iba = int(ia) & 255
    ibb = int(ib) & 255
    ir += (iba # ibb) * ip
    ia = floor(ia / 256)
    ib = floor(ib / 256)
    ip *= 256
    ik += 1
  od
  xout ir
endop

opcode u32_and, i, ii
  ia, ib xin
  ir = 0
  ip = 1
  ik = 0
  while ik < 4 do
    iba = int(ia) & 255
    ibb = int(ib) & 255
    ir += (iba & ibb) * ip
    ia = floor(ia / 256)
    ib = floor(ib / 256)
    ip *= 256
    ik += 1
  od
  xout ir
endop

opcode hex_val, i, i
  ic xin
  if ic >= 48 && ic <= 57 then
    ir = ic - 48
  elseif ic >= 97 && ic <= 102 then
    ir = ic - 87
  else
    ir = ic - 55
  endif
  xout ir
endop

opcode sha256_bytes, S, i[]i
  iBuf[], iLen xin

  iH0 = 0x6a09e667
  iH1 = 0xbb67ae85
  iH2 = 0x3c6ef372
  iH3 = 0xa54ff53a
  iH4 = 0x510e527f
  iH5 = 0x9b05688c
  iH6 = 0x1f83d9ab
  iH7 = 0x5be0cd19

  iPadLen = ((iLen + 9 + 63) / 64)
  iNumBlocks = floor(iPadLen)
  iTotalBytes = iNumBlocks * 64
  iPad[] init iTotalBytes

  ii = 0
  while ii < iLen do
    iPad[ii] = iBuf[ii]
    ii += 1
  od
  iPad[iLen] = 128

  iBitLen = iLen * 8
  iPad[iTotalBytes - 1] = iBitLen % 256
  iPad[iTotalBytes - 2] = floor(iBitLen / 256) % 256
  iPad[iTotalBytes - 3] = floor(iBitLen / 65536) % 256
  iPad[iTotalBytes - 4] = floor(iBitLen / 16777216) % 256

  iW[] init 64
  iBlk = 0
  while iBlk < iNumBlocks do
    iOff = iBlk * 64
    ii = 0
    while ii < 16 do
      iW[ii] = iPad[iOff + ii*4] * 16777216 + iPad[iOff + ii*4 + 1] * 65536 + iPad[iOff + ii*4 + 2] * 256 + iPad[iOff + ii*4 + 3]
      ii += 1
    od
    while ii < 64 do
      iW15 = iW[ii - 15]
      iS0 = u32_xor(u32_xor(u32_rotr(iW15, 7), u32_rotr(iW15, 18)), u32_shr(iW15, 3))
      iW2 = iW[ii - 2]
      iS1 = u32_xor(u32_xor(u32_rotr(iW2, 17), u32_rotr(iW2, 19)), u32_shr(iW2, 10))
      iW[ii] = u32_mod(iW[ii - 16] + iS0 + iW[ii - 7] + iS1)
      ii += 1
    od

    ia = iH0
    ib = iH1
    ic = iH2
    id = iH3
    ie = iH4
    if_ = iH5
    ig = iH6
    ih = iH7

    ii = 0
    while ii < 64 do
      iSig1 = u32_xor(u32_xor(u32_rotr(ie, 6), u32_rotr(ie, 11)), u32_rotr(ie, 25))
      iNotE = 4294967295 - ie
      iCh = u32_xor(u32_and(ie, if_), u32_and(iNotE, ig))
      iT1 = u32_mod(ih + iSig1 + iCh + giK[ii] + iW[ii])

      iSig0 = u32_xor(u32_xor(u32_rotr(ia, 2), u32_rotr(ia, 13)), u32_rotr(ia, 22))
      iMaj = u32_xor(u32_xor(u32_and(ia, ib), u32_and(ia, ic)), u32_and(ib, ic))
      iT2 = u32_mod(iSig0 + iMaj)

      ih = ig
      ig = if_
      if_ = ie
      ie = u32_mod(id + iT1)
      id = ic
      ic = ib
      ib = ia
      ia = u32_mod(iT1 + iT2)
      ii += 1
    od

    iH0 = u32_mod(iH0 + ia)
    iH1 = u32_mod(iH1 + ib)
    iH2 = u32_mod(iH2 + ic)
    iH3 = u32_mod(iH3 + id)
    iH4 = u32_mod(iH4 + ie)
    iH5 = u32_mod(iH5 + if_)
    iH6 = u32_mod(iH6 + ig)
    iH7 = u32_mod(iH7 + ih)
    iBlk += 1
  od

  Sres sprintf "%04x%04x%04x%04x%04x%04x%04x%04x%04x%04x%04x%04x%04x%04x%04x%04x", \
    floor(iH0 / 65536), iH0 % 65536, floor(iH1 / 65536), iH1 % 65536, \
    floor(iH2 / 65536), iH2 % 65536, floor(iH3 / 65536), iH3 % 65536, \
    floor(iH4 / 65536), iH4 % 65536, floor(iH5 / 65536), iH5 % 65536, \
    floor(iH6 / 65536), iH6 % 65536, floor(iH7 / 65536), iH7 % 65536
  xout Sres
endop

opcode rev_last8, S, S
  Sin xin
  Spref strsub Sin, 0, 56
  Srev = ""
  ii = 63
  while ii >= 56 do
    Sch strsub Sin, ii, ii + 1
    Srev strcat Srev, Sch
    ii -= 1
  od
  Sout strcat Spref, Srev
  xout Sout
endop

instr 1
  Ssalts[] fillarray \
    "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA", \
    "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB", \
    "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC", \
    "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD", \
    "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE", \
    "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF", \
    "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG", \
    "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH", \
    "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II", \
    "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"

  SinHex = "$INPUT_HEX"
  iHexLen strlen SinHex
  iLen = floor(iHexLen / 2)
  iBuf[] init (iLen > 256 ? iLen : 256)
  ii = 0
  while ii < iLen do
    iHi = hex_val(strchar(SinHex, ii * 2))
    iLo = hex_val(strchar(SinHex, ii * 2 + 1))
    iBuf[ii] = iHi * 16 + iLo
    ii += 1
  od

  iRound = 0
  while iRound < 35 do
    Sdig sha256_bytes iBuf, iLen
    Smod rev_last8 Sdig
    Ssalt = Ssalts[iRound % 10]
    iSaltLen strlen Ssalt
    iMax = (64 > iSaltLen ? 64 : iSaltLen)
    iOut = 0
    ik = 0
    while ik < iMax do
      if ik < 64 then
        iBuf[iOut] = strchar(Smod, ik)
        iOut += 1
      endif
      if ik < iSaltLen then
        iBuf[iOut] = strchar(Ssalt, ik)
        iOut += 1
      endif
      ik += 1
    od
    iLen = iOut
    iRound += 1
  od

  Sfinal sha256_bytes iBuf, iLen
  Sout rev_last8 Sfinal
  prints "%s\n", Sout
  turnoff
endin

</CsInstruments>
<CsScore>
i 1 0 0.01
e
</CsScore>
</CsoundSynthesizer>
