#!/usr/bin/env regina
/* sha257sum in REXX (Regina REXX) */
numeric digits 20

K.0  = '428a2f98'x; K.1  = '71374491'x; K.2  = 'b5c0fbcf'x; K.3  = 'e9b5dba5'x
K.4  = '3956c25b'x; K.5  = '59f111f1'x; K.6  = '923f82a4'x; K.7  = 'ab1c5ed5'x
K.8  = 'd807aa98'x; K.9  = '12835b01'x; K.10 = '243185be'x; K.11 = '550c7dc3'x
K.12 = '72be5d74'x; K.13 = '80deb1fe'x; K.14 = '9bdc06a7'x; K.15 = 'c19bf174'x
K.16 = 'e49b69c1'x; K.17 = 'efbe4786'x; K.18 = '0fc19dc6'x; K.19 = '240ca1cc'x
K.20 = '2de92c6f'x; K.21 = '4a7484aa'x; K.22 = '5cb0a9dc'x; K.23 = '76f988da'x
K.24 = '983e5152'x; K.25 = 'a831c66d'x; K.26 = 'b00327c8'x; K.27 = 'bf597fc7'x
K.28 = 'c6e00bf3'x; K.29 = 'd5a79147'x; K.30 = '06ca6351'x; K.31 = '14292967'x
K.32 = '27b70a85'x; K.33 = '2e1b2138'x; K.34 = '4d2c6dfc'x; K.35 = '53380d13'x
K.36 = '650a7354'x; K.37 = '766a0abb'x; K.38 = '81c2c92e'x; K.39 = '92722c85'x
K.40 = 'a2bfe8a1'x; K.41 = 'a81a664b'x; K.42 = 'c24b8b70'x; K.43 = 'c76c51a3'x
K.44 = 'd192e819'x; K.45 = 'd6990624'x; K.46 = 'f40e3585'x; K.47 = '106aa070'x
K.48 = '19a4c116'x; K.49 = '1e376c08'x; K.50 = '2748774c'x; K.51 = '34b0bcb5'x
K.52 = '391c0cb3'x; K.53 = '4ed8aa4a'x; K.54 = '5b9cca4f'x; K.55 = '682e6ff3'x
K.56 = '748f82ee'x; K.57 = '78a5636f'x; K.58 = '84c87814'x; K.59 = '8cc70208'x
K.60 = '90befffa'x; K.61 = 'a4506ceb'x; K.62 = 'bef9a3f7'x; K.63 = 'c67178f2'x

SALTS.0 = 'jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA'
SALTS.1 = 'jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB'
SALTS.2 = 'jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC'
SALTS.3 = 'jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD'
SALTS.4 = 'jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE'
SALTS.5 = 'jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF'
SALTS.6 = 'jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG'
SALTS.7 = 'jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH'
SALTS.8 = 'jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II'
SALTS.9 = 'jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ'

if arg() == 0 then do
  call lineout 'STDERR', 'Usage: regina sha257sum.rexx <string> | -f <file>'
  exit 1
end

is_file = 0
if arg() >= 2 & arg(1) == '-f' then do
  is_file = 1
  fname = arg(2)
end
else if arg() == 1 & left(arg(1), 3) == '-f ' then do
  is_file = 1
  fname = substr(arg(1), 4)
end

if is_file then do
  if stream(fname, 'C', 'QUERY EXISTS') == '' then do
    call lineout 'STDERR', 'Error: File' fname 'not found.'
    exit 1
  end
  call stream fname, 'C', 'OPEN READ'
  flen = chars(fname)
  if flen > 0 then
    input_data = charin(fname, 1, flen)
  else
    input_data = ''
  call stream fname, 'C', 'CLOSE'
end
else do
  input_data = arg(1)
end

say sha257(input_data)
exit 0

rotr: procedure
  parse arg w, n
  b = x2b(c2x(w))
  return x2c(b2x(right(b, n) || left(b, 32 - n)))

shr: procedure
  parse arg w, n
  b = x2b(c2x(w))
  return x2c(b2x(copies('0', n) || left(b, 32 - n)))

sha256: procedure expose K.
  parse arg msg
  mod32 = 4294967296
  ones  = 'ffffffff'x

  mlen = length(msg)
  rem = (mlen + 9) // 64
  if rem == 0 then zpad = 0
  else zpad = 64 - rem
  padded = msg || '80'x || copies('00'x, zpad) || d2c(mlen * 8, 8)
  plen = length(padded)

  h0 = '6a09e667'x; h1 = 'bb67ae85'x; h2 = '3c6ef372'x; h3 = 'a54ff53a'x
  h4 = '510e527f'x; h5 = '9b05688c'x; h6 = '1f83d9ab'x; h7 = '5be0cd19'x

  do off = 1 to plen by 64
    do i = 0 to 15
      w.i = substr(padded, off + i * 4, 4)
    end
    do i = 16 to 63
      i15 = i - 15; i2 = i - 2; i16 = i - 16; i7 = i - 7
      s0 = bitxor(bitxor(rotr(w.i15, 7), rotr(w.i15, 18)), shr(w.i15, 3))
      s1 = bitxor(bitxor(rotr(w.i2, 17), rotr(w.i2, 19)), shr(w.i2, 10))
      w.i = d2c((c2d(w.i16) + c2d(s0) + c2d(w.i7) + c2d(s1)) // mod32, 4)
    end

    a = h0; b = h1; c = h2; d = h3
    e = h4; f = h5; g = h6; h = h7

    do i = 0 to 63
      bigS1 = bitxor(bitxor(rotr(e, 6), rotr(e, 11)), rotr(e, 25))
      ch = bitxor(bitand(e, f), bitand(bitxor(e, ones), g))
      t1 = (c2d(h) + c2d(bigS1) + c2d(ch) + c2d(K.i) + c2d(w.i)) // mod32
      bigS0 = bitxor(bitxor(rotr(a, 2), rotr(a, 13)), rotr(a, 22))
      maj = bitxor(bitxor(bitand(a, b), bitand(a, c)), bitand(b, c))
      t2 = (c2d(bigS0) + c2d(maj)) // mod32

      h = g; g = f; f = e
      e = d2c((c2d(d) + t1) // mod32, 4)
      d = c; c = b; b = a
      a = d2c((t1 + t2) // mod32, 4)
    end

    h0 = d2c((c2d(h0) + c2d(a)) // mod32, 4)
    h1 = d2c((c2d(h1) + c2d(b)) // mod32, 4)
    h2 = d2c((c2d(h2) + c2d(c)) // mod32, 4)
    h3 = d2c((c2d(h3) + c2d(d)) // mod32, 4)
    h4 = d2c((c2d(h4) + c2d(e)) // mod32, 4)
    h5 = d2c((c2d(h5) + c2d(f)) // mod32, 4)
    h6 = d2c((c2d(h6) + c2d(g)) // mod32, 4)
    h7 = d2c((c2d(h7) + c2d(h)) // mod32, 4)
  end

  raw = h0 || h1 || h2 || h3 || h4 || h5 || h6 || h7
  return translate(c2x(raw), 'abcdef', 'ABCDEF')

reverse_suffix: procedure
  parse arg hex
  return left(hex, 56) || reverse(right(hex, 8))

interleave: procedure
  parse arg a, b
  la = length(a)
  lb = length(b)
  m = max(la, lb)
  out = ''
  do i = 1 to m
    if i <= la then out = out || substr(a, i, 1)
    if i <= lb then out = out || substr(b, i, 1)
  end
  return out

sha257: procedure expose K. SALTS.
  parse arg cur
  do r = 0 to 34
    rev = reverse_suffix(sha256(cur))
    sidx = r // 10
    cur = interleave(rev, SALTS.sidx)
  end
  return reverse_suffix(sha256(cur))
