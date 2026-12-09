# Pure IBM Z (s390x) 64-bit Linux Assembly implementation of sha257sum.
# Big-endian native 32-bit loads + single-instruction RLL rotates + Linux svc 0 syscalls.
# Usage:
#   s390x-linux-gnu-as sha257sum_s390x.s -o sha257sum_s390x.o
#   s390x-linux-gnu-ld sha257sum_s390x.o -o sha257sum_s390x
#   qemu-s390x ./sha257sum_s390x "kevin"
#   qemu-s390x ./sha257sum_s390x -f kevin

.equ SYS_EXIT,  1
.equ SYS_READ,  3
.equ SYS_WRITE, 4
.equ SYS_OPEN,  5
.equ SYS_CLOSE, 6
.equ O_RDONLY,  0

.section .rodata
.balign 4
SHA256_H0:
    .long 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    .long 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19

.balign 4
SHA256_K:
    .long 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    .long 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .long 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    .long 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .long 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    .long 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .long 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    .long 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .long 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    .long 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .long 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    .long 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .long 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    .long 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .long 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    .long 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

.balign 2
HEX_CHARS:
    .ascii "0123456789abcdef"

.balign 2
salt0: .ascii "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA"
.equ salt0_len, . - salt0
.balign 2
salt1: .ascii "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB"
.equ salt1_len, . - salt1
.balign 2
salt2: .ascii "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC"
.equ salt2_len, . - salt2
.balign 2
salt3: .ascii "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD"
.equ salt3_len, . - salt3
.balign 2
salt4: .ascii "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE"
.equ salt4_len, . - salt4
.balign 2
salt5: .ascii "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF"
.equ salt5_len, . - salt5
.balign 2
salt6: .ascii "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG"
.equ salt6_len, . - salt6
.balign 2
salt7: .ascii "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH"
.equ salt7_len, . - salt7
.balign 2
salt8: .ascii "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II"
.equ salt8_len, . - salt8
.balign 2
salt9: .ascii "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"
.equ salt9_len, . - salt9

.balign 8
SALT_PTRS:
    .quad salt0, salt1, salt2, salt3, salt4
    .quad salt5, salt6, salt7, salt8, salt9

.balign 8
SALT_LENS:
    .quad salt0_len, salt1_len, salt2_len, salt3_len, salt4_len
    .quad salt5_len, salt6_len, salt7_len, salt8_len, salt9_len

.balign 2
usage_msg:
    .ascii "Usage: sha257sum_s390x <string> | -f <file>\n"
.equ usage_len, . - usage_msg

.balign 2
open_err_msg:
    .ascii "Error: could not open file\n"
.equ open_err_len, . - open_err_msg

.section .bss
.balign 8
sha_state:     .space 32
sha_total_len: .space 8
sha_buf_len:   .space 8
sha_block:     .space 64
sha_w:         .space 256
hex_buf:       .space 65
inter_buf:     .space 256
io_buf:        .space 4096

.section .text
.globl _start

_start:
    lg    %r6, 0(%r15)          # r6 = argc
    cghi  %r6, 2
    jl    .usage_error

    lg    %r7, 16(%r15)         # r7 = argv[1]

    # Check if argv[1] == "-f"
    llgc  %r2, 0(%r7)
    cghi  %r2, '-'
    jne   .hash_string
    llgc  %r2, 1(%r7)
    cghi  %r2, 'f'
    jne   .hash_string
    llgc  %r2, 2(%r7)
    cghi  %r2, 0
    jne   .hash_string

    # File mode: require argc >= 3
    cghi  %r6, 3
    jl    .usage_error
    lg    %r8, 24(%r15)         # r8 = argv[2] (filename)

    # open(filename, O_RDONLY, 0)
    lghi  %r1, SYS_OPEN
    lgr   %r2, %r8
    lghi  %r3, O_RDONLY
    lghi  %r4, 0
    svc   0
    cghi  %r2, 0
    jl    .open_error
    lgr   %r9, %r2              # r9 = fd

    brasl %r14, sha256_init

.read_loop:
    lghi  %r1, SYS_READ
    lgr   %r2, %r9
    larl  %r3, io_buf
    lghi  %r4, 4096
    svc   0
    cghi  %r2, 0
    jl    .read_error
    je    .read_done

    lgr   %r3, %r2              # len
    larl  %r2, io_buf           # ptr
    brasl %r14, sha256_update
    j     .read_loop

.read_error:
    lghi  %r1, SYS_CLOSE
    lgr   %r2, %r9
    svc   0
    j     .open_error

.read_done:
    lghi  %r1, SYS_CLOSE
    lgr   %r2, %r9
    svc   0
    larl  %r2, hex_buf
    brasl %r14, sha256_final
    j     .run_rounds

.hash_string:
    # strlen(argv[1])
    lghi  %r8, 0
.strlen_loop:
    llgc  %r2, 0(%r8, %r7)
    cghi  %r2, 0
    je    .strlen_done
    aghi  %r8, 1
    j     .strlen_loop
.strlen_done:
    brasl %r14, sha256_init
    lgr   %r2, %r7
    lgr   %r3, %r8
    brasl %r14, sha256_update
    larl  %r2, hex_buf
    brasl %r14, sha256_final

.run_rounds:
    lghi  %r6, 0                # round = 0..34
    lghi  %r7, 0                # salt_idx = 0..9

.round_loop:
    cghi  %r6, 35
    jnl   .rounds_done

    brasl %r14, reverse_suffix

    lgr   %r1, %r7
    sllg  %r1, %r1, 3           # salt_idx * 8
    larl  %r4, SALT_PTRS
    lg    %r2, 0(%r1, %r4)      # salt ptr
    larl  %r4, SALT_LENS
    lg    %r3, 0(%r1, %r4)      # salt len
    brasl %r14, interleave_with_hex
    lgr   %r8, %r2              # interleaved len

    brasl %r14, sha256_init
    larl  %r2, inter_buf
    lgr   %r3, %r8
    brasl %r14, sha256_update
    larl  %r2, hex_buf
    brasl %r14, sha256_final

    aghi  %r6, 1
    aghi  %r7, 1
    cghi  %r7, 10
    jl    .round_loop
    lghi  %r7, 0
    j     .round_loop

.rounds_done:
    brasl %r14, reverse_suffix
    larl  %r3, hex_buf
    lghi  %r2, 10               # '\n'
    stc   %r2, 64(%r3)

    lghi  %r1, SYS_WRITE
    lghi  %r2, 1
    larl  %r3, hex_buf
    lghi  %r4, 65
    svc   0

    lghi  %r1, SYS_EXIT
    lghi  %r2, 0
    svc   0

.usage_error:
    lghi  %r1, SYS_WRITE
    lghi  %r2, 2
    larl  %r3, usage_msg
    lghi  %r4, usage_len
    svc   0
    lghi  %r1, SYS_EXIT
    lghi  %r2, 1
    svc   0

.open_error:
    lghi  %r1, SYS_WRITE
    lghi  %r2, 2
    larl  %r3, open_err_msg
    lghi  %r4, open_err_len
    svc   0
    lghi  %r1, SYS_EXIT
    lghi  %r2, 1
    svc   0

reverse_suffix:
    larl  %r1, hex_buf
    llgc  %r2, 56(%r1)
    llgc  %r3, 63(%r1)
    stc   %r3, 56(%r1)
    stc   %r2, 63(%r1)
    llgc  %r2, 57(%r1)
    llgc  %r3, 62(%r1)
    stc   %r3, 57(%r1)
    stc   %r2, 62(%r1)
    llgc  %r2, 58(%r1)
    llgc  %r3, 61(%r1)
    stc   %r3, 58(%r1)
    stc   %r2, 61(%r1)
    llgc  %r2, 59(%r1)
    llgc  %r3, 60(%r1)
    stc   %r3, 59(%r1)
    stc   %r2, 60(%r1)
    br    %r14

interleave_with_hex:
    # r2 = salt_ptr, r3 = salt_len -> returns out_len in r2
    stmg  %r6, %r9, -32(%r15)
    aghi  %r15, -32
    larl  %r6, hex_buf
    larl  %r7, inter_buf
    lghi  %r8, 0                # k = 0
    lghi  %r9, 0                # out_idx = 0
    lghi  %r4, 64               # max_len = max(64, salt_len)
    cgr   %r4, %r3
    jnl   .il_loop
    lgr   %r4, %r3
.il_loop:
    cgr   %r8, %r4
    jnl   .il_done
    cghi  %r8, 64
    jnl   .il_salt
    llgc  %r5, 0(%r8, %r6)
    stc   %r5, 0(%r9, %r7)
    aghi  %r9, 1
.il_salt:
    cgr   %r8, %r3
    jnl   .il_next
    llgc  %r5, 0(%r8, %r2)
    stc   %r5, 0(%r9, %r7)
    aghi  %r9, 1
.il_next:
    aghi  %r8, 1
    j     .il_loop
.il_done:
    lgr   %r2, %r9
    aghi  %r15, 32
    lmg   %r6, %r9, -32(%r15)
    br    %r14

sha256_init:
    larl  %r1, SHA256_H0
    larl  %r2, sha_state
    lghi  %r3, 0
.init_loop:
    l     %r4, 0(%r3, %r1)
    st    %r4, 0(%r3, %r2)
    aghi  %r3, 4
    cghi  %r3, 32
    jl    .init_loop
    lghi  %r4, 0
    larl  %r1, sha_total_len
    stg   %r4, 0(%r1)
    larl  %r1, sha_buf_len
    stg   %r4, 0(%r1)
    br    %r14

sha256_update:
    # r2 = data_ptr, r3 = len
    aghi  %r15, -48
    stmg  %r6, %r9, 0(%r15)
    stg   %r14, 32(%r15)

    lgr   %r6, %r2              # data_ptr
    lgr   %r7, %r3              # remaining

    larl  %r1, sha_total_len
    lg    %r4, 0(%r1)
    agr   %r4, %r7
    stg   %r4, 0(%r1)

    larl  %r8, sha_block
    larl  %r9, sha_buf_len
.upd_loop:
    cghi  %r7, 0
    je    .upd_done
    lg    %r4, 0(%r9)           # buf_len
    llgc  %r5, 0(%r6)
    stc   %r5, 0(%r4, %r8)
    aghi  %r6, 1
    aghi  %r4, 1
    aghi  %r7, -1
    cghi  %r4, 64
    jne   .upd_store
    stg   %r4, 0(%r9)
    brasl %r14, sha256_compress
    lghi  %r4, 0
.upd_store:
    stg   %r4, 0(%r9)
    j     .upd_loop
.upd_done:
    lg    %r14, 32(%r15)
    lmg   %r6, %r9, 0(%r15)
    aghi  %r15, 48
    br    %r14

sha256_final:
    # r2 = hex_out_ptr
    aghi  %r15, -48
    stmg  %r6, %r9, 0(%r15)
    stg   %r14, 32(%r15)

    lgr   %r6, %r2              # hex_out_ptr
    larl  %r7, sha_block
    larl  %r1, sha_buf_len
    lg    %r8, 0(%r1)           # buf_len

    lghi  %r3, 0x80
    stc   %r3, 0(%r8, %r7)
    aghi  %r8, 1

    cghi  %r8, 56
    jle   .pad_zeros

.zero_tail:
    cghi  %r8, 64
    jnl   .compress_first
    lghi  %r3, 0
    stc   %r3, 0(%r8, %r7)
    aghi  %r8, 1
    j     .zero_tail

.compress_first:
    brasl %r14, sha256_compress
    lghi  %r8, 0

.pad_zeros:
    cghi  %r8, 56
    jnl   .write_bitlen
    lghi  %r3, 0
    stc   %r3, 0(%r8, %r7)
    aghi  %r8, 1
    j     .pad_zeros

.write_bitlen:
    # Big-endian 64-bit bit length: just stg!
    larl  %r1, sha_total_len
    lg    %r3, 0(%r1)
    sllg  %r3, %r3, 3
    stg   %r3, 56(%r7)

    brasl %r14, sha256_compress

    # Convert sha_state[0..7] to 64 hex chars at r6
    larl  %r7, sha_state
    larl  %r8, HEX_CHARS
    lghi  %r9, 0                # word byte offset 0,4,..,28
.hex_word_loop:
    llgf  %r2, 0(%r9, %r7)      # 32-bit state word (zero-extended)
    lghi  %r3, 28               # shift 28,24,..,0
.hex_nib_loop:
    llgfr %r4, %r2
    srl   %r4, 0(%r3)
    nilf  %r4, 0x0f
    llgc  %r5, 0(%r4, %r8)
    stc   %r5, 0(%r6)
    aghi  %r6, 1
    aghi  %r3, -4
    cghi  %r3, 0
    jnl   .hex_nib_loop

    aghi  %r9, 4
    cghi  %r9, 32
    jl    .hex_word_loop

    lg    %r14, 32(%r15)
    lmg   %r6, %r9, 0(%r15)
    aghi  %r15, 48
    br    %r14

sha256_compress:
    # Compresses 64 bytes in sha_block into sha_state
    aghi  %r15, -80
    stmg  %r6, %r14, 0(%r15)

    # Copy W[0..15] directly from sha_block (big-endian native!)
    larl  %r1, sha_block
    larl  %r2, sha_w
    lghi  %r3, 0
.load_w:
    l     %r4, 0(%r3, %r1)
    st    %r4, 0(%r3, %r2)
    aghi  %r3, 4
    cghi  %r3, 64
    jl    .load_w

    # Expand W[16..63] (r3 = byte offset 64..252)
.expand_w:
    # s0 = rotr(w[i-15], 7) ^ rotr(w[i-15], 18) ^ (w[i-15] >> 3)
    lgr   %r1, %r2
    agr   %r1, %r3
    ly    %r4, -60(%r1)         # w[i-15]
    rll   %r5, %r4, 25          # rotr 7
    rll   %r6, %r4, 14          # rotr 18
    lr    %r7, %r4
    srl   %r7, 3
    xr    %r5, %r6
    xr    %r5, %r7              # r5 = s0

    # s1 = rotr(w[i-2], 17) ^ rotr(w[i-2], 19) ^ (w[i-2] >> 10)
    ly    %r4, -8(%r1)          # w[i-2]
    rll   %r6, %r4, 15          # rotr 17
    rll   %r7, %r4, 13          # rotr 19
    lr    %r8, %r4
    srl   %r8, 10
    xr    %r6, %r7
    xr    %r6, %r8              # r6 = s1

    ly    %r7, -64(%r1)         # w[i-16]
    ly    %r8, -28(%r1)         # w[i-7]
    alr   %r5, %r6
    alr   %r5, %r7
    alr   %r5, %r8
    st    %r5, 0(%r1)

    aghi  %r3, 4
    cghi  %r3, 256
    jl    .expand_w

    # Load a..h into r6..r13
    larl  %r1, sha_state
    l     %r6,  0(%r1)          # a
    l     %r7,  4(%r1)          # b
    l     %r8,  8(%r1)          # c
    l     %r9,  12(%r1)         # d
    l     %r10, 16(%r1)         # e
    l     %r11, 20(%r1)         # f
    l     %r12, 24(%r1)         # g
    l     %r13, 28(%r1)         # h

    larl  %r14, SHA256_K
    lghi  %r3, 0                # round byte offset 0,4,..,252

.comp_loop:
    # S1(e) = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)
    rll   %r0, %r10, 26         # rotr 6
    rll   %r1, %r10, 21         # rotr 11
    rll   %r4, %r10, 7          # rotr 25
    xr    %r0, %r1
    xr    %r0, %r4              # r0 = S1(e)

    # ch(e, f, g) = (e & f) ^ (~e & g)
    lr    %r1, %r10
    nr    %r1, %r11
    lr    %r4, %r10
    xilf  %r4, 0xffffffff
    nr    %r4, %r12
    xr    %r1, %r4              # r1 = ch

    # temp1 (r4) = h + S1(e) + ch + K[i] + W[i]
    lr    %r4, %r13
    alr   %r4, %r0
    alr   %r4, %r1
    l     %r5, 0(%r3, %r14)     # K[i]
    alr   %r4, %r5
    l     %r5, 0(%r3, %r2)      # W[i]
    alr   %r4, %r5              # r4 = temp1

    # S0(a) = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)
    rll   %r0, %r6, 30          # rotr 2
    rll   %r1, %r6, 19          # rotr 13
    rll   %r5, %r6, 10          # rotr 22
    xr    %r0, %r1
    xr    %r0, %r5              # r0 = S0(a)

    # maj(a, b, c) = (a & b) ^ (a & c) ^ (b & c)
    lr    %r1, %r6
    nr    %r1, %r7
    lr    %r5, %r6
    nr    %r5, %r8
    xr    %r1, %r5
    lr    %r5, %r7
    nr    %r5, %r8
    xr    %r1, %r5              # r1 = maj

    alr   %r0, %r1              # r0 = temp2

    lr    %r13, %r12            # h = g
    lr    %r12, %r11            # g = f
    lr    %r11, %r10            # f = e
    lr    %r10, %r9
    alr   %r10, %r4             # e = d + temp1
    lr    %r9,  %r8             # d = c
    lr    %r8,  %r7             # c = b
    lr    %r7,  %r6             # b = a
    lr    %r6,  %r4
    alr   %r6,  %r0             # a = temp1 + temp2

    aghi  %r3, 4
    cghi  %r3, 256
    jl    .comp_loop

    larl  %r1, sha_state
    l     %r0,  0(%r1)
    alr   %r0,  %r6
    st    %r0,  0(%r1)
    l     %r0,  4(%r1)
    alr   %r0,  %r7
    st    %r0,  4(%r1)
    l     %r0,  8(%r1)
    alr   %r0,  %r8
    st    %r0,  8(%r1)
    l     %r0,  12(%r1)
    alr   %r0,  %r9
    st    %r0,  12(%r1)
    l     %r0,  16(%r1)
    alr   %r0,  %r10
    st    %r0,  16(%r1)
    l     %r0,  20(%r1)
    alr   %r0,  %r11
    st    %r0,  20(%r1)
    l     %r0,  24(%r1)
    alr   %r0,  %r12
    st    %r0,  24(%r1)
    l     %r0,  28(%r1)
    alr   %r0,  %r13
    st    %r0,  28(%r1)

    lmg   %r6, %r14, 0(%r15)
    aghi  %r15, 80
    br    %r14
