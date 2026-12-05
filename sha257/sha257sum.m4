divert(-1)
dnl Pure GNU m4 implementation of sha257sum (no syscmd/esyscmd).
dnl
dnl Usage:
dnl   m4 -DINPUT_HEX=<hex> sha257sum.m4
dnl   m4 -DINPUT=<ascii>   sha257sum.m4
dnl   m4 -DFILE=<path>     sha257sum.m4

dnl ============================================================
dnl 32-bit unsigned hex formatting and SHA-256 bitwise helpers
dnl GNU m4 eval() uses 32-bit signed two's complement arithmetic.
dnl ============================================================

define(`S_HEX32', `eval((($1) >> 16) & 0xffff, 16, 4)`'eval(($1) & 0xffff, 16, 4)')

define(`S_ROTR', `(((($1) >> ($2)) & ($3)) | (($1) << (32 - ($2))))')
define(`S_SHR3', `((($1) >> 3) & 0x1fffffff)')
define(`S_SHR10', `((($1) >> 10) & 0x003fffff)')

define(`S_SIG0', `(S_ROTR($1, 2, 0x3fffffff) ^ S_ROTR($1, 13, 0x0007ffff) ^ S_ROTR($1, 22, 0x000003ff))')
define(`S_SIG1', `(S_ROTR($1, 6, 0x03ffffff) ^ S_ROTR($1, 11, 0x001fffff) ^ S_ROTR($1, 25, 0x0000007f))')
define(`S_LSIG0', `(S_ROTR($1, 7, 0x01ffffff) ^ S_ROTR($1, 18, 0x00003fff) ^ S_SHR3($1))')
define(`S_LSIG1', `(S_ROTR($1, 17, 0x00007fff) ^ S_ROTR($1, 19, 0x00001fff) ^ S_SHR10($1))')
define(`S_CH', `((($1) & ($2)) ^ ((~($1)) & ($3)))')
define(`S_MAJ', `((($1) & ($2)) ^ (($1) & ($3)) ^ (($2) & ($3)))')

dnl ============================================================
dnl SHA-256 round constants K[0..63]
dnl ============================================================

define(`K_0', `0x428a2f98')define(`K_1', `0x71374491')define(`K_2', `0xb5c0fbcf')define(`K_3', `0xe9b5dba5')
define(`K_4', `0x3956c25b')define(`K_5', `0x59f111f1')define(`K_6', `0x923f82a4')define(`K_7', `0xab1c5ed5')
define(`K_8', `0xd807aa98')define(`K_9', `0x12835b01')define(`K_10', `0x243185be')define(`K_11', `0x550c7dc3')
define(`K_12', `0x72be5d74')define(`K_13', `0x80deb1fe')define(`K_14', `0x9bdc06a7')define(`K_15', `0xc19bf174')
define(`K_16', `0xe49b69c1')define(`K_17', `0xefbe4786')define(`K_18', `0x0fc19dc6')define(`K_19', `0x240ca1cc')
define(`K_20', `0x2de92c6f')define(`K_21', `0x4a7484aa')define(`K_22', `0x5cb0a9dc')define(`K_23', `0x76f988da')
define(`K_24', `0x983e5152')define(`K_25', `0xa831c66d')define(`K_26', `0xb00327c8')define(`K_27', `0xbf597fc7')
define(`K_28', `0xc6e00bf3')define(`K_29', `0xd5a79147')define(`K_30', `0x06ca6351')define(`K_31', `0x14292967')
define(`K_32', `0x27b70a85')define(`K_33', `0x2e1b2138')define(`K_34', `0x4d2c6dfc')define(`K_35', `0x53380d13')
define(`K_36', `0x650a7354')define(`K_37', `0x766a0abb')define(`K_38', `0x81c2c92e')define(`K_39', `0x92722c85')
define(`K_40', `0xa2bfe8a1')define(`K_41', `0xa81a664b')define(`K_42', `0xc24b8b70')define(`K_43', `0xc76c51a3')
define(`K_44', `0xd192e819')define(`K_45', `0xd6990624')define(`K_46', `0xf40e3585')define(`K_47', `0x106aa070')
define(`K_48', `0x19a4c116')define(`K_49', `0x1e376c08')define(`K_50', `0x2748774c')define(`K_51', `0x34b0bcb5')
define(`K_52', `0x391c0cb3')define(`K_53', `0x4ed8aa4a')define(`K_54', `0x5b9cca4f')define(`K_55', `0x682e6ff3')
define(`K_56', `0x748f82ee')define(`K_57', `0x78a5636f')define(`K_58', `0x84c87814')define(`K_59', `0x8cc70208')
define(`K_60', `0x90befffa')define(`K_61', `0xa4506ceb')define(`K_62', `0xbef9a3f7')define(`K_63', `0xc67178f2')

define(`S_ZEROS_128', `00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000')

dnl ============================================================
dnl SHA-256 implementation operating on hex-encoded byte strings
dnl ============================================================

define(`S_LOAD_W', `ifelse($3, 16, `',
  `define(`W_'$3, eval(`0x'substr(`$1', eval($2 + $3 * 8), 8)))S_LOAD_W(`$1', $2, eval($3 + 1))')')

define(`S_EXPAND_W', `ifelse($1, 64, `',
  `define(`W_'$1, eval(S_LSIG1(indir(`W_'eval($1 - 2))) + indir(`W_'eval($1 - 7)) + S_LSIG0(indir(`W_'eval($1 - 15))) + indir(`W_'eval($1 - 16))))S_EXPAND_W(eval($1 + 1))')')

define(`S_COMPRESS_ROUND', `ifelse($1, 64,
  `define(`H_0', eval(H_0 + ($2)))define(`H_1', eval(H_1 + ($3)))define(`H_2', eval(H_2 + ($4)))define(`H_3', eval(H_3 + ($5)))define(`H_4', eval(H_4 + ($6)))define(`H_5', eval(H_5 + ($7)))define(`H_6', eval(H_6 + ($8)))define(`H_7', eval(H_7 + ($9)))',
  `S_COMPRESS_STEP($1, $2, $3, $4, $5, $6, $7, $8, $9, eval(($9) + S_SIG1($6) + S_CH($6, $7, $8) + indir(`K_'$1) + indir(`W_'$1)), eval(S_SIG0($2) + S_MAJ($2, $3, $4)))')')

define(`S_COMPRESS_STEP', `S_COMPRESS_ROUND(eval($1 + 1), eval(($10) + ($11)), $2, $3, $4, eval(($5) + ($10)), $6, $7, $8)')

define(`S_PROCESS_BLOCKS', `ifelse(eval($2 < $3), 1,
  `S_LOAD_W(`$1', $2, 0)S_EXPAND_W(16)S_COMPRESS_ROUND(0, H_0, H_1, H_2, H_3, H_4, H_5, H_6, H_7)S_PROCESS_BLOCKS(`$1', eval($2 + 128), $3)')')

define(`S_SHA256_PADDED', `dnl
define(`H_0', eval(0x6a09e667))dnl
define(`H_1', eval(0xbb67ae85))dnl
define(`H_2', eval(0x3c6ef372))dnl
define(`H_3', eval(0xa54ff53a))dnl
define(`H_4', eval(0x510e527f))dnl
define(`H_5', eval(0x9b05688c))dnl
define(`H_6', eval(0x1f83d9ab))dnl
define(`H_7', eval(0x5be0cd19))dnl
S_PROCESS_BLOCKS(`$1', 0, len(`$1'))dnl
S_HEX32(H_0)`'S_HEX32(H_1)`'S_HEX32(H_2)`'S_HEX32(H_3)`'S_HEX32(H_4)`'S_HEX32(H_5)`'S_HEX32(H_6)`'S_HEX32(H_7)')

define(`S_PAD_AND_HASH', `S_SHA256_PADDED(`$1'80`'substr(S_ZEROS_128, 0, eval(((55 - (($2) % 64) + 64) % 64) * 2))`'S_HEX32(eval((($2) >> 29) & 0x7))`'S_HEX32(eval(($2) << 3)))')

define(`S_SHA256', `S_PAD_AND_HASH(`$1', eval(len(`$1') / 2))')

dnl ============================================================
dnl ASCII character to 2-digit lowercase hex conversion
dnl ============================================================

define(`HX_0', `30')define(`HX_1', `31')define(`HX_2', `32')define(`HX_3', `33')
define(`HX_4', `34')define(`HX_5', `35')define(`HX_6', `36')define(`HX_7', `37')
define(`HX_8', `38')define(`HX_9', `39')
define(`HX_a', `61')define(`HX_b', `62')define(`HX_c', `63')define(`HX_d', `64')
define(`HX_e', `65')define(`HX_f', `66')

define(`S_CHAR_ORD', `ifelse(`$1', `0', 48, `$1', `1', 49, `$1', `2', 50, `$1', `3', 51, `$1', `4', 52, `$1', `5', 53, `$1', `6', 54, `$1', `7', 55, `$1', `8', 56, `$1', `9', 57,
  `$1', `_', 95,
  `$1', `A', 65, `$1', `B', 66, `$1', `C', 67, `$1', `D', 68, `$1', `E', 69, `$1', `F', 70, `$1', `G', 71, `$1', `H', 72, `$1', `I', 73, `$1', `J', 74, `$1', `K', 75, `$1', `L', 76, `$1', `M', 77,
  `$1', `N', 78, `$1', `O', 79, `$1', `P', 80, `$1', `Q', 81, `$1', `R', 82, `$1', `S', 83, `$1', `T', 84, `$1', `U', 85, `$1', `V', 86, `$1', `W', 87, `$1', `X', 88, `$1', `Y', 89, `$1', `Z', 90,
  `$1', `a', 97, `$1', `b', 98, `$1', `c', 99, `$1', `d', 100, `$1', `e', 101, `$1', `f', 102, `$1', `g', 103, `$1', `h', 104, `$1', `i', 105, `$1', `j', 106, `$1', `k', 107, `$1', `l', 108, `$1', `m', 109,
  `$1', `n', 110, `$1', `o', 111, `$1', `p', 112, `$1', `q', 113, `$1', `r', 114, `$1', `s', 115, `$1', `t', 116, `$1', `u', 117, `$1', `v', 118, `$1', `w', 119, `$1', `x', 120, `$1', `y', 121, `$1', `z', 122,
  `$1', ` ', 32, `$1', `!', 33, `$1', `"', 34, `$1', `#', 35, `$1', `$', 36, `$1', `%', 37, `$1', `&', 38, `$1', `*', 42, `$1', `+', 43, `$1', `-', 45, `$1', `.', 46, `$1', `/', 47,
  `$1', `:', 58, `$1', `;', 59, `$1', `<', 60, `$1', `=', 61, `$1', `>', 62, `$1', `?', 63, `$1', `@', 64, `$1', `[', 91, `$1', `\', 92, `$1', `]', 93, `$1', `^', 94, `$1', `{', 123, `$1', `|', 124, `$1', `}', 125, `$1', `~', 126,
  `$1', `
', 10, 0)')

define(`S_STR_TO_HEX_LOOP', `ifelse($2, $3, `',
  `eval(S_CHAR_ORD(substr(`$1', $2, 1)), 16, 2)`'S_STR_TO_HEX_LOOP(`$1', eval($2 + 1), $3)')')
define(`S_STR_TO_HEX', `S_STR_TO_HEX_LOOP(`$1', 0, len(`$1'))')

dnl ============================================================
dnl The 10 salts (converted once to hex at startup)
dnl ============================================================

define(`SALT_0', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA'))
define(`SALT_1', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB'))
define(`SALT_2', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC'))
define(`SALT_3', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD'))
define(`SALT_4', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE'))
define(`SALT_5', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF'))
define(`SALT_6', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG'))
define(`SALT_7', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH'))
define(`SALT_8', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II'))
define(`SALT_9', S_STR_TO_HEX(`jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ'))

dnl ============================================================
dnl sha257sum core: reverse last 8 chars, interleave, 35 rounds
dnl ============================================================

define(`S_REV8', `substr(`$1', 0, 56)`'substr(`$1', 63, 1)`'substr(`$1', 62, 1)`'substr(`$1', 61, 1)`'substr(`$1', 60, 1)`'substr(`$1', 59, 1)`'substr(`$1', 58, 1)`'substr(`$1', 57, 1)`'substr(`$1', 56, 1)')

define(`S_INTERLEAVE_LOOP', `ifelse($3, 64,
  `substr(`$2', 128)',
  `indir(`HX_'substr(`$1', $3, 1))`'substr(`$2', eval($3 * 2), 2)`'S_INTERLEAVE_LOOP(`$1', `$2', eval($3 + 1))')')

define(`S_INTERLEAVE', `S_INTERLEAVE_LOOP(`$1', `$2', 0)')

define(`S_ROUNDS', `ifelse($1, 35,
  `S_REV8(S_SHA256(`$2'))',
  `S_ROUNDS(eval($1 + 1), S_INTERLEAVE(S_REV8(S_SHA256(`$2')), indir(`SALT_'eval($1 % 10))))')')

dnl ============================================================
dnl Resolve input and run sha257sum
dnl ============================================================

define(`S_INITIAL_HEX', `ifdef(`INPUT_HEX', `INPUT_HEX',
  `ifdef(`INPUT', `S_STR_TO_HEX(defn(`INPUT'))',
    `ifdef(`FILE', `S_STR_TO_HEX(include(defn(`FILE')))', `')')')')

define(`S_RESULT', S_ROUNDS(0, S_INITIAL_HEX))

divert(0)dnl
S_RESULT
