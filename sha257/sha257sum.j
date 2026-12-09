.class public sha257sum
.super java/lang/Object

.field private static final H_INIT [I
.field private static final K_CONST [I
.field private static final SALTS [Ljava/lang/String;

.method static <clinit>()V
    .limit stack 4
    .limit locals 0

    bipush 8
    newarray int
    dup
    iconst_0
    ldc 1779033703
    iastore
    dup
    iconst_1
    ldc -1150833019
    iastore
    dup
    iconst_2
    ldc 1013904242
    iastore
    dup
    iconst_3
    ldc -1521486534
    iastore
    dup
    iconst_4
    ldc 1359893119
    iastore
    dup
    iconst_5
    ldc -1694144372
    iastore
    dup
    bipush 6
    ldc 528734635
    iastore
    dup
    bipush 7
    ldc 1541459225
    iastore
    putstatic sha257sum/H_INIT [I

    bipush 64
    newarray int
    dup
    bipush 0
    ldc 1116352408
    iastore
    dup
    bipush 1
    ldc 1899447441
    iastore
    dup
    bipush 2
    ldc -1245643825
    iastore
    dup
    bipush 3
    ldc -373957723
    iastore
    dup
    bipush 4
    ldc 961987163
    iastore
    dup
    bipush 5
    ldc 1508970993
    iastore
    dup
    bipush 6
    ldc -1841331548
    iastore
    dup
    bipush 7
    ldc -1424204075
    iastore
    dup
    bipush 8
    ldc -670586216
    iastore
    dup
    bipush 9
    ldc 310598401
    iastore
    dup
    bipush 10
    ldc 607225278
    iastore
    dup
    bipush 11
    ldc 1426881987
    iastore
    dup
    bipush 12
    ldc 1925078388
    iastore
    dup
    bipush 13
    ldc 2162078206
    iastore
    dup
    bipush 14
    ldc -1680079193
    iastore
    dup
    bipush 15
    ldc -1046744716
    iastore
    dup
    bipush 16
    ldc -459576895
    iastore
    dup
    bipush 17
    ldc -272742522
    iastore
    dup
    bipush 18
    ldc 264347078
    iastore
    dup
    bipush 19
    ldc 604807628
    iastore
    dup
    bipush 20
    ldc 770255983
    iastore
    dup
    bipush 21
    ldc 1249150122
    iastore
    dup
    bipush 22
    ldc 1555081692
    iastore
    dup
    bipush 23
    ldc 1996064986
    iastore
    dup
    bipush 24
    ldc -1740746414
    iastore
    dup
    bipush 25
    ldc -1473132947
    iastore
    dup
    bipush 26
    ldc -1341970488
    iastore
    dup
    bipush 27
    ldc -1084653625
    iastore
    dup
    bipush 28
    ldc -958395405
    iastore
    dup
    bipush 29
    ldc -710438585
    iastore
    dup
    bipush 30
    ldc 113926993
    iastore
    dup
    bipush 31
    ldc 338241895
    iastore
    dup
    bipush 32
    ldc 666307205
    iastore
    dup
    bipush 33
    ldc 773529912
    iastore
    dup
    bipush 34
    ldc 1294757372
    iastore
    dup
    bipush 35
    ldc 1396182291
    iastore
    dup
    bipush 36
    ldc 1695183700
    iastore
    dup
    bipush 37
    ldc 1986661051
    iastore
    dup
    bipush 38
    ldc -2117940946
    iastore
    dup
    bipush 39
    ldc -1838011259
    iastore
    dup
    bipush 40
    ldc -1564481375
    iastore
    dup
    bipush 41
    ldc -1474664885
    iastore
    dup
    bipush 42
    ldc -1035236496
    iastore
    dup
    bipush 43
    ldc -949202525
    iastore
    dup
    bipush 44
    ldc -778901479
    iastore
    dup
    bipush 45
    ldc -694614492
    iastore
    dup
    bipush 46
    ldc -200395387
    iastore
    dup
    bipush 47
    ldc 275423344
    iastore
    dup
    bipush 48
    ldc 430227734
    iastore
    dup
    bipush 49
    ldc 506948616
    iastore
    dup
    bipush 50
    ldc 659060556
    iastore
    dup
    bipush 51
    ldc 883997877
    iastore
    dup
    bipush 52
    ldc 958139571
    iastore
    dup
    bipush 53
    ldc 1322822218
    iastore
    dup
    bipush 54
    ldc 1537002063
    iastore
    dup
    bipush 55
    ldc 1747873779
    iastore
    dup
    bipush 56
    ldc 1955562222
    iastore
    dup
    bipush 57
    ldc 2024104815
    iastore
    dup
    bipush 58
    ldc -2067236844
    iastore
    dup
    bipush 59
    ldc -1933114872
    iastore
    dup
    bipush 60
    ldc -1866530822
    iastore
    dup
    bipush 61
    ldc -1538233109
    iastore
    dup
    bipush 62
    ldc -1090935817
    iastore
    dup
    bipush 63
    ldc -965641998
    iastore
    putstatic sha257sum/K_CONST [I

    bipush 10
    anewarray java/lang/String
    dup
    iconst_0
    ldc "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA"
    aastore
    dup
    iconst_1
    ldc "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB"
    aastore
    dup
    iconst_2
    ldc "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC"
    aastore
    dup
    iconst_3
    ldc "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD"
    aastore
    dup
    iconst_4
    ldc "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE"
    aastore
    dup
    iconst_5
    ldc "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF"
    aastore
    dup
    bipush 6
    ldc "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG"
    aastore
    dup
    bipush 7
    ldc "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH"
    aastore
    dup
    bipush 8
    ldc "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II"
    aastore
    dup
    bipush 9
    ldc "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"
    aastore
    putstatic sha257sum/SALTS [Ljava/lang/String;

    return
.end method

.method private static rotr(II)I
    .limit stack 4
    .limit locals 2
    iload_0
    iload_1
    iushr
    iload_0
    bipush 32
    iload_1
    isub
    ishl
    ior
    ireturn
.end method

.method private static sha256Hex([B)Ljava/lang/String;
    .limit stack 8
    .limit locals 22
    ; locals:
    ; 0: data [B
    ; 1: h [I
    ; 2: len I
    ; 3: total I
    ; 4: msg [B
    ; 5: bitLen J (5..6)
    ; 7: i I
    ; 8: w [I
    ; 9: offset I
    ; 10: base I
    ; 11..18: a,b,c,d,e,f,g,hh
    ; 19: t1 / s0
    ; 20: t2 / s1
    ; 21: sb StringBuilder

    getstatic sha257sum/H_INIT [I
    invokevirtual [I/clone()Ljava/lang/Object;
    checkcast [I
    astore_1

    aload_0
    arraylength
    istore_2

    ; padZeros = (55 - (len % 64) + 64) % 64
    bipush 55
    iload_2
    bipush 64
    irem
    isub
    bipush 64
    iadd
    bipush 64
    irem
    ; total = len + 1 + padZeros + 8
    iload_2
    iadd
    bipush 9
    iadd
    istore_3

    iload_3
    newarray byte
    astore 4

    aload_0
    iconst_0
    aload 4
    iconst_0
    iload_2
    invokestatic java/lang/System/arraycopy(Ljava/lang/Object;ILjava/lang/Object;II)V

    aload 4
    iload_2
    bipush -128
    bastore

    iload_2
    i2l
    ldc2_w 8
    lmul
    lstore 5

    iconst_0
    istore 7
Llen_loop:
    iload 7
    bipush 8
    if_icmpge Llen_done
    aload 4
    iload_3
    bipush 8
    isub
    iload 7
    iadd
    lload 5
    bipush 56
    iload 7
    bipush 8
    imul
    isub
    lushr
    l2i
    i2b
    bastore
    iinc 7 1
    goto Llen_loop
Llen_done:

    bipush 64
    newarray int
    astore 8

    iconst_0
    istore 9
Lblk_loop:
    iload 9
    iload_3
    if_icmpge Lblk_done

    iconst_0
    istore 7
Lw0_loop:
    iload 7
    bipush 16
    if_icmpge Lw0_done
    iload 9
    iload 7
    iconst_4
    imul
    iadd
    istore 10

    aload 8
    iload 7
    aload 4
    iload 10
    baload
    sipush 255
    iand
    bipush 24
    ishl
    aload 4
    iload 10
    iconst_1
    iadd
    baload
    sipush 255
    iand
    bipush 16
    ishl
    ior
    aload 4
    iload 10
    iconst_2
    iadd
    baload
    sipush 255
    iand
    bipush 8
    ishl
    ior
    aload 4
    iload 10
    iconst_3
    iadd
    baload
    sipush 255
    iand
    ior
    iastore

    iinc 7 1
    goto Lw0_loop
Lw0_done:

    bipush 16
    istore 7
Lw1_loop:
    iload 7
    bipush 64
    if_icmpge Lw1_done

    ; s0 = rotr(w[i-15], 7) ^ rotr(w[i-15], 18) ^ (w[i-15] >>> 3)
    aload 8
    iload 7
    bipush 15
    isub
    iaload
    dup
    bipush 7
    invokestatic sha257sum/rotr(II)I
    swap
    dup
    bipush 18
    invokestatic sha257sum/rotr(II)I
    swap
    iconst_3
    iushr
    ixor
    ixor
    istore 19

    ; s1 = rotr(w[i-2], 17) ^ rotr(w[i-2], 19) ^ (w[i-2] >>> 10)
    aload 8
    iload 7
    iconst_2
    isub
    iaload
    dup
    bipush 17
    invokestatic sha257sum/rotr(II)I
    swap
    dup
    bipush 19
    invokestatic sha257sum/rotr(II)I
    swap
    bipush 10
    iushr
    ixor
    ixor
    istore 20

    aload 8
    iload 7
    aload 8
    iload 7
    bipush 16
    isub
    iaload
    iload 19
    iadd
    aload 8
    iload 7
    bipush 7
    isub
    iaload
    iadd
    iload 20
    iadd
    iastore

    iinc 7 1
    goto Lw1_loop
Lw1_done:

    aload_1
    iconst_0
    iaload
    istore 11
    aload_1
    iconst_1
    iaload
    istore 12
    aload_1
    iconst_2
    iaload
    istore 13
    aload_1
    iconst_3
    iaload
    istore 14
    aload_1
    iconst_4
    iaload
    istore 15
    aload_1
    iconst_5
    iaload
    istore 16
    aload_1
    bipush 6
    iaload
    istore 17
    aload_1
    bipush 7
    iaload
    istore 18

    iconst_0
    istore 7
Lcmp_loop:
    iload 7
    bipush 64
    if_icmpge Lcmp_done

    ; t1 = hh + (rotr(e,6)^rotr(e,11)^rotr(e,25)) + ((e&f)^((~e)&g)) + K[i] + w[i]
    iload 18
    iload 15
    bipush 6
    invokestatic sha257sum/rotr(II)I
    iload 15
    bipush 11
    invokestatic sha257sum/rotr(II)I
    ixor
    iload 15
    bipush 25
    invokestatic sha257sum/rotr(II)I
    ixor
    iadd
    iload 15
    iload 16
    iand
    iload 15
    iconst_m1
    ixor
    iload 17
    iand
    ixor
    iadd
    getstatic sha257sum/K_CONST [I
    iload 7
    iaload
    iadd
    aload 8
    iload 7
    iaload
    iadd
    istore 19

    ; t2 = (rotr(a,2)^rotr(a,13)^rotr(a,22)) + ((a&b)^(a&c)^(b&c))
    iload 11
    iconst_2
    invokestatic sha257sum/rotr(II)I
    iload 11
    bipush 13
    invokestatic sha257sum/rotr(II)I
    ixor
    iload 11
    bipush 22
    invokestatic sha257sum/rotr(II)I
    ixor
    iload 11
    iload 12
    iand
    iload 11
    iload 13
    iand
    ixor
    iload 12
    iload 13
    iand
    ixor
    iadd
    istore 20

    iload 17
    istore 18
    iload 16
    istore 17
    iload 15
    istore 16
    iload 14
    iload 19
    iadd
    istore 15
    iload 13
    istore 14
    iload 12
    istore 13
    iload 11
    istore 12
    iload 19
    iload 20
    iadd
    istore 11

    iinc 7 1
    goto Lcmp_loop
Lcmp_done:

    aload_1
    iconst_0
    aload_1
    iconst_0
    iaload
    iload 11
    iadd
    iastore
    aload_1
    iconst_1
    aload_1
    iconst_1
    iaload
    iload 12
    iadd
    iastore
    aload_1
    iconst_2
    aload_1
    iconst_2
    iaload
    iload 13
    iadd
    iastore
    aload_1
    iconst_3
    aload_1
    iconst_3
    iaload
    iload 14
    iadd
    iastore
    aload_1
    iconst_4
    aload_1
    iconst_4
    iaload
    iload 15
    iadd
    iastore
    aload_1
    iconst_5
    aload_1
    iconst_5
    iaload
    iload 16
    iadd
    iastore
    aload_1
    bipush 6
    aload_1
    bipush 6
    iaload
    iload 17
    iadd
    iastore
    aload_1
    bipush 7
    aload_1
    bipush 7
    iaload
    iload 18
    iadd
    iastore

    iinc 9 64
    goto Lblk_loop
Lblk_done:

    new java/lang/StringBuilder
    dup
    bipush 64
    invokespecial java/lang/StringBuilder/<init>(I)V
    astore 21

    iconst_0
    istore 7
Lhex_loop:
    iload 7
    bipush 8
    if_icmpge Lhex_done
    aload 21
    ldc "%08x"
    iconst_1
    anewarray java/lang/Object
    dup
    iconst_0
    aload_1
    iload 7
    iaload
    invokestatic java/lang/Integer/valueOf(I)Ljava/lang/Integer;
    aastore
    invokestatic java/lang/String/format(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;
    invokevirtual java/lang/StringBuilder/append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    pop
    iinc 7 1
    goto Lhex_loop
Lhex_done:

    aload 21
    invokevirtual java/lang/StringBuilder/toString()Ljava/lang/String;
    areturn
.end method

.method private static reverseLast8(Ljava/lang/String;)Ljava/lang/String;
    .limit stack 6
    .limit locals 1
    new java/lang/StringBuilder
    dup
    aload_0
    iconst_0
    bipush 56
    invokevirtual java/lang/String/substring(II)Ljava/lang/String;
    invokespecial java/lang/StringBuilder/<init>(Ljava/lang/String;)V
    new java/lang/StringBuilder
    dup
    aload_0
    bipush 56
    bipush 64
    invokevirtual java/lang/String/substring(II)Ljava/lang/String;
    invokespecial java/lang/StringBuilder/<init>(Ljava/lang/String;)V
    invokevirtual java/lang/StringBuilder/reverse()Ljava/lang/StringBuilder;
    invokevirtual java/lang/StringBuilder/append(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;
    invokevirtual java/lang/StringBuilder/toString()Ljava/lang/String;
    areturn
.end method

.method private static interleave([B[B)[B
    .limit stack 4
    .limit locals 8
    ; 0: a, 1: b, 2: la, 3: lb, 4: maxLen, 5: pos, 6: i -> wait need out!
    ; let's use 0:a, 1:b, 2:la, 3:lb, 4:maxLen, 5:out, 6:pos, 7:i
    aload_0
    arraylength
    istore_2
    aload_1
    arraylength
    istore_3
    iload_2
    iload_3
    invokestatic java/lang/Math/max(II)I
    istore 4
    iload_2
    iload_3
    iadd
    newarray byte
    astore 5
    iconst_0
    istore 6
    iconst_0
    istore 7
Li_loop:
    iload 7
    iload 4
    if_icmpge Li_done
    iload 7
    iload_2
    if_icmpge Li_skip_a
    aload 5
    iload 6
    aload_0
    iload 7
    baload
    bastore
    iinc 6 1
Li_skip_a:
    iload 7
    iload_3
    if_icmpge Li_skip_b
    aload 5
    iload 6
    aload_1
    iload 7
    baload
    bastore
    iinc 6 1
Li_skip_b:
    iinc 7 1
    goto Li_loop
Li_done:
    aload 5
    areturn
.end method

.method public static main([Ljava/lang/String;)V
    .limit stack 6
    .limit locals 4
    ; 0: args, 1: buf [B, 2: round I, 3: mod String

    aload_0
    arraylength
    ifne Lhas_args
    return
Lhas_args:
    aload_0
    iconst_0
    aaload
    ldc "-f"
    invokevirtual java/lang/String/equals(Ljava/lang/Object;)Z
    ifeq Lstr_mode
    aload_0
    arraylength
    iconst_2
    if_icmplt Lstr_mode
    aload_0
    iconst_1
    aaload
    iconst_0
    anewarray java/lang/String
    invokestatic java/nio/file/Paths/get(Ljava/lang/String;[Ljava/lang/String;)Ljava/nio/file/Path;
    invokestatic java/nio/file/Files/readAllBytes(Ljava/nio/file/Path;)[B
    astore_1
    goto Lrun_rounds
Lstr_mode:
    aload_0
    iconst_0
    aaload
    getstatic java/nio/charset/StandardCharsets/UTF_8 Ljava/nio/charset/Charset;
    invokevirtual java/lang/String/getBytes(Ljava/nio/charset/Charset;)[B
    astore_1

Lrun_rounds:
    iconst_0
    istore_2
Lrnd_loop:
    iload_2
    bipush 35
    if_icmpge Lrnd_done
    aload_1
    invokestatic sha257sum/sha256Hex([B)Ljava/lang/String;
    invokestatic sha257sum/reverseLast8(Ljava/lang/String;)Ljava/lang/String;
    getstatic java/nio/charset/StandardCharsets/US_ASCII Ljava/nio/charset/Charset;
    invokevirtual java/lang/String/getBytes(Ljava/nio/charset/Charset;)[B
    getstatic sha257sum/SALTS [Ljava/lang/String;
    iload_2
    bipush 10
    irem
    aaload
    getstatic java/nio/charset/StandardCharsets/US_ASCII Ljava/nio/charset/Charset;
    invokevirtual java/lang/String/getBytes(Ljava/nio/charset/Charset;)[B
    invokestatic sha257sum/interleave([B[B)[B
    astore_1
    iinc 2 1
    goto Lrnd_loop
Lrnd_done:
    getstatic java/lang/System/out Ljava/io/PrintStream;
    aload_1
    invokestatic sha257sum/sha256Hex([B)Ljava/lang/String;
    invokestatic sha257sum/reverseLast8(Ljava/lang/String;)Ljava/lang/String;
    invokevirtual java/io/PrintStream/println(Ljava/lang/String;)V
    return
.end method
