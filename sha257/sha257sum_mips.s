# Pure MIPS32 (big-endian, O32 ABI) Linux Assembly implementation of sha257sum.
# Native big-endian 32-bit loads, MIPS32 R1 shifts/rotates, Linux O32 syscalls.
#
# Usage:
#   mips-linux-gnu-as -mips32 sha257sum_mips.s -o sha257sum_mips.o
#   mips-linux-gnu-ld sha257sum_mips.o -o sha257sum_mips
#   qemu-mips ./sha257sum_mips "kevin"
#   qemu-mips ./sha257sum_mips -f kevin

.equ SYS_EXIT,  4001
.equ SYS_READ,  4003
.equ SYS_WRITE, 4004
.equ SYS_OPEN,  4005
.equ SYS_CLOSE, 4006
.equ O_RDONLY,  0

.macro rotr32 dst, src, amt
    srl  $t9, \src, \amt
    sll  \dst, \src, (32 - \amt)
    or   \dst, \dst, $t9
.endm

.section .rodata
.balign 4
SHA256_H0:
    .word 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    .word 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19

.balign 4
SHA256_K:
    .word 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    .word 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .word 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    .word 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .word 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    .word 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .word 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    .word 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .word 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    .word 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .word 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    .word 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .word 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    .word 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .word 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    .word 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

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
    .word salt0, salt1, salt2, salt3, salt4
    .word salt5, salt6, salt7, salt8, salt9

SALT_LENS:
    .word salt0_len, salt1_len, salt2_len, salt3_len, salt4_len
    .word salt5_len, salt6_len, salt7_len, salt8_len, salt9_len

usage_msg:
    .ascii "Usage: sha257sum_mips <string> | -f <file>\n"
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
hex_buf:       .space 65
inter_buf:     .space 256
io_buf:        .space 4096

.section .text
.globl __start
.globl _start

__start:
_start:
    lw    $s0, 0($sp)           # argc
    slti  $t0, $s0, 2
    bnez  $t0, .usage_error

    lw    $s1, 8($sp)           # argv[1]
    lbu   $t0, 0($s1)
    li    $t1, '-'
    bne   $t0, $t1, .hash_string
    lbu   $t0, 1($s1)
    li    $t1, 'f'
    bne   $t0, $t1, .hash_string
    lbu   $t0, 2($s1)
    bnez  $t0, .hash_string

    # -f <file>
    slti  $t0, $s0, 3
    bnez  $t0, .usage_error
    lw    $a0, 12($sp)          # filename
    li    $a1, O_RDONLY
    li    $a2, 0
    li    $v0, SYS_OPEN
    syscall
    bnez  $a3, .open_error
    move  $s2, $v0              # fd

    jal   sha256_init
.read_loop:
    move  $a0, $s2
    la    $a1, io_buf
    li    $a2, 4096
    li    $v0, SYS_READ
    syscall
    bnez  $a3, .read_done
    blez  $v0, .read_done
    la    $a0, io_buf
    move  $a1, $v0
    jal   sha256_update
    b     .read_loop
.read_done:
    move  $a0, $s2
    li    $v0, SYS_CLOSE
    syscall
    jal   sha256_final
    b     .run_rounds

.hash_string:
    move  $t0, $s1
    li    $s2, 0
.strlen_lp:
    lbu   $t1, 0($t0)
    beqz  $t1, .strlen_done
    addiu $t0, $t0, 1
    addiu $s2, $s2, 1
    b     .strlen_lp
.strlen_done:
    jal   sha256_init
    move  $a0, $s1
    move  $a1, $s2
    jal   sha256_update
    jal   sha256_final

.run_rounds:
    li    $s0, 0                # round = 0..34
    li    $s1, 0                # salt_idx = 0..9
.round_loop:
    jal   state_to_hex_rev

    # Interleave hex_buf (64 bytes) with SALT[s1]
    sll   $t0, $s1, 2
    la    $t1, SALT_PTRS
    addu  $t1, $t1, $t0
    lw    $t2, 0($t1)           # salt_ptr
    la    $t1, SALT_LENS
    addu  $t1, $t1, $t0
    lw    $t3, 0($t1)           # salt_len
    la    $t4, hex_buf
    la    $t5, inter_buf
    li    $t6, 0                # i = 0
    li    $t7, 0                # out_len = 0
.inter_lp:
    li    $t8, 0                # did_any
    slti  $t0, $t6, 64
    beqz  $t0, .chk_salt
    addu  $t1, $t4, $t6
    lbu   $t0, 0($t1)
    sb    $t0, 0($t5)
    addiu $t5, $t5, 1
    addiu $t7, $t7, 1
    li    $t8, 1
.chk_salt:
    slt   $t0, $t6, $t3
    beqz  $t0, .chk_done
    addu  $t1, $t2, $t6
    lbu   $t0, 0($t1)
    sb    $t0, 0($t5)
    addiu $t5, $t5, 1
    addiu $t7, $t7, 1
    li    $t8, 1
.chk_done:
    beqz  $t8, .inter_done
    addiu $t6, $t6, 1
    b     .inter_lp
.inter_done:
    move  $s2, $t7
    jal   sha256_init
    la    $a0, inter_buf
    move  $a1, $s2
    jal   sha256_update
    jal   sha256_final

    addiu $s1, $s1, 1
    li    $t0, 10
    bne   $s1, $t0, .no_wrap
    li    $s1, 0
.no_wrap:
    addiu $s0, $s0, 1
    li    $t0, 35
    bne   $s0, $t0, .round_loop

    # Final reverse last 8 hex chars + newline
    jal   state_to_hex_rev
    la    $a1, hex_buf
    li    $t0, 10
    sb    $t0, 64($a1)
    li    $a0, 1                # stdout
    li    $a2, 65
    li    $v0, SYS_WRITE
    syscall

    li    $a0, 0
    li    $v0, SYS_EXIT
    syscall

.usage_error:
    li    $a0, 2
    la    $a1, usage_msg
    li    $a2, usage_len
    li    $v0, SYS_WRITE
    syscall
    li    $a0, 1
    li    $v0, SYS_EXIT
    syscall

.open_error:
    li    $a0, 2
    la    $a1, open_err_msg
    li    $a2, open_err_len
    li    $v0, SYS_WRITE
    syscall
    li    $a0, 1
    li    $v0, SYS_EXIT
    syscall

# --- sha256_init ---
sha256_init:
    la    $t0, SHA256_H0
    la    $t1, sha_state
    li    $t2, 8
.init_lp:
    lw    $t3, 0($t0)
    sw    $t3, 0($t1)
    addiu $t0, $t0, 4
    addiu $t1, $t1, 4
    addiu $t2, $t2, -1
    bnez  $t2, .init_lp
    sw    $zero, sha_total_hi
    sw    $zero, sha_total_lo
    sw    $zero, sha_buf_len
    jr    $ra

# --- sha256_update: $a0 = ptr, $a1 = len ---
sha256_update:
    addiu $sp, $sp, -20
    sw    $ra, 0($sp)
    sw    $s0, 4($sp)
    sw    $s1, 8($sp)
    sw    $s2, 12($sp)
    sw    $s3, 16($sp)

    beqz  $a1, .upd_done
    move  $s0, $a0              # ptr
    move  $s1, $a1              # rem

    # 64-bit add total += len
    lw    $t0, sha_total_lo
    addu  $t1, $t0, $s1
    sltu  $t2, $t1, $t0         # carry
    sw    $t1, sha_total_lo
    lw    $t0, sha_total_hi
    addu  $t0, $t0, $t2
    sw    $t0, sha_total_hi

    lw    $s2, sha_buf_len
    la    $s3, sha_block
.upd_lp:
    lbu   $t0, 0($s0)
    addiu $s0, $s0, 1
    addu  $t1, $s3, $s2
    sb    $t0, 0($t1)
    addiu $s2, $s2, 1
    li    $t0, 64
    bne   $s2, $t0, .upd_next
    sw    $zero, sha_buf_len
    jal   sha256_compress
    li    $s2, 0
.upd_next:
    addiu $s1, $s1, -1
    bnez  $s1, .upd_lp
    sw    $s2, sha_buf_len
.upd_done:
    lw    $ra, 0($sp)
    lw    $s0, 4($sp)
    lw    $s1, 8($sp)
    lw    $s2, 12($sp)
    lw    $s3, 16($sp)
    addiu $sp, $sp, 20
    jr    $ra

# --- sha256_final ---
sha256_final:
    addiu $sp, $sp, -12
    sw    $ra, 0($sp)
    sw    $s0, 4($sp)
    sw    $s1, 8($sp)

    lw    $s0, sha_buf_len
    la    $s1, sha_block
    addu  $t0, $s1, $s0
    li    $t1, 0x80
    sb    $t1, 0($t0)
    addiu $s0, $s0, 1
    slti  $t0, $s0, 57
    bnez  $t0, .pad_zeros
.pad_first:
    slti  $t0, $s0, 64
    beqz  $t0, .comp_first
    addu  $t1, $s1, $s0
    sb    $zero, 0($t1)
    addiu $s0, $s0, 1
    b     .pad_first
.comp_first:
    jal   sha256_compress
    li    $s0, 0
.pad_zeros:
    slti  $t0, $s0, 56
    beqz  $t0, .write_len
    addu  $t1, $s1, $s0
    sb    $zero, 0($t1)
    addiu $s0, $s0, 1
    b     .pad_zeros
.write_len:
    lw    $t0, sha_total_lo
    lw    $t1, sha_total_hi
    srl   $t2, $t0, 29
    sll   $t1, $t1, 3
    or    $t1, $t1, $t2
    sll   $t0, $t0, 3
    sw    $t1, 56($s1)
    sw    $t0, 60($s1)
    jal   sha256_compress

    lw    $ra, 0($sp)
    lw    $s0, 4($sp)
    lw    $s1, 8($sp)
    addiu $sp, $sp, 12
    jr    $ra

# --- sha256_compress ---
sha256_compress:
    addiu $sp, $sp, -36
    sw    $s0, 0($sp)
    sw    $s1, 4($sp)
    sw    $s2, 8($sp)
    sw    $s3, 12($sp)
    sw    $s4, 16($sp)
    sw    $s5, 20($sp)
    sw    $s6, 24($sp)
    sw    $s7, 28($sp)
    sw    $fp, 32($sp)

    # Copy 16 words from sha_block -> sha_w (big-endian native!)
    la    $t0, sha_block
    la    $t1, sha_w
    li    $t2, 16
.cpy_w:
    lw    $t3, 0($t0)
    sw    $t3, 0($t1)
    addiu $t0, $t0, 4
    addiu $t1, $t1, 4
    addiu $t2, $t2, -1
    bnez  $t2, .cpy_w

    # Expand W[16..63]: $t1 already points to &W[16]
    li    $t2, 48
.exp_w:
    lw    $t3, -60($t1)         # W[i-15]
    rotr32 $t4, $t3, 7
    rotr32 $t5, $t3, 18
    srl   $t6, $t3, 3
    xor   $t4, $t4, $t5
    xor   $t4, $t4, $t6         # s0

    lw    $t3, -8($t1)          # W[i-2]
    rotr32 $t5, $t3, 17
    rotr32 $t6, $t3, 19
    srl   $t7, $t3, 10
    xor   $t5, $t5, $t6
    xor   $t5, $t5, $t7         # s1

    lw    $t6, -64($t1)         # W[i-16]
    lw    $t7, -28($t1)         # W[i-7]
    addu  $t6, $t6, $t4
    addu  $t6, $t6, $t7
    addu  $t6, $t6, $t5
    sw    $t6, 0($t1)
    addiu $t1, $t1, 4
    addiu $t2, $t2, -1
    bnez  $t2, .exp_w

    # Load a..h into $s0..$s7!
    la    $t0, sha_state
    lw    $s0, 0($t0)           # a
    lw    $s1, 4($t0)           # b
    lw    $s2, 8($t0)           # c
    lw    $s3, 12($t0)          # d
    lw    $s4, 16($t0)          # e
    lw    $s5, 20($t0)          # f
    lw    $s6, 24($t0)          # g
    lw    $s7, 28($t0)          # h

    la    $t0, SHA256_K
    la    $t1, sha_w
    li    $fp, 64
.comp_lp:
    # S1 = ROTR6(e) ^ ROTR11(e) ^ ROTR25(e)
    rotr32 $t2, $s4, 6
    rotr32 $t3, $s4, 11
    rotr32 $t4, $s4, 25
    xor   $t2, $t2, $t3
    xor   $t2, $t2, $t4         # S1

    # Ch = (e & f) ^ (~e & g)
    and   $t3, $s4, $s5
    nor   $t4, $s4, $zero
    and   $t4, $t4, $s6
    xor   $t3, $t3, $t4         # Ch

    # temp1 = h + S1 + Ch + K[i] + W[i]
    lw    $t4, 0($t0)
    lw    $t5, 0($t1)
    addu  $t2, $t2, $s7
    addu  $t2, $t2, $t3
    addu  $t2, $t2, $t4
    addu  $t2, $t2, $t5         # t2 = temp1

    # S0 = ROTR2(a) ^ ROTR13(a) ^ ROTR22(a)
    rotr32 $t3, $s0, 2
    rotr32 $t4, $s0, 13
    rotr32 $t5, $s0, 22
    xor   $t3, $t3, $t4
    xor   $t3, $t3, $t5         # S0

    # Maj = (a & b) ^ (a & c) ^ (b & c)
    and   $t4, $s0, $s1
    and   $t5, $s0, $s2
    and   $t6, $s1, $s2
    xor   $t4, $t4, $t5
    xor   $t4, $t4, $t6         # Maj

    addu  $t3, $t3, $t4         # t3 = temp2

    move  $s7, $s6              # h = g
    move  $s6, $s5              # g = f
    move  $s5, $s4              # f = e
    addu  $s4, $s3, $t2         # e = d + temp1
    move  $s3, $s2              # d = c
    move  $s2, $s1              # c = b
    move  $s1, $s0              # b = a
    addu  $s0, $t2, $t3         # a = temp1 + temp2

    addiu $t0, $t0, 4
    addiu $t1, $t1, 4
    addiu $fp, $fp, -1
    bnez  $fp, .comp_lp

    la    $t0, sha_state
    lw    $t1, 0($t0)  ; addu $t1, $t1, $s0 ; sw $t1, 0($t0)
    lw    $t1, 4($t0)  ; addu $t1, $t1, $s1 ; sw $t1, 4($t0)
    lw    $t1, 8($t0)  ; addu $t1, $t1, $s2 ; sw $t1, 8($t0)
    lw    $t1, 12($t0) ; addu $t1, $t1, $s3 ; sw $t1, 12($t0)
    lw    $t1, 16($t0) ; addu $t1, $t1, $s4 ; sw $t1, 16($t0)
    lw    $t1, 20($t0) ; addu $t1, $t1, $s5 ; sw $t1, 20($t0)
    lw    $t1, 24($t0) ; addu $t1, $t1, $s6 ; sw $t1, 24($t0)
    lw    $t1, 28($t0) ; addu $t1, $t1, $s7 ; sw $t1, 28($t0)

    lw    $s0, 0($sp)
    lw    $s1, 4($sp)
    lw    $s2, 8($sp)
    lw    $s3, 12($sp)
    lw    $s4, 16($sp)
    lw    $s5, 20($sp)
    lw    $s6, 24($sp)
    lw    $s7, 28($sp)
    lw    $fp, 32($sp)
    addiu $sp, $sp, 36
    jr    $ra

# --- state_to_hex_rev ---
state_to_hex_rev:
    la    $t0, sha_state
    la    $t1, hex_buf
    la    $t2, HEX_CHARS
    li    $t3, 8                # 8 words
.hex_w:
    lw    $t4, 0($t0)
    addiu $t0, $t0, 4
    li    $t5, 28               # shift = 28 down to 0
.hex_n:
    srlv  $t6, $t4, $t5
    andi  $t6, $t6, 15
    addu  $t7, $t2, $t6
    lbu   $t8, 0($t7)
    sb    $t8, 0($t1)
    addiu $t1, $t1, 1
    addiu $t5, $t5, -4
    bgez  $t5, .hex_n
    addiu $t3, $t3, -1
    bnez  $t3, .hex_w

    # Reverse hex_buf[56..63]
    la    $t0, hex_buf
    addiu $t1, $t0, 63
    addiu $t0, $t0, 56
    li    $t2, 4
.rev_lp:
    lbu   $t3, 0($t0)
    lbu   $t4, 0($t1)
    sb    $t4, 0($t0)
    sb    $t3, 0($t1)
    addiu $t0, $t0, 1
    addiu $t1, $t1, -1
    addiu $t2, $t2, -1
    bnez  $t2, .rev_lp
    jr    $ra
