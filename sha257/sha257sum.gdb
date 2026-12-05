# sha257sum in pure GDB command scripting (no python, no shell)
#
# Usage:
#   String: gdb -batch -nx -ex "set \$in_hex = \"$(printf '%s' 'kevin' | od -An -tx1 | tr -d ' \n')\"" -x sha257sum.gdb
#   File:   gdb -batch -nx -ex "set \$in_hex = \"$(od -An -tx1 kevin | tr -d ' \n')\"" -x sha257sum.gdb

set pagination off

set $v_K = { \
  (unsigned int)0x428a2f98, (unsigned int)0x71374491, (unsigned int)0xb5c0fbcf, (unsigned int)0xe9b5dba5, \
  (unsigned int)0x3956c25b, (unsigned int)0x59f111f1, (unsigned int)0x923f82a4, (unsigned int)0xab1c5ed5, \
  (unsigned int)0xd807aa98, (unsigned int)0x12835b01, (unsigned int)0x243185be, (unsigned int)0x550c7dc3, \
  (unsigned int)0x72be5d74, (unsigned int)0x80deb1fe, (unsigned int)0x9bdc06a7, (unsigned int)0xc19bf174, \
  (unsigned int)0xe49b69c1, (unsigned int)0xefbe4786, (unsigned int)0x0fc19dc6, (unsigned int)0x240ca1cc, \
  (unsigned int)0x2de92c6f, (unsigned int)0x4a7484aa, (unsigned int)0x5cb0a9dc, (unsigned int)0x76f988da, \
  (unsigned int)0x983e5152, (unsigned int)0xa831c66d, (unsigned int)0xb00327c8, (unsigned int)0xbf597fc7, \
  (unsigned int)0xc6e00bf3, (unsigned int)0xd5a79147, (unsigned int)0x06ca6351, (unsigned int)0x14292967, \
  (unsigned int)0x27b70a85, (unsigned int)0x2e1b2138, (unsigned int)0x4d2c6dfc, (unsigned int)0x53380d13, \
  (unsigned int)0x650a7354, (unsigned int)0x766a0abb, (unsigned int)0x81c2c92e, (unsigned int)0x92722c85, \
  (unsigned int)0xa2bfe8a1, (unsigned int)0xa81a664b, (unsigned int)0xc24b8b70, (unsigned int)0xc76c51a3, \
  (unsigned int)0xd192e819, (unsigned int)0xd6990624, (unsigned int)0xf40e3585, (unsigned int)0x106aa070, \
  (unsigned int)0x19a4c116, (unsigned int)0x1e376c08, (unsigned int)0x2748774c, (unsigned int)0x34b0bcb5, \
  (unsigned int)0x391c0cb3, (unsigned int)0x4ed8aa4a, (unsigned int)0x5b9cca4f, (unsigned int)0x682e6ff3, \
  (unsigned int)0x748f82ee, (unsigned int)0x78a5636f, (unsigned int)0x84c87814, (unsigned int)0x8cc70208, \
  (unsigned int)0x90befffa, (unsigned int)0xa4506ceb, (unsigned int)0xbef9a3f7, (unsigned int)0xc67178f2 \
}

set $v_W = { \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0 \
}

set $v_prev_h = { \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0, \
  (unsigned int)0, (unsigned int)0, (unsigned int)0, (unsigned int)0 \
}

set $v_hexchars = "0123456789abcdef"

define sha256_init
  set $v_h0 = (unsigned int)0x6a09e667
  set $v_h1 = (unsigned int)0xbb67ae85
  set $v_h2 = (unsigned int)0x3c6ef372
  set $v_h3 = (unsigned int)0xa54ff53a
  set $v_h4 = (unsigned int)0x510e527f
  set $v_h5 = (unsigned int)0x9b05688c
  set $v_h6 = (unsigned int)0x1f83d9ab
  set $v_h7 = (unsigned int)0x5be0cd19
  set $v_blk_pos = 0
  set $v_msg_len = (unsigned long long)0
end

define sha256_compress
  set $v_wi = 16
  while $v_wi < 64
    set $v_w15 = $v_W[$v_wi - 15]
    set $v_s0 = (($v_w15 >> 7) | ($v_w15 << 25)) ^ (($v_w15 >> 18) | ($v_w15 << 14)) ^ ($v_w15 >> 3)
    set $v_w2 = $v_W[$v_wi - 2]
    set $v_s1 = (($v_w2 >> 17) | ($v_w2 << 15)) ^ (($v_w2 >> 19) | ($v_w2 << 13)) ^ ($v_w2 >> 10)
    set $v_W[$v_wi] = $v_W[$v_wi - 16] + $v_s0 + $v_W[$v_wi - 7] + $v_s1
    set $v_wi = $v_wi + 1
  end

  set $v_a = $v_h0
  set $v_b = $v_h1
  set $v_c = $v_h2
  set $v_d = $v_h3
  set $v_e = $v_h4
  set $v_f = $v_h5
  set $v_g = $v_h6
  set $v_h = $v_h7

  set $v_ci = 0
  while $v_ci < 64
    set $v_S1 = (($v_e >> 6) | ($v_e << 26)) ^ (($v_e >> 11) | ($v_e << 21)) ^ (($v_e >> 25) | ($v_e << 7))
    set $v_ch = ($v_e & $v_f) ^ ((~$v_e) & $v_g)
    set $v_temp1 = $v_h + $v_S1 + $v_ch + $v_K[$v_ci] + $v_W[$v_ci]
    set $v_S0 = (($v_a >> 2) | ($v_a << 30)) ^ (($v_a >> 13) | ($v_a << 19)) ^ (($v_a >> 22) | ($v_a << 10))
    set $v_maj = ($v_a & $v_b) ^ ($v_a & $v_c) ^ ($v_b & $v_c)
    set $v_temp2 = $v_S0 + $v_maj

    set $v_h = $v_g
    set $v_g = $v_f
    set $v_f = $v_e
    set $v_e = $v_d + $v_temp1
    set $v_d = $v_c
    set $v_c = $v_b
    set $v_b = $v_a
    set $v_a = $v_temp1 + $v_temp2
    set $v_ci = $v_ci + 1
  end

  set $v_h0 = $v_h0 + $v_a
  set $v_h1 = $v_h1 + $v_b
  set $v_h2 = $v_h2 + $v_c
  set $v_h3 = $v_h3 + $v_d
  set $v_h4 = $v_h4 + $v_e
  set $v_h5 = $v_h5 + $v_f
  set $v_h6 = $v_h6 + $v_g
  set $v_h7 = $v_h7 + $v_h
end

define sha256_push_byte
  set $v_widx = $v_blk_pos >> 2
  set $v_boff = $v_blk_pos & 3
  if $v_boff == 0
    set $v_W[$v_widx] = ((unsigned int)$v_bv) << 24
  else
    set $v_W[$v_widx] = $v_W[$v_widx] | (((unsigned int)$v_bv) << ((3 - $v_boff) << 3))
  end
  set $v_blk_pos = $v_blk_pos + 1
  set $v_msg_len = $v_msg_len + 1
  if $v_blk_pos == 64
    sha256_compress
    set $v_blk_pos = 0
  end
end

define sha256_final
  set $v_bit_len = $v_msg_len * (unsigned long long)8
  set $v_bit_hi = (unsigned int)($v_bit_len >> 32)
  set $v_bit_lo = (unsigned int)($v_bit_len & 0xffffffff)

  set $v_widx = $v_blk_pos >> 2
  set $v_boff = $v_blk_pos & 3
  if $v_boff == 0
    set $v_W[$v_widx] = (unsigned int)0x80000000
  else
    set $v_W[$v_widx] = $v_W[$v_widx] | ((unsigned int)0x80 << ((3 - $v_boff) << 3))
  end
  set $v_blk_pos = $v_blk_pos + 1
  if $v_blk_pos == 64
    sha256_compress
    set $v_blk_pos = 0
  end

  if $v_blk_pos > 56
    while $v_blk_pos < 64
      set $v_widx = $v_blk_pos >> 2
      set $v_boff = $v_blk_pos & 3
      if $v_boff == 0
        set $v_W[$v_widx] = (unsigned int)0
      end
      set $v_blk_pos = $v_blk_pos + 1
    end
    sha256_compress
    set $v_blk_pos = 0
  end

  while $v_blk_pos < 56
    set $v_widx = $v_blk_pos >> 2
    set $v_boff = $v_blk_pos & 3
    if $v_boff == 0
      set $v_W[$v_widx] = (unsigned int)0
    end
    set $v_blk_pos = $v_blk_pos + 1
  end

  set $v_W[14] = $v_bit_hi
  set $v_W[15] = $v_bit_lo
  sha256_compress
end

# Step 1: Hash initial input from $in_hex
sha256_init
set $v_hex_len = sizeof($in_hex) - 1
set $v_p = 0
while $v_p + 1 < $v_hex_len
  set $v_c1 = (unsigned int)(unsigned char)$in_hex[$v_p]
  set $v_c2 = (unsigned int)(unsigned char)$in_hex[$v_p + 1]
  set $v_n1 = 0
  if $v_c1 >= 48 && $v_c1 <= 57
    set $v_n1 = $v_c1 - 48
  end
  if $v_c1 >= 97 && $v_c1 <= 102
    set $v_n1 = $v_c1 - 87
  end
  if $v_c1 >= 65 && $v_c1 <= 70
    set $v_n1 = $v_c1 - 55
  end
  set $v_n2 = 0
  if $v_c2 >= 48 && $v_c2 <= 57
    set $v_n2 = $v_c2 - 48
  end
  if $v_c2 >= 97 && $v_c2 <= 102
    set $v_n2 = $v_c2 - 87
  end
  if $v_c2 >= 65 && $v_c2 <= 70
    set $v_n2 = $v_c2 - 55
  end
  set $v_bv = ($v_n1 << 4) | $v_n2
  sha256_push_byte
  set $v_p = $v_p + 2
end
sha256_final

# Step 2: 35 rounds of (reverse last 8 hex chars, interleave with salt, SHA-256)
set $v_round = 0
while $v_round < 35
  set $v_h7_rev = (($v_h7 & 0x0000000f) << 28) | (($v_h7 & 0x000000f0) << 20) | (($v_h7 & 0x00000f00) << 12) | (($v_h7 & 0x0000f000) << 4) | (($v_h7 & 0x000f0000) >> 4) | (($v_h7 & 0x00f00000) >> 12) | (($v_h7 & 0x0f000000) >> 20) | (($v_h7 & 0xf0000000) >> 28)
  set $v_prev_h[0] = $v_h0
  set $v_prev_h[1] = $v_h1
  set $v_prev_h[2] = $v_h2
  set $v_prev_h[3] = $v_h3
  set $v_prev_h[4] = $v_h4
  set $v_prev_h[5] = $v_h5
  set $v_prev_h[6] = $v_h6
  set $v_prev_h[7] = $v_h7_rev

  set $v_sidx = $v_round % 10
  if $v_sidx == 0
    set $v_salt = "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA"
  end
  if $v_sidx == 1
    set $v_salt = "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB"
  end
  if $v_sidx == 2
    set $v_salt = "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC"
  end
  if $v_sidx == 3
    set $v_salt = "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD"
  end
  if $v_sidx == 4
    set $v_salt = "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE"
  end
  if $v_sidx == 5
    set $v_salt = "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF"
  end
  if $v_sidx == 6
    set $v_salt = "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG"
  end
  if $v_sidx == 7
    set $v_salt = "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH"
  end
  if $v_sidx == 8
    set $v_salt = "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II"
  end
  if $v_sidx == 9
    set $v_salt = "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"
  end

  set $v_salt_len = sizeof($v_salt) - 1
  set $v_max_len = $v_salt_len
  if 64 > $v_max_len
    set $v_max_len = 64
  end

  sha256_init
  set $v_k = 0
  while $v_k < $v_max_len
    if $v_k < 64
      set $v_word = $v_prev_h[$v_k >> 3]
      set $v_nib = ($v_word >> ((7 - ($v_k & 7)) << 2)) & 0xf
      set $v_bv = (unsigned int)(unsigned char)$v_hexchars[$v_nib]
      sha256_push_byte
    end
    if $v_k < $v_salt_len
      set $v_bv = (unsigned int)(unsigned char)$v_salt[$v_k]
      sha256_push_byte
    end
    set $v_k = $v_k + 1
  end
  sha256_final

  set $v_round = $v_round + 1
end

# Step 4: Reverse last 8 hex chars of final SHA-256 and print
set $v_h7_rev = (($v_h7 & 0x0000000f) << 28) | (($v_h7 & 0x000000f0) << 20) | (($v_h7 & 0x00000f00) << 12) | (($v_h7 & 0x0000f000) << 4) | (($v_h7 & 0x000f0000) >> 4) | (($v_h7 & 0x00f00000) >> 12) | (($v_h7 & 0x0f000000) >> 20) | (($v_h7 & 0xf0000000) >> 28)
printf "%08x%08x%08x%08x%08x%08x%08x%08x\n", $v_h0, $v_h1, $v_h2, $v_h3, $v_h4, $v_h5, $v_h6, $v_h7_rev
