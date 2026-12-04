" sha257sum.vim — SHA-257 implementation in Vimscript
" Usage: vim --clean -Es -S sha257sum.vim -- <string> | -f <file>

let s:MASK32 = 0xffffffff

let s:POW2 = [
      \ 1, 2, 4, 8, 16, 32, 64, 128,
      \ 256, 512, 1024, 2048, 4096, 8192, 16384, 32768,
      \ 65536, 131072, 262144, 524288, 1048576, 2097152, 4194304, 8388608,
      \ 16777216, 33554432, 67108864, 134217728, 268435456, 536870912, 1073741824, 2147483648
      \ ]

let s:K = [
      \ 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
      \ 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
      \ 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
      \ 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
      \ 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
      \ 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
      \ 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
      \ 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
      \ ]

let s:SALTS = [
      \ 'jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA',
      \ 'jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB',
      \ 'jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC',
      \ 'jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD',
      \ 'jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE',
      \ 'jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF',
      \ 'jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG',
      \ 'jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH',
      \ 'jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II',
      \ 'jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ'
      \ ]

function! s:Rotr(x, n) abort
  return or(a:x / s:POW2[a:n], and(a:x * s:POW2[32 - a:n], s:MASK32))
endfunction

function! s:StrToBytes(str) abort
  let l:bytes = []
  for l:cp in str2list(a:str, 1)
    if l:cp < 0x80
      call add(l:bytes, l:cp)
    elseif l:cp < 0x800
      call add(l:bytes, or(0xc0, l:cp / 64))
      call add(l:bytes, or(0x80, and(l:cp, 0x3f)))
    elseif l:cp < 0x10000
      call add(l:bytes, or(0xe0, l:cp / 4096))
      call add(l:bytes, or(0x80, and(l:cp / 64, 0x3f)))
      call add(l:bytes, or(0x80, and(l:cp, 0x3f)))
    else
      call add(l:bytes, or(0xf0, l:cp / 262144))
      call add(l:bytes, or(0x80, and(l:cp / 4096, 0x3f)))
      call add(l:bytes, or(0x80, and(l:cp / 64, 0x3f)))
      call add(l:bytes, or(0x80, and(l:cp, 0x3f)))
    endif
  endfor
  return l:bytes
endfunction

function! s:Sha256(bytes) abort
  let l:h = [
        \ 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
        \ 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
        \ ]
  let l:len = len(a:bytes)
  let l:padded = copy(a:bytes)
  call add(l:padded, 0x80)
  while (len(l:padded) % 64) != 56
    call add(l:padded, 0)
  endwhile
  let l:bits = l:len * 8
  let l:hi = l:bits / 4294967296
  let l:lo = and(l:bits, s:MASK32)
  call add(l:padded, and(l:hi / 16777216, 0xff))
  call add(l:padded, and(l:hi / 65536, 0xff))
  call add(l:padded, and(l:hi / 256, 0xff))
  call add(l:padded, and(l:hi, 0xff))
  call add(l:padded, and(l:lo / 16777216, 0xff))
  call add(l:padded, and(l:lo / 65536, 0xff))
  call add(l:padded, and(l:lo / 256, 0xff))
  call add(l:padded, and(l:lo, 0xff))

  let l:total = len(l:padded)
  let l:off = 0
  while l:off < l:total
    let l:w = repeat([0], 64)
    let l:i = 0
    while l:i < 16
      let l:b = l:off + l:i * 4
      let l:w[l:i] = l:padded[l:b] * 16777216
            \ + l:padded[l:b + 1] * 65536
            \ + l:padded[l:b + 2] * 256
            \ + l:padded[l:b + 3]
      let l:i += 1
    endwhile
    while l:i < 64
      let l:w15 = l:w[l:i - 15]
      let l:w2 = l:w[l:i - 2]
      let l:s0 = xor(xor(s:Rotr(l:w15, 7), s:Rotr(l:w15, 18)), l:w15 / 8)
      let l:s1 = xor(xor(s:Rotr(l:w2, 17), s:Rotr(l:w2, 19)), l:w2 / 1024)
      let l:w[l:i] = and(l:w[l:i - 16] + l:s0 + l:w[l:i - 7] + l:s1, s:MASK32)
      let l:i += 1
    endwhile

    let [l:a, l:b, l:c, l:d, l:e, l:f, l:g, l:hh] = l:h
    let l:i = 0
    while l:i < 64
      let l:S1 = xor(xor(s:Rotr(l:e, 6), s:Rotr(l:e, 11)), s:Rotr(l:e, 25))
      let l:ch = xor(and(l:e, l:f), and(and(invert(l:e), s:MASK32), l:g))
      let l:t1 = and(l:hh + l:S1 + l:ch + s:K[l:i] + l:w[l:i], s:MASK32)
      let l:S0 = xor(xor(s:Rotr(l:a, 2), s:Rotr(l:a, 13)), s:Rotr(l:a, 22))
      let l:maj = xor(xor(and(l:a, l:b), and(l:a, l:c)), and(l:b, l:c))
      let l:t2 = and(l:S0 + l:maj, s:MASK32)

      let l:hh = l:g
      let l:g = l:f
      let l:f = l:e
      let l:e = and(l:d + l:t1, s:MASK32)
      let l:d = l:c
      let l:c = l:b
      let l:b = l:a
      let l:a = and(l:t1 + l:t2, s:MASK32)
      let l:i += 1
    endwhile

    let l:h[0] = and(l:h[0] + l:a, s:MASK32)
    let l:h[1] = and(l:h[1] + l:b, s:MASK32)
    let l:h[2] = and(l:h[2] + l:c, s:MASK32)
    let l:h[3] = and(l:h[3] + l:d, s:MASK32)
    let l:h[4] = and(l:h[4] + l:e, s:MASK32)
    let l:h[5] = and(l:h[5] + l:f, s:MASK32)
    let l:h[6] = and(l:h[6] + l:g, s:MASK32)
    let l:h[7] = and(l:h[7] + l:hh, s:MASK32)
    let l:off += 64
  endwhile

  let l:out = ''
  for l:v in l:h
    let l:out .= printf('%08x', l:v)
  endfor
  return l:out
endfunction

function! s:ReverseSuffix(s) abort
  let l:n = len(a:s)
  let l:prefix = strpart(a:s, 0, l:n - 8)
  let l:rev = ''
  let l:i = l:n - 1
  while l:i >= l:n - 8
    let l:rev .= a:s[l:i]
    let l:i -= 1
  endwhile
  return l:prefix . l:rev
endfunction

function! s:Interleave(a, b) abort
  let l:la = len(a:a)
  let l:lb = len(a:b)
  let l:m = l:la > l:lb ? l:la : l:lb
  let l:out = []
  let l:k = 0
  while l:k < l:m
    if l:k < l:la
      call add(l:out, char2nr(a:a[l:k]))
    endif
    if l:k < l:lb
      call add(l:out, char2nr(a:b[l:k]))
    endif
    let l:k += 1
  endwhile
  return l:out
endfunction

function! s:Calculate(bytes) abort
  let l:cur = a:bytes
  let l:r = 0
  while l:r < 35
    let l:h = s:Sha256(l:cur)
    let l:rev = s:ReverseSuffix(l:h)
    let l:cur = s:Interleave(l:rev, s:SALTS[l:r % 10])
    let l:r += 1
  endwhile
  return s:ReverseSuffix(s:Sha256(l:cur))
endfunction

function! s:Main() abort
  let l:args = argv()
  if len(l:args) < 1
    echoerr 'Usage: vim --clean -Es -S sha257sum.vim -- <string> | -f <file>'
    cquit 1
  endif
  if l:args[0] ==# '-f'
    if len(l:args) < 2
      echoerr 'Usage: vim --clean -Es -S sha257sum.vim -- -f <file>'
      cquit 1
    endif
    let l:blob = readblob(l:args[1])
    let l:bytes = []
    let l:i = 0
    while l:i < len(l:blob)
      call add(l:bytes, l:blob[l:i])
      let l:i += 1
    endwhile
  else
    let l:bytes = s:StrToBytes(l:args[0])
  endif
  let l:res = s:Calculate(l:bytes)
  call setline(1, l:res)
  %print
  qall!
endfunction

call s:Main()
