! Pure SuperH (SH-4, little-endian) 32-bit Linux Assembly implementation of sha257sum.
! 16-bit fixed-width RISC instructions, PC-relative literal pools, dynamic SHLD
! shifts, SWAP.B/SWAP.W endianness swaps, and Linux SH-4 trapa syscalls.
!
! Usage:
!   sh4-linux-gnu-as sha257sum_sh4.s -o sha257sum_sh4.o
!   sh4-linux-gnu-ld sha257sum_sh4.o -o sha257sum_sh4
!   qemu-sh4 ./sha257sum_sh4 "kevin"
!   qemu-sh4 ./sha257sum_sh4 -f kevin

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
    .ascii "Usage: sha257sum_sh4 <string> | -f <file>\n"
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
    mov.l   @r15, r8            ! r8 = argc
    mov     #2, r0
    cmp/ge  r0, r8              ! T = (argc >= 2)
    bt      .argc_ok
    bra     .usage_error
    nop
.argc_ok:

    mov.l   @(8, r15), r9       ! r9 = argv[1]
    mov.b   @r9, r0
    cmp/eq  #'-', r0
    bf      .hash_string
    mov.b   @(1, r9), r0
    cmp/eq  #'f', r0
    bf      .hash_string
    mov.b   @(2, r9), r0
    tst     r0, r0
    bf      .hash_string

    ! -f <file>
    mov     #3, r0
    cmp/ge  r0, r8
    bf      .usage_error
    mov.l   @(12, r15), r4      ! filename
    mov     #O_RDONLY, r5
    mov     #0, r6
    mov     #SYS_OPEN, r3
    trapa   #0x13
    nop
    cmp/pz  r0
    bf      .open_error
    mov     r0, r10             ! fd

    bsr     sha256_init
    nop
.read_loop:
    mov     r10, r4
    mov.l   .L_io_buf, r5
    mov.l   .L_4096, r6
    mov     #SYS_READ, r3
    trapa   #0x13
    nop
    cmp/pl  r0                  ! T = (r0 > 0)
    bf      .read_done
    mov.l   .L_io_buf, r4
    mov     r0, r5
    bsr     sha256_update
    nop
    bra     .read_loop
    nop
.read_done:
    mov     r10, r4
    mov     #SYS_CLOSE, r3
    trapa   #0x11
    nop
    bsr     sha256_final
    nop
    bra     .run_rounds
    nop

.hash_string:
    mov     r9, r1
    mov     #0, r10
.strlen_lp:
    mov.b   @r1+, r0
    tst     r0, r0
    bt      .strlen_done
    add     #1, r10
    bra     .strlen_lp
    nop
.strlen_done:
    bsr     sha256_init
    nop
    mov     r9, r4
    mov     r10, r5
    bsr     sha256_update
    nop
    bsr     sha256_final
    nop

.run_rounds:
    mov     #0, r8              ! round = 0..34
    mov     #0, r9              ! salt_idx = 0..9
.round_loop:
    bsr     state_to_hex_rev
    nop

    ! Interleave hex_buf (64 bytes) with SALT[r9] into inter_buf
    mov     r9, r0
    shll2   r0                  ! r0 = salt_idx * 4
    mov.l   .L_SALT_PTRS, r1
    mov.l   @(r0, r1), r10      ! r10 = salt_ptr
    mov.l   .L_SALT_LENS, r1
    mov.l   @(r0, r1), r11      ! r11 = salt_len
    mov.l   .L_hex_buf, r12     ! r12 = hex_ptr
    mov.l   .L_inter_buf, r13   ! r13 = out_ptr
    mov     #0, r6              ! i = 0
    mov     #0, r7              ! out_len = 0
.inter_lp:
    mov     #0, r2              ! did_any = 0
    mov     #64, r3
    cmp/gt  r6, r3              ! T = (64 > i)
    bf      .chk_salt
    mov     r6, r0
    mov.b   @(r0, r12), r1
    mov.b   r1, @r13
    add     #1, r13
    add     #1, r7
    mov     #1, r2
.chk_salt:
    cmp/gt  r6, r11             ! T = (salt_len > i)
    bf      .chk_done
    mov     r6, r0
    mov.b   @(r0, r10), r1
    mov.b   r1, @r13
    add     #1, r13
    add     #1, r7
    mov     #1, r2
.chk_done:
    tst     r2, r2
    bt      .inter_done
    add     #1, r6
    bra     .inter_lp
    nop
.inter_done:
    mov     r7, r10             ! save out_len
    bsr     sha256_init
    nop
    mov.l   .L_inter_buf, r4
    mov     r10, r5
    bsr     sha256_update
    nop
    bsr     sha256_final
    nop

    add     #1, r9
    mov     #10, r0
    cmp/eq  r0, r9
    bf      .no_wrap
    mov     #0, r9
.no_wrap:
    add     #1, r8
    mov     #35, r0
    cmp/eq  r0, r8
    bf      .round_loop

    ! Final reverse last 8 hex chars + newline and write
    bsr     state_to_hex_rev
    nop
    mov.l   .L_hex_buf, r5
    mov     #64, r0
    mov     #10, r1
    mov.b   r1, @(r0, r5)
    mov     #1, r4              ! stdout
    mov     #65, r6
    mov     #SYS_WRITE, r3
    trapa   #0x13
    nop

    mov     #0, r4
    mov     #SYS_EXIT, r3
    trapa   #0x11
    nop

.usage_error:
    mov     #2, r4
    mov.l   .L_usage_msg, r5
    mov     #usage_len, r6
    mov     #SYS_WRITE, r3
    trapa   #0x13
    nop
    mov     #1, r4
    mov     #SYS_EXIT, r3
    trapa   #0x11
    nop

.open_error:
    mov     #2, r4
    mov.l   .L_open_err, r5
    mov     #open_err_len, r6
    mov     #SYS_WRITE, r3
    trapa   #0x13
    nop
    mov     #1, r4
    mov     #SYS_EXIT, r3
    trapa   #0x11
    nop

.balign 4
.L_io_buf:    .long io_buf
.L_4096:      .long 4096
.L_SALT_PTRS: .long SALT_PTRS
.L_SALT_LENS: .long SALT_LENS
.L_hex_buf:   .long hex_buf
.L_inter_buf: .long inter_buf
.L_usage_msg: .long usage_msg
.L_open_err:  .long open_err_msg

! --- rotr32: r4 = val, r5 = amt (1..31) -> r0 = ROTR(val, amt) ---
rotr32:
    neg     r5, r1              ! r1 = -amt
    mov     r4, r0
    shld    r1, r0              ! r0 = val >> amt
    mov     #32, r2
    sub     r5, r2              ! r2 = 32 - amt
    mov     r4, r1
    shld    r2, r1              ! r1 = val << (32 - amt)
    rts
    or      r1, r0              ! delay slot: r0 |= r1

! --- sha256_init ---
sha256_init:
    mov.l   .L_H0, r1
    mov.l   .L_state, r2
    mov     #8, r3
.init_lp:
    mov.l   @r1+, r0
    mov.l   r0, @r2
    add     #4, r2
    dt      r3
    bf      .init_lp
    mov     #0, r0
    mov.l   .L_tot_hi, r1
    mov.l   r0, @r1
    mov.l   .L_tot_lo, r1
    mov.l   r0, @r1
    mov.l   .L_buf_len, r1
    rts
    mov.l   r0, @r1

.balign 4
.L_H0:      .long SHA256_H0
.L_state:   .long sha_state
.L_tot_hi:  .long sha_total_hi
.L_tot_lo:  .long sha_total_lo
.L_buf_len: .long sha_buf_len

! --- sha256_update: r4 = ptr, r5 = len ---
sha256_update:
    sts.l   pr, @-r15
    mov.l   r8, @-r15
    mov.l   r9, @-r15
    mov.l   r10, @-r15
    mov.l   r11, @-r15

    tst     r5, r5
    bt      .upd_done
    mov     r4, r8              ! ptr
    mov     r5, r9              ! rem

    ! 64-bit add total += len
    mov.l   .L_u_tot_lo, r1
    mov.l   @r1, r0
    clrt
    addc    r9, r0
    mov.l   r0, @r1
    mov.l   .L_u_tot_hi, r1
    mov.l   @r1, r0
    mov     #0, r2
    addc    r2, r0
    mov.l   r0, @r1

    mov.l   .L_u_buf_len, r1
    mov.l   @r1, r10            ! buf_len
    mov.l   .L_u_block, r11     ! sha_block
.upd_lp:
    mov.b   @r8+, r1
    mov     r10, r0
    mov.b   r1, @(r0, r11)
    add     #1, r10
    mov     #64, r0
    cmp/eq  r0, r10
    bf      .upd_next
    mov     #0, r10
    mov.l   .L_u_buf_len, r1
    mov.l   r10, @r1
    bsr     sha256_compress
    nop
.upd_next:
    dt      r9
    bf      .upd_lp
    mov.l   .L_u_buf_len, r1
    mov.l   r10, @r1
.upd_done:
    mov.l   @r15+, r11
    mov.l   @r15+, r10
    mov.l   @r15+, r9
    mov.l   @r15+, r8
    lds.l   @r15+, pr
    rts
    nop

.balign 4
.L_u_tot_lo:  .long sha_total_lo
.L_u_tot_hi:  .long sha_total_hi
.L_u_buf_len: .long sha_buf_len
.L_u_block:   .long sha_block

! --- sha256_final ---
sha256_final:
    sts.l   pr, @-r15
    mov.l   r8, @-r15
    mov.l   r9, @-r15

    mov.l   .L_f_buf_len, r1
    mov.l   @r1, r8             ! pos
    mov.l   .L_f_block, r9      ! sha_block
    mov     r8, r0
    mov     #-128, r1           ! 0x80
    mov.b   r1, @(r0, r9)
    add     #1, r8
    mov     #56, r0
    cmp/gt  r0, r8              ! T = (pos > 56)
    bf      .pad_zeros
.pad_first:
    mov     #64, r0
    cmp/ge  r0, r8
    bt      .comp_first
    mov     r8, r0
    mov     #0, r1
    mov.b   r1, @(r0, r9)
    add     #1, r8
    bra     .pad_first
    nop
.comp_first:
    bsr     sha256_compress
    nop
    mov     #0, r8
.pad_zeros:
    mov     #56, r0
    cmp/ge  r0, r8
    bt      .write_len
    mov     r8, r0
    mov     #0, r1
    mov.b   r1, @(r0, r9)
    add     #1, r8
    bra     .pad_zeros
    nop
.write_len:
    ! 64-bit big-endian bit length = total * 8
    mov.l   .L_f_tot_lo, r1
    mov.l   @r1, r2             ! lo
    mov.l   .L_f_tot_hi, r1
    mov.l   @r1, r3             ! hi
    mov     #-29, r0
    mov     r2, r1
    shld    r0, r1              ! lo >> 29
    mov     #3, r0
    shld    r0, r3              ! hi << 3
    or      r1, r3              ! bit_hi
    shld    r0, r2              ! bit_lo
    ! Byte-swap bit_hi and bit_lo to big-endian and store at block[56..63]
    swap.b  r3, r3
    swap.w  r3, r3
    swap.b  r3, r3
    mov.l   r3, @(56, r9)
    swap.b  r2, r2
    swap.w  r2, r2
    swap.b  r2, r2
    mov.l   r2, @(60, r9)
    bsr     sha256_compress
    nop

    mov.l   @r15+, r9
    mov.l   @r15+, r8
    lds.l   @r15+, pr
    rts
    nop

.balign 4
.L_f_buf_len: .long sha_buf_len
.L_f_block:   .long sha_block
.L_f_tot_lo:  .long sha_total_lo
.L_f_tot_hi:  .long sha_total_hi

! --- sha256_compress ---
sha256_compress:
    sts.l   pr, @-r15
    mov.l   r8, @-r15
    mov.l   r9, @-r15
    mov.l   r10, @-r15
    mov.l   r11, @-r15
    mov.l   r12, @-r15
    mov.l   r13, @-r15
    mov.l   r14, @-r15

    ! Load 16 big-endian 32-bit words from sha_block -> sha_w
    mov.l   .L_c_block, r1
    mov.l   .L_c_w, r2
    mov     #16, r3
.cpy_w:
    mov.l   @r1+, r0
    swap.b  r0, r0
    swap.w  r0, r0
    swap.b  r0, r0
    mov.l   r0, @r2
    add     #4, r2
    dt      r3
    bf      .cpy_w

    ! Expand W[16..63]: r8 = &W[i] (currently r2 = &W[16]), r9 = 48
    mov     r2, r8
    mov     #48, r9
.exp_w:
    ! W[i-15] at r8 - 60
    mov     #-60, r0
    mov.l   @(r0, r8), r10
    mov     r10, r4
    mov     #7, r5
    bsr     rotr32
    nop
    mov     r0, r11             ! r11 = ROTR7
    mov     r10, r4
    mov     #18, r5
    bsr     rotr32
    nop
    xor     r0, r11
    mov     #-3, r0
    mov     r10, r1
    shld    r0, r1
    xor     r1, r11             ! r11 = s0

    ! W[i-2] at r8 - 8
    mov     #-8, r0
    mov.l   @(r0, r8), r10
    mov     r10, r4
    mov     #17, r5
    bsr     rotr32
    nop
    mov     r0, r12             ! r12 = ROTR17
    mov     r10, r4
    mov     #19, r5
    bsr     rotr32
    nop
    xor     r0, r12
    mov     #-10, r0
    mov     r10, r1
    shld    r0, r1
    xor     r1, r12             ! r12 = s1

    ! W[i] = W[i-16] + s0 + W[i-7] + s1
    mov     #-64, r0
    mov.l   @(r0, r8), r1
    add     r11, r1
    mov     #-28, r0
    mov.l   @(r0, r8), r2
    add     r2, r1
    add     r12, r1
    mov.l   r1, @r8
    add     #4, r8
    dt      r9
    bf      .exp_w

    ! Copy sha_state -> sha_work (a..h at offsets 0..28)
    mov.l   .L_c_state, r1
    mov.l   .L_c_work, r2
    mov     #8, r3
.cpy_st:
    mov.l   @r1+, r0
    mov.l   r0, @r2
    add     #4, r2
    dt      r3
    bf      .cpy_st

    mov.l   .L_c_work, r8       ! &sha_work[0] (a..h)
    mov.l   .L_c_K, r9          ! &K[0]
    mov.l   .L_c_w, r10         ! &W[0]
    mov     #64, r11            ! 64 rounds
.comp_lp:
    ! S1 = ROTR6(e) ^ ROTR11(e) ^ ROTR25(e)
    mov.l   @(16, r8), r12      ! e
    mov     r12, r4
    mov     #6, r5
    bsr     rotr32
    nop
    mov     r0, r13             ! r13 = S1 accum
    mov     r12, r4
    mov     #11, r5
    bsr     rotr32
    nop
    xor     r0, r13
    mov     r12, r4
    mov     #25, r5
    bsr     rotr32
    nop
    xor     r0, r13             ! r13 = S1

    ! Ch = (e & f) ^ (~e & g)
    mov.l   @(20, r8), r1       ! f
    mov.l   @(24, r8), r2       ! g
    mov     r12, r3
    and     r1, r3              ! e & f
    not     r12, r4             ! ~e
    and     r2, r4              ! ~e & g
    xor     r4, r3              ! r3 = Ch

    ! temp1 = h + S1 + Ch + K[i] + W[i] -> r13
    mov.l   @(28, r8), r1       ! h
    add     r1, r13
    add     r3, r13
    mov.l   @r9+, r1            ! K[i]
    add     r1, r13
    mov.l   @r10+, r1           ! W[i]
    add     r1, r13             ! r13 = temp1

    ! S0 = ROTR2(a) ^ ROTR13(a) ^ ROTR22(a)
    mov.l   @(0, r8), r12       ! a
    mov     r12, r4
    mov     #2, r5
    bsr     rotr32
    nop
    mov     r0, r14             ! r14 = S0 accum
    mov     r12, r4
    mov     #13, r5
    bsr     rotr32
    nop
    xor     r0, r14
    mov     r12, r4
    mov     #22, r5
    bsr     rotr32
    nop
    xor     r0, r14             ! r14 = S0

    ! Maj = (a & b) ^ (a & c) ^ (b & c)
    mov.l   @(4, r8), r1        ! b
    mov.l   @(8, r8), r2        ! c
    mov     r12, r3
    and     r1, r3              ! a & b
    mov     r12, r4
    and     r2, r4              ! a & c
    and     r2, r1              ! b & c
    xor     r4, r3
    xor     r1, r3              ! r3 = Maj

    add     r3, r14             ! r14 = temp2

    ! Shift working variables
    mov.l   @(24, r8), r0
    mov.l   r0, @(28, r8)       ! h = g
    mov.l   @(20, r8), r0
    mov.l   r0, @(24, r8)       ! g = f
    mov.l   @(16, r8), r0
    mov.l   r0, @(20, r8)       ! f = e
    mov.l   @(12, r8), r0
    add     r13, r0
    mov.l   r0, @(16, r8)       ! e = d + temp1
    mov.l   @(8, r8), r0
    mov.l   r0, @(12, r8)       ! d = c
    mov.l   @(4, r8), r0
    mov.l   r0, @(8, r8)        ! c = b
    mov.l   @(0, r8), r0
    mov.l   r0, @(4, r8)        ! b = a
    add     r14, r13
    mov.l   r13, @(0, r8)       ! a = temp1 + temp2

    dt      r11
    bt      .comp_done
    bra     .comp_lp
    nop
.comp_done:

    ! Add sha_work back into sha_state
    mov.l   .L_c_state, r1
    mov.l   .L_c_work, r2
    mov     #8, r3
.add_st:
    mov.l   @r1, r0
    mov.l   @r2+, r4
    add     r4, r0
    mov.l   r0, @r1
    add     #4, r1
    dt      r3
    bf      .add_st

    mov.l   @r15+, r14
    mov.l   @r15+, r13
    mov.l   @r15+, r12
    mov.l   @r15+, r11
    mov.l   @r15+, r10
    mov.l   @r15+, r9
    mov.l   @r15+, r8
    lds.l   @r15+, pr
    rts
    nop

.balign 4
.L_c_block: .long sha_block
.L_c_w:     .long sha_w
.L_c_state: .long sha_state
.L_c_work:  .long sha_work
.L_c_K:     .long SHA256_K

! --- state_to_hex_rev ---
state_to_hex_rev:
    mov.l   .L_h_state, r1
    mov.l   .L_h_buf, r2
    mov.l   .L_h_chars, r3
    mov     #8, r4              ! 8 words
.hex_w:
    mov.l   @r1+, r5
    mov     #28, r6             ! shift = 28 down to 0
.hex_n:
    neg     r6, r7
    mov     r5, r0
    shld    r7, r0
    and     #15, r0
    mov.b   @(r0, r3), r7
    mov.b   r7, @r2
    add     #1, r2
    add     #-4, r6
    cmp/pz  r6
    bt      .hex_n
    dt      r4
    bf      .hex_w

    ! Reverse hex_buf[56..63]
    mov.l   .L_h_buf, r1
    mov     r1, r2
    add     #56, r1
    add     #63, r2
    mov     #4, r3
.rev_lp:
    mov.b   @r1, r4
    mov.b   @r2, r5
    mov.b   r5, @r1
    mov.b   r4, @r2
    add     #1, r1
    add     #-1, r2
    dt      r3
    bf      .rev_lp
    rts
    nop

.balign 4
.L_h_state: .long sha_state
.L_h_buf:   .long hex_buf
.L_h_chars: .long HEX_CHARS
