| mask kTable iv salts hexChars rotr sha256Hex reverseSuffix interleave sha257 rawArgs sepIdx userArgs inputBytes result |

mask := 16rFFFFFFFF.

kTable := #(
    16r428a2f98 16r71374491 16rb5c0fbcf 16re9b5dba5
    16r3956c25b 16r59f111f1 16r923f82a4 16rab1c5ed5
    16rd807aa98 16r12835b01 16r243185be 16r550c7dc3
    16r72be5d74 16r80deb1fe 16r9bdc06a7 16rc19bf174
    16re49b69c1 16refbe4786 16r0fc19dc6 16r240ca1cc
    16r2de92c6f 16r4a7484aa 16r5cb0a9dc 16r76f988da
    16r983e5152 16ra831c66d 16rb00327c8 16rbf597fc7
    16rc6e00bf3 16rd5a79147 16r06ca6351 16r14292967
    16r27b70a85 16r2e1b2138 16r4d2c6dfc 16r53380d13
    16r650a7354 16r766a0abb 16r81c2c92e 16r92722c85
    16ra2bfe8a1 16ra81a664b 16rc24b8b70 16rc76c51a3
    16rd192e819 16rd6990624 16rf40e3585 16r106aa070
    16r19a4c116 16r1e376c08 16r2748774c 16r34b0bcb5
    16r391c0cb3 16r4ed8aa4a 16r5b9cca4f 16r682e6ff3
    16r748f82ee 16r78a5636f 16r84c87814 16r8cc70208
    16r90befffa 16ra4506ceb 16rbef9a3f7 16rc67178f2
).

iv := #(
    16r6a09e667 16rbb67ae85 16r3c6ef372 16ra54ff53a
    16r510e527f 16r9b05688c 16r1f83d9ab 16r5be0cd19
).

salts := {
    'jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA' utf8Encoded.
    'jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB' utf8Encoded.
    'jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC' utf8Encoded.
    'jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD' utf8Encoded.
    'jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE' utf8Encoded.
    'jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF' utf8Encoded.
    'jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG' utf8Encoded.
    'jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH' utf8Encoded.
    'jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II' utf8Encoded.
    'jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ' utf8Encoded
}.

hexChars := '0123456789abcdef' utf8Encoded.

rotr := [ :x :n |
    ((x bitShift: n negated) bitOr: ((x bitShift: (32 - n)) bitAnd: mask)) bitAnd: mask
].

sha256Hex := [ :bytes |
    | len rem plen padded bitLen h w out |
    len := bytes size.
    rem := (len + 9) \\ 64.
    plen := len + 9 + (rem = 0 ifTrue: [ 0 ] ifFalse: [ 64 - rem ]).
    padded := ByteArray new: plen.
    1 to: len do: [ :i | padded at: i put: (bytes at: i) ].
    padded at: (len + 1) put: 16r80.

    bitLen := len * 8.
    0 to: 7 do: [ :i |
        padded at: (plen - i) put: ((bitLen bitShift: (i * -8)) bitAnd: 16rFF)
    ].

    h := iv copy.
    w := Array new: 64.

    0 to: ((plen // 64) - 1) do: [ :blk |
        | off a b c d e f g hh |
        off := blk * 64.
        1 to: 16 do: [ :i |
            | p |
            p := off + ((i - 1) * 4).
            w at: i put: (
                (((padded at: (p + 1)) bitShift: 24)
                    bitOr: ((padded at: (p + 2)) bitShift: 16))
                    bitOr: (((padded at: (p + 3)) bitShift: 8)
                    bitOr: (padded at: (p + 4)))
            )
        ].
        17 to: 64 do: [ :i |
            | v15 v2 s0 s1 |
            v15 := w at: (i - 15).
            v2 := w at: (i - 2).
            s0 := ((rotr value: v15 value: 7) bitXor: (rotr value: v15 value: 18)) bitXor: (v15 bitShift: -3).
            s1 := ((rotr value: v2 value: 17) bitXor: (rotr value: v2 value: 19)) bitXor: (v2 bitShift: -10).
            w at: i put: (((((w at: (i - 16)) + s0) + (w at: (i - 7))) + s1) bitAnd: mask)
        ].

        a := h at: 1. b := h at: 2. c := h at: 3. d := h at: 4.
        e := h at: 5. f := h at: 6. g := h at: 7. hh := h at: 8.

        1 to: 64 do: [ :i |
            | bigS1 ch t1 bigS0 maj t2 |
            bigS1 := ((rotr value: e value: 6) bitXor: (rotr value: e value: 11)) bitXor: (rotr value: e value: 25).
            ch := (e bitAnd: f) bitXor: ((e bitXor: mask) bitAnd: g).
            t1 := (((((hh + bigS1) + ch) + (kTable at: i)) + (w at: i)) bitAnd: mask).
            bigS0 := ((rotr value: a value: 2) bitXor: (rotr value: a value: 13)) bitXor: (rotr value: a value: 22).
            maj := ((a bitAnd: b) bitXor: (a bitAnd: c)) bitXor: (b bitAnd: c).
            t2 := (bigS0 + maj) bitAnd: mask.

            hh := g. g := f. f := e. e := (d + t1) bitAnd: mask.
            d := c. c := b. b := a. a := (t1 + t2) bitAnd: mask
        ].

        h at: 1 put: (((h at: 1) + a) bitAnd: mask).
        h at: 2 put: (((h at: 2) + b) bitAnd: mask).
        h at: 3 put: (((h at: 3) + c) bitAnd: mask).
        h at: 4 put: (((h at: 4) + d) bitAnd: mask).
        h at: 5 put: (((h at: 5) + e) bitAnd: mask).
        h at: 6 put: (((h at: 6) + f) bitAnd: mask).
        h at: 7 put: (((h at: 7) + g) bitAnd: mask).
        h at: 8 put: (((h at: 8) + hh) bitAnd: mask)
    ].

    out := ByteArray new: 64.
    1 to: 8 do: [ :i |
        | word |
        word := h at: i.
        0 to: 7 do: [ :j |
            | nib |
            nib := ((word bitShift: ((7 - j) * -4)) bitAnd: 16rF) + 1.
            out at: (((i - 1) * 8) + j + 1) put: (hexChars at: nib)
        ]
    ].
    out
].

reverseSuffix := [ :buf |
    | r |
    r := buf copy.
    0 to: 3 do: [ :i |
        | tmp |
        tmp := r at: (57 + i).
        r at: (57 + i) put: (r at: (64 - i)).
        r at: (64 - i) put: tmp
    ].
    r
].

interleave := [ :a :b |
    | la lb m out p |
    la := a size.
    lb := b size.
    m := la max: lb.
    out := ByteArray new: (la + lb).
    p := 0.
    1 to: m do: [ :i |
        i <= la ifTrue: [ p := p + 1. out at: p put: (a at: i) ].
        i <= lb ifTrue: [ p := p + 1. out at: p put: (b at: i) ]
    ].
    out
].

sha257 := [ :initial |
    | cur |
    cur := initial.
    0 to: 34 do: [ :roundIdx |
        | rev |
        rev := reverseSuffix value: (sha256Hex value: cur).
        cur := interleave value: rev value: (salts at: ((roundIdx \\ 10) + 1))
    ].
    (reverseSuffix value: (sha256Hex value: cur)) utf8Decoded
].

rawArgs := Smalltalk commandLine arguments.
sepIdx := rawArgs indexOf: '--' ifAbsent: [ 0 ].
sepIdx > 0
    ifTrue: [ userArgs := rawArgs copyFrom: (sepIdx + 1) to: rawArgs size ]
    ifFalse: [
        | stIdx |
        stIdx := rawArgs findFirst: [ :each | each endsWith: '.st' ].
        userArgs := stIdx > 0
            ifTrue: [ rawArgs copyFrom: (stIdx + 1) to: rawArgs size ]
            ifFalse: [ #() ]
    ].

userArgs isEmpty ifTrue: [
    Stdio stderr nextPutAll: 'Usage: pharo --headless Pharo.image st --quit sha257sum.st [--] <string> | -f <file>'; lf; flush.
    Smalltalk exit: 1
].

((userArgs at: 1) = '-f' and: [ userArgs size >= 2 ])
    ifTrue: [
        inputBytes := (userArgs at: 2) asFileReference binaryReadStreamDo: [ :stream | stream contents ]
    ]
    ifFalse: [
        inputBytes := (userArgs at: 1) utf8Encoded
    ].

result := sha257 value: inputBytes.
Stdio stdout nextPutAll: result; lf; flush.
