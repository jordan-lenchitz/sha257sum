# Pure Motorola 68000 (m68k) 32-bit Linux Assembly implementation of sha257sum.
# Big-endian native 32-bit loads, hardware ROR/ROL/SWAP rotates, Linux trap #0 syscalls.
#
# Usage:
#   m68k-linux-gnu-as sha257sum_m68k.s -o sha257sum_m68k.o
#   m68k-linux-gnu-ld sha257sum_m68k.o -o sha257sum_m68k
#   qemu-m68k ./sha257sum_m68k "kevin"
#   qemu-m68k ./sha257sum_m68k -f kevin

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

HEX_CHARS:
    .ascii "0123456789abcdef"

salt0: .ascii "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA"
.equ salt0_len, . - salt0
salt1: .ascii "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB"
.equ salt1_len, . - salt1
salt2: .ascii "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC"
.equ salt2_len, . - salt2
salt3: .ascii "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD"
.equ salt3_len, . - salt3
salt4: .ascii "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE"
.equ salt4_len, . - salt4
salt5: .ascii "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF"
.equ salt5_len, . - salt5
salt6: .ascii "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG"
.equ salt6_len, . - salt6
salt7: .ascii "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH"
.equ salt7_len, . - salt7
salt8: .ascii "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II"
.equ salt8_len, . - salt8
salt9: .ascii "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"
.equ salt9_len, . - salt9

.balign 4
SALT_PTRS:
    .long salt0, salt1, salt2, salt3, salt4
    .long salt5, salt6, salt7, salt8, salt9

SALT_LENS:
    .long salt0_len, salt1_len, salt2_len, salt3_len, salt4_len
    .long salt5_len, salt6_len, salt7_len, salt8_len, salt9_len

usage_msg:
    .ascii "Usage: sha257sum_m68k <string> | -f <file>\n"
.equ usage_len, . - usage_msg

open_err_msg:
    .ascii "Error: could not open file\n"
.equ open_err_len, . - open_err_msg

.section .bss
.balign 4
sha_state:     .space 32
sha_total_hi:  .space 4
sha_total_lo:  .space 4
sha_buf_len:   .space 4
sha_block:     .space 64
sha_w:         .space 256
sha_work:      .space 32
hex_buf:       .space 65
inter_buf:     .space 256
io_buf:        .space 4096

.section .text
.globl _start

_start:
    move.l  0(%sp), %d6         | argc
    cmp.l   #2, %d6
    blt     .usage_error

    move.l  8(%sp), %a3         | argv[1]
    cmp.b   #'-', 0(%a3)
    bne     .hash_string
    cmp.b   #'f', 1(%a3)
    bne     .hash_string
    tst.b   2(%a3)
    bne     .hash_string

    | -f <file>
    cmp.l   #3, %d6
    blt     .usage_error
    move.l  12(%sp), %d1        | filename
    moveq   #O_RDONLY, %d2
    moveq   #0, %d3
    moveq   #SYS_OPEN, %d0
    trap    #0
    tst.l   %d0
    bmi     .open_error
    move.l  %d0, %d7            | fd

    bsr     sha256_init
.read_loop:
    move.l  %d7, %d1
    lea     io_buf, %a0
    move.l  %a0, %d2
    move.l  #4096, %d3
    moveq   #SYS_READ, %d0
    trap    #0
    tst.l   %d0
    ble     .read_done
    lea     io_buf, %a0
    bsr     sha256_update
    bra     .read_loop
.read_done:
    move.l  %d7, %d1
    moveq   #SYS_CLOSE, %d0
    trap    #0
    bsr     sha256_final
    bra     .run_rounds

.hash_string:
    | strlen(argv[1])
    move.l  %a3, %a0
    moveq   #0, %d0
.strlen_loop:
    tst.b   (%a0)+
    beq     .strlen_done
    addq.l  #1, %d0
    bra     .strlen_loop
.strlen_done:
    move.l  %d0, %d7            | len
    bsr     sha256_init
    move.l  %a3, %a0
    move.l  %d7, %d0
    bsr     sha256_update
    bsr     sha256_final

.run_rounds:
    moveq   #0, %d6             | round = 0..34
    moveq   #0, %d5             | salt_idx = 0..9
.round_loop:
    bsr     state_to_hex_rev

    | Interleave hex_buf (64 bytes) with SALT[d5] into inter_buf
    lea     SALT_PTRS, %a0
    move.l  %d5, %d0
    lsl.l   #2, %d0
    move.l  0(%a0, %d0.l), %a1  | salt_ptr
    lea     SALT_LENS, %a0
    move.l  0(%a0, %d0.l), %d4  | salt_len
    lea     hex_buf, %a2        | hex_ptr
    lea     inter_buf, %a3      | out_ptr
    moveq   #0, %d1             | i = 0
    moveq   #0, %d2             | out_len = 0
.inter_loop:
    moveq   #0, %d3             | did_any = 0
    cmp.l   #64, %d1
    bge     .chk_salt
    move.b  0(%a2, %d1.l), (%a3)+
    addq.l  #1, %d2
    moveq   #1, %d3
.chk_salt:
    cmp.l   %d4, %d1
    bge     .chk_done
    move.b  0(%a1, %d1.l), (%a3)+
    addq.l  #1, %d2
    moveq   #1, %d3
.chk_done:
    tst.l   %d3
    beq     .inter_done
    addq.l  #1, %d1
    bra     .inter_loop
.inter_done:
    | Hash inter_buf (length d2)
    move.l  %d2, %d7
    bsr     sha256_init
    lea     inter_buf, %a0
    move.l  %d7, %d0
    bsr     sha256_update
    bsr     sha256_final

    addq.l  #1, %d5
    cmp.l   #10, %d5
    blt     .no_wrap
    moveq   #0, %d5
.no_wrap:
    addq.l  #1, %d6
    cmp.l   #35, %d6
    blt     .round_loop

    | Final reverse last 8 hex chars + newline and print
    bsr     state_to_hex_rev
    lea     hex_buf, %a0
    move.b  #10, 64(%a0)
    moveq   #1, %d1             | stdout
    move.l  %a0, %d2
    moveq   #65, %d3
    moveq   #SYS_WRITE, %d0
    trap    #0

    moveq   #0, %d1
    moveq   #SYS_EXIT, %d0
    trap    #0

.usage_error:
    moveq   #2, %d1
    lea     usage_msg, %a0
    move.l  %a0, %d2
    moveq   #usage_len, %d3
    moveq   #SYS_WRITE, %d0
    trap    #0
    moveq   #1, %d1
    moveq   #SYS_EXIT, %d0
    trap    #0

.open_error:
    moveq   #2, %d1
    lea     open_err_msg, %a0
    move.l  %a0, %d2
    moveq   #open_err_len, %d3
    moveq   #SYS_WRITE, %d0
    trap    #0
    moveq   #1, %d1
    moveq   #SYS_EXIT, %d0
    trap    #0

| --- sha256_init ---
sha256_init:
    movem.l %d0/%a0-%a1, -(%sp)
    lea     SHA256_H0, %a0
    lea     sha_state, %a1
    moveq   #7, %d0
.init_lp:
    move.l  (%a0)+, (%a1)+
    dbf     %d0, .init_lp
    clr.l   sha_total_hi
    clr.l   sha_total_lo
    clr.l   sha_buf_len
    movem.l (%sp)+, %d0/%a0-%a1
    rts

| --- sha256_update: %a0 = ptr, %d0 = len ---
sha256_update:
    movem.l %d0-%d4/%a0-%a2, -(%sp)
    move.l  %d0, %d2            | remaining
    beq     .upd_done
    | total += len (64-bit)
    add.l   %d2, sha_total_lo
    bcc     .no_carry
    addq.l  #1, sha_total_hi
.no_carry:
    move.l  sha_buf_len, %d1
    lea     sha_block, %a1
.upd_lp:
    move.b  (%a0)+, 0(%a1, %d1.l)
    addq.l  #1, %d1
    cmp.l   #64, %d1
    bne     .upd_next
    move.l  #0, sha_buf_len
    bsr     sha256_compress
    moveq   #0, %d1
.upd_next:
    subq.l  #1, %d2
    bne     .upd_lp
    move.l  %d1, sha_buf_len
.upd_done:
    movem.l (%sp)+, %d0-%d4/%a0-%a2
    rts

| --- sha256_final ---
sha256_final:
    movem.l %d0-%d3/%a0-%a1, -(%sp)
    move.l  sha_buf_len, %d0
    lea     sha_block, %a0
    move.b  #0x80, 0(%a0, %d0.l)
    addq.l  #1, %d0
    cmp.l   #56, %d0
    ble     .pad_zeros
.pad_first:
    cmp.l   #64, %d0
    bge     .comp_first
    clr.b   0(%a0, %d0.l)
    addq.l  #1, %d0
    bra     .pad_first
.comp_first:
    bsr     sha256_compress
    moveq   #0, %d0
.pad_zeros:
    cmp.l   #56, %d0
    bge     .write_len
    clr.b   0(%a0, %d0.l)
    addq.l  #1, %d0
    bra     .pad_zeros
.write_len:
    | bit_len = total * 8 (64-bit big-endian)
    move.l  sha_total_lo, %d1
    move.l  sha_total_hi, %d2
    move.l  %d1, %d3
    rol.l   #3, %d3
    and.l   #7, %d3
    lsl.l   #3, %d2
    or.l    %d3, %d2
    lsl.l   #3, %d1
    move.l  %d2, 56(%a0)
    move.l  %d1, 60(%a0)
    bsr     sha256_compress
    movem.l (%sp)+, %d0-%d3/%a0-%a1
    rts

| --- sha256_compress: compresses 64 bytes in sha_block into sha_state ---
sha256_compress:
    movem.l %d0-%d7/%a0-%a6, -(%sp)
    | Copy 16 big-endian 32-bit words from sha_block to sha_w
    lea     sha_block, %a0
    lea     sha_w, %a1
    moveq   #15, %d0
.cpy_w:
    move.l  (%a0)+, (%a1)+
    dbf     %d0, .cpy_w

    | Expand W[16..63]
    lea     sha_w + 64, %a1     | &W[i] for i=16..63
    moveq   #47, %d7            | 48 iterations
.exp_w:
    | s0 = ROTR7(W[i-15]) ^ ROTR18(W[i-15]) ^ SHR3(W[i-15])
    move.l  -60(%a1), %d0
    move.l  %d0, %d1
    move.l  %d0, %d2
    ror.l   #7, %d0
    swap    %d1
    ror.l   #2, %d1
    lsr.l   #3, %d2
    eor.l   %d1, %d0
    eor.l   %d2, %d0            | d0 = s0

    | s1 = ROTR17(W[i-2]) ^ ROTR19(W[i-2]) ^ SHR10(W[i-2])
    move.l  -8(%a1), %d3
    move.l  %d3, %d4
    move.l  %d3, %d5
    swap    %d3
    ror.l   #1, %d3
    swap    %d4
    ror.l   #3, %d4
    lsr.l   #8, %d5
    lsr.l   #2, %d5
    eor.l   %d4, %d3
    eor.l   %d5, %d3            | d3 = s1

    add.l   -64(%a1), %d0       | + W[i-16]
    add.l   -28(%a1), %d0       | + W[i-7]
    add.l   %d3, %d0            | + s1
    move.l  %d0, (%a1)+
    dbf     %d7, .exp_w

    | Copy sha_state -> sha_work (a..h at offsets 0,4,8,12,16,20,24,28)
    lea     sha_state, %a0
    lea     sha_work, %a6
    moveq   #7, %d0
.cpy_st:
    move.l  (%a0)+, (%a6)+
    dbf     %d0, .cpy_st

    lea     sha_work, %a6       | base for a..h
    lea     SHA256_K, %a4
    lea     sha_w, %a5
    moveq   #63, %d7            | 64 rounds
.comp_lp:
    | S1 = ROTR6(e) ^ ROTR11(e) ^ ROTR25(e)
    move.l  16(%a6), %d0        | e
    move.l  %d0, %d1
    move.l  %d0, %d2
    ror.l   #6, %d0
    swap    %d1
    rol.l   #5, %d1
    rol.l   #7, %d2
    eor.l   %d1, %d0
    eor.l   %d2, %d0            | d0 = S1

    | Ch = (e & f) ^ (~e & g)
    move.l  16(%a6), %d1        | e
    move.l  %d1, %d2
    and.l   20(%a6), %d1        | e & f
    not.l   %d2
    and.l   24(%a6), %d2        | ~e & g
    eor.l   %d2, %d1            | d1 = Ch

    | temp1 = h + S1 + Ch + K[i] + W[i]
    add.l   28(%a6), %d0
    add.l   %d1, %d0
    add.l   (%a4)+, %d0
    add.l   (%a5)+, %d0         | d0 = temp1

    | S0 = ROTR2(a) ^ ROTR13(a) ^ ROTR22(a)
    move.l  0(%a6), %d1         | a
    move.l  %d1, %d2
    move.l  %d1, %d3
    ror.l   #2, %d1
    swap    %d2
    rol.l   #3, %d2
    swap    %d3
    ror.l   #6, %d3
    eor.l   %d2, %d1
    eor.l   %d3, %d1            | d1 = S0

    | Maj = (a & b) ^ (a & c) ^ (b & c)
    move.l  0(%a6), %d2         | a
    move.l  4(%a6), %d3         | b
    move.l  8(%a6), %d4         | c
    move.l  %d2, %d5
    and.l   %d3, %d5            | a & b
    and.l   %d4, %d2            | a & c
    and.l   %d4, %d3            | b & c
    eor.l   %d2, %d5
    eor.l   %d3, %d5            | d5 = Maj

    add.l   %d5, %d1            | d1 = temp2

    | Shift registers
    move.l  24(%a6), 28(%a6)    | h = g
    move.l  20(%a6), 24(%a6)    | g = f
    move.l  16(%a6), 20(%a6)    | f = e
    move.l  12(%a6), %d2        | d
    add.l   %d0, %d2            | d + temp1
    move.l  %d2, 16(%a6)        | e = d + temp1
    move.l  8(%a6), 12(%a6)     | d = c
    move.l  4(%a6), 8(%a6)      | c = b
    move.l  0(%a6), 4(%a6)      | b = a
    add.l   %d1, %d0            | temp1 + temp2
    move.l  %d0, 0(%a6)         | a = temp1 + temp2

    dbf     %d7, .comp_lp

    | Add working vars back into sha_state
    lea     sha_state, %a0
    lea     sha_work, %a6
    moveq   #7, %d0
.add_st:
    move.l  (%a6)+, %d1
    add.l   %d1, (%a0)+
    dbf     %d0, .add_st

    movem.l (%sp)+, %d0-%d7/%a0-%a6
    rts

| --- state_to_hex_rev: formats sha_state into hex_buf (64 chars) & reverses last 8 chars ---
state_to_hex_rev:
    movem.l %d0-%d3/%a0-%a2, -(%sp)
    lea     sha_state, %a0
    lea     hex_buf, %a1
    lea     HEX_CHARS, %a2
    moveq   #7, %d0             | 8 words
.hex_w:
    move.l  (%a0)+, %d1
    moveq   #7, %d2             | 8 nibbles
.hex_n:
    rol.l   #4, %d1
    move.l  %d1, %d3
    and.l   #15, %d3
    move.b  0(%a2, %d3.l), (%a1)+
    dbf     %d2, .hex_n
    dbf     %d0, .hex_w

    | Reverse hex_buf[56..63]
    lea     hex_buf + 56, %a0
    lea     hex_buf + 64, %a1
    moveq   #3, %d0
.rev_lp:
    move.b  (%a0), %d1
    move.b  -(%a1), (%a0)+
    move.b  %d1, (%a1)
    dbf     %d0, .rev_lp

    movem.l (%sp)+, %d0-%d3/%a0-%a2
    rts
