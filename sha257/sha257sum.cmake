# Pure CMake implementation of sha257sum (no string(SHA256) and no execute_process)
# Usage:
#   cmake -DINPUT="kevin" -P sha257sum.cmake
#   cmake -DFILE="kevin" -P sha257sum.cmake

# SHA-256 round constants K[0..63]
set(_K_LIST
    0x428a2f98 0x71374491 0xb5c0fbcf 0xe9b5dba5 0x3956c25b 0x59f111f1 0x923f82a4 0xab1c5ed5
    0xd807aa98 0x12835b01 0x243185be 0x550c7dc3 0x72be5d74 0x80deb1fe 0x9bdc06a7 0xc19bf174
    0xe49b69c1 0xefbe4786 0x0fc19dc6 0x240ca1cc 0x2de92c6f 0x4a7484aa 0x5cb0a9dc 0x76f988da
    0x983e5152 0xa831c66d 0xb00327c8 0xbf597fc7 0xc6e00bf3 0xd5a79147 0x06ca6351 0x14292967
    0x27b70a85 0x2e1b2138 0x4d2c6dfc 0x53380d13 0x650a7354 0x766a0abb 0x81c2c92e 0x92722c85
    0xa2bfe8a1 0xa81a664b 0xc24b8b70 0xc76c51a3 0xd192e819 0xd6990624 0xf40e3585 0x106aa070
    0x19a4c116 0x1e376c08 0x2748774c 0x34b0bcb5 0x391c0cb3 0x4ed8aa4a 0x5b9cca4f 0x682e6ff3
    0x748f82ee 0x78a5636f 0x84c87814 0x8cc70208 0x90befffa 0xa4506ceb 0xbef9a3f7 0xc67178f2
)
set(_idx 0)
foreach(_kv IN LISTS _K_LIST)
    math(EXPR K_${_idx} "${_kv}")
    math(EXPR _idx "${_idx} + 1")
endforeach()

# 10 salts (0-indexed)
set(SALT_0 "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA")
set(SALT_1 "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB")
set(SALT_2 "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC")
set(SALT_3 "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD")
set(SALT_4 "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE")
set(SALT_5 "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF")
set(SALT_6 "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG")
set(SALT_7 "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH")
set(SALT_8 "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II")
set(SALT_9 "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ")

set(ZEROS_128 "00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000")

# Convert a 32-bit unsigned integer to an 8-character lowercase hex string
macro(to_hex8 val out_var)
    math(EXPR _h "${val}" OUTPUT_FORMAT HEXADECIMAL)
    string(SUBSTRING "${_h}" 2 -1 _h)
    string(LENGTH "${_h}" _l)
    math(EXPR _p "8 - ${_l}")
    string(SUBSTRING "00000000" 0 ${_p} _z)
    set(${out_var} "${_z}${_h}")
endmacro()

# Manual SHA-256 over hex-encoded byte string
function(sha256_hex hex_data out_var)
    string(LENGTH "${hex_data}" hex_len)
    math(EXPR byte_len "${hex_len} / 2")
    math(EXPR bit_len "${byte_len} * 8")

    # Padding: append 0x80, then 0x00 bytes until length == 56 (mod 64), then 64-bit big-endian bit length
    math(EXPR pad_bytes "(56 - ((${byte_len} + 1) % 64) + 64) % 64")
    math(EXPR pad_hex_len "${pad_bytes} * 2")
    string(SUBSTRING "${ZEROS_128}" 0 ${pad_hex_len} pad_zeros)

    math(EXPR bit_hi "(${bit_len} >> 32) & 0xffffffff")
    math(EXPR bit_lo "${bit_len} & 0xffffffff")
    to_hex8(${bit_hi} hi_hex)
    to_hex8(${bit_lo} lo_hex)

    set(padded "${hex_data}80${pad_zeros}${hi_hex}${lo_hex}")
    string(LENGTH "${padded}" padded_len)
    math(EXPR num_blocks "${padded_len} / 128")
    math(EXPR last_block "${num_blocks} - 1")

    # Initial hash values
    math(EXPR H0 "0x6a09e667")
    math(EXPR H1 "0xbb67ae85")
    math(EXPR H2 "0x3c6ef372")
    math(EXPR H3 "0xa54ff53a")
    math(EXPR H4 "0x510e527f")
    math(EXPR H5 "0x9b05688c")
    math(EXPR H6 "0x1f83d9ab")
    math(EXPR H7 "0x5be0cd19")

    foreach(blk RANGE 0 ${last_block})
        math(EXPR blk_off "${blk} * 128")

        # Parse 16 big-endian 32-bit words
        foreach(i RANGE 0 15)
            math(EXPR off "${blk_off} + ${i} * 8")
            string(SUBSTRING "${padded}" ${off} 8 w_hex)
            math(EXPR W_${i} "0x${w_hex}")
        endforeach()

        # Extend message schedule W[16..63]
        foreach(i RANGE 16 63)
            math(EXPR i15 "${i} - 15")
            math(EXPR i2 "${i} - 2")
            math(EXPR i16 "${i} - 16")
            math(EXPR i7 "${i} - 7")
            set(x "${W_${i15}}")
            set(y "${W_${i2}}")
            math(EXPR s0 "((${x} >> 7) ^ (${x} << 25) ^ (${x} >> 18) ^ (${x} << 14) ^ (${x} >> 3)) & 0xffffffff")
            math(EXPR s1 "((${y} >> 17) ^ (${y} << 15) ^ (${y} >> 19) ^ (${y} << 13) ^ (${y} >> 10)) & 0xffffffff")
            math(EXPR W_${i} "(${W_${i16}} + ${s0} + ${W_${i7}} + ${s1}) & 0xffffffff")
        endforeach()

        # Compression
        set(a ${H0})
        set(b ${H1})
        set(c ${H2})
        set(d ${H3})
        set(e ${H4})
        set(f ${H5})
        set(g ${H6})
        set(h ${H7})

        foreach(i RANGE 0 63)
            math(EXPR t1 "(${h} + (((${e} >> 6) ^ (${e} << 26) ^ (${e} >> 11) ^ (${e} << 21) ^ (${e} >> 25) ^ (${e} << 7)) & 0xffffffff) + (${g} ^ (${e} & (${f} ^ ${g}))) + ${K_${i}} + ${W_${i}}) & 0xffffffff")
            math(EXPR t2 "((((${a} >> 2) ^ (${a} << 30) ^ (${a} >> 13) ^ (${a} << 19) ^ (${a} >> 22) ^ (${a} << 10)) & 0xffffffff) + ((${a} & ${b}) ^ (${a} & ${c}) ^ (${b} & ${c}))) & 0xffffffff")
            set(h ${g})
            set(g ${f})
            set(f ${e})
            math(EXPR e "(${d} + ${t1}) & 0xffffffff")
            set(d ${c})
            set(c ${b})
            set(b ${a})
            math(EXPR a "(${t1} + ${t2}) & 0xffffffff")
        endforeach()

        math(EXPR H0 "(${H0} + ${a}) & 0xffffffff")
        math(EXPR H1 "(${H1} + ${b}) & 0xffffffff")
        math(EXPR H2 "(${H2} + ${c}) & 0xffffffff")
        math(EXPR H3 "(${H3} + ${d}) & 0xffffffff")
        math(EXPR H4 "(${H4} + ${e}) & 0xffffffff")
        math(EXPR H5 "(${H5} + ${f}) & 0xffffffff")
        math(EXPR H6 "(${H6} + ${g}) & 0xffffffff")
        math(EXPR H7 "(${H7} + ${h}) & 0xffffffff")
    endforeach()

    to_hex8(${H0} h0s)
    to_hex8(${H1} h1s)
    to_hex8(${H2} h2s)
    to_hex8(${H3} h3s)
    to_hex8(${H4} h4s)
    to_hex8(${H5} h5s)
    to_hex8(${H6} h6s)
    to_hex8(${H7} h7s)

    set(${out_var} "${h0s}${h1s}${h2s}${h3s}${h4s}${h5s}${h6s}${h7s}" PARENT_SCOPE)
endfunction()

# Reverse the last 8 characters of a 64-character hex string
function(rev_tail8 hx out_var)
    string(SUBSTRING "${hx}" 0 56 res)
    foreach(pos RANGE 63 56 -1)
        string(SUBSTRING "${hx}" ${pos} 1 ch)
        string(APPEND res "${ch}")
    endforeach()
    set(${out_var} "${res}" PARENT_SCOPE)
endfunction()

# Read input from -DFILE=... or -DINPUT=...
if(DEFINED FILE)
    file(READ "${FILE}" HEX_DATA HEX)
elseif(DEFINED INPUT)
    string(HEX "${INPUT}" HEX_DATA)
else()
    message(FATAL_ERROR "Usage: cmake -DINPUT=<str> -P sha257sum.cmake OR cmake -DFILE=<path> -P sha257sum.cmake")
endif()

# 35 rounds of SHA-256 + reverse last 8 + interleave with salt
foreach(round RANGE 0 34)
    sha256_hex("${HEX_DATA}" hx)
    rev_tail8("${hx}" inter)

    math(EXPR sidx "${round} % 10")
    set(salt "${SALT_${sidx}}")
    string(LENGTH "${salt}" slen)
    if(slen GREATER 64)
        set(max_len ${slen})
    else()
        set(max_len 64)
    endif()
    math(EXPR last_k "${max_len} - 1")

    set(buf "")
    foreach(k RANGE 0 ${last_k})
        if(k LESS 64)
            string(SUBSTRING "${inter}" ${k} 1 c1)
            string(APPEND buf "${c1}")
        endif()
        if(k LESS slen)
            string(SUBSTRING "${salt}" ${k} 1 c2)
            string(APPEND buf "${c2}")
        endif()
    endforeach()

    string(HEX "${buf}" HEX_DATA)
endforeach()

# Final SHA-256 + reverse last 8
sha256_hex("${HEX_DATA}" final_hx)
rev_tail8("${final_hx}" RESULT)

message("${RESULT}")
