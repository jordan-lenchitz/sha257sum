#!/usr/bin/env fish

set -l SALTS \
    "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA" \
    "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB" \
    "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC" \
    "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD" \
    "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE" \
    "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF" \
    "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG" \
    "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH" \
    "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II" \
    "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"

set -g ROUND_K \
    1116352408 1899447441 3049323471 3921009573  961987163 1508970993 2453635748 2870763221 \
    3624381080  310598401  607225278 1426881987 1925078388 2162078206 2614888103 3248222580 \
    3835390401 4022224774  264347078  604807628  770255983 1249150122 1555081692 1996064986 \
    2554220882 2821834349 2952996808 3210313671 3336571891 3584528711  113926993  338241895 \
     666307205  773529912 1294757372 1396182291 1695183700 1986661051 2177026350 2456956037 \
    2730485921 2820302411 3259730800 3345764771 3516065817 3600352804 4094571909  275423344 \
     430227734  506948616  659060556  883997877  958139571 1322822218 1537002063 1747873779 \
    1955562222 2024104815 2227730452 2361852424 2428436474 2756734187 3204031479 3329325298

function sha256_file --argument-names path
    set -l b (od -An -vtu1 -- $path | string trim | string split -n ' ')
    set -l len (count $b)
    set -l bit_len (math "$len * 8")
    set -a b 128
    set -l pad_zeros (math "(55 - ($len % 64) + 64) % 64")
    if test $pad_zeros -gt 0
        for j in (seq 1 $pad_zeros)
            set -a b 0
        end
    end
    for div in 72057594037927936 281474976710656 1099511627776 4294967296 16777216 65536 256 1
        set -a b (math "floor($bit_len / $div) % 256")
    end

    set -l h0 1779033703
    set -l h1 3144134277
    set -l h2 1013904242
    set -l h3 2773480762
    set -l h4 1359893119
    set -l h5 2600822924
    set -l h6 528734635
    set -l h7 1541459225

    set -l total (count $b)
    set -l nblk (math "$total / 64")

    for blk in (seq 0 (math "$nblk - 1"))
        set -l off (math "$blk * 64")
        set -l w
        for i in (seq 1 16)
            set -l j (math "$off + ($i - 1) * 4")
            set -l b0 $b[(math "$j + 1")]
            set -l b1 $b[(math "$j + 2")]
            set -l b2 $b[(math "$j + 3")]
            set -l b3 $b[(math "$j + 4")]
            set -a w (math "$b0 * 16777216 + $b1 * 65536 + $b2 * 256 + $b3")
        end

        for i in (seq 17 64)
            set -l v15 $w[(math "$i - 15")]
            set -l v2 $w[(math "$i - 2")]
            set -l r7 (math "floor($v15 / 128) + ($v15 % 128) * 33554432")
            set -l r18 (math "floor($v15 / 262144) + ($v15 % 262144) * 16384")
            set -l s0 (math "bitxor(bitxor($r7, $r18), floor($v15 / 8))")
            set -l r17 (math "floor($v2 / 131072) + ($v2 % 131072) * 32768")
            set -l r19 (math "floor($v2 / 524288) + ($v2 % 524288) * 8192")
            set -l s1 (math "bitxor(bitxor($r17, $r19), floor($v2 / 1024))")
            set -l w16 $w[(math "$i - 16")]
            set -l w7 $w[(math "$i - 7")]
            set -a w (math "($w16 + $s0 + $w7 + $s1) % 4294967296")
        end

        set -l a $h0
        set -l b_ $h1
        set -l c $h2
        set -l d $h3
        set -l e $h4
        set -l f $h5
        set -l g $h6
        set -l hh $h7

        for i in (seq 1 64)
            set -l re6 (math "floor($e / 64) + ($e % 64) * 67108864")
            set -l re11 (math "floor($e / 2048) + ($e % 2048) * 2097152")
            set -l re25 (math "floor($e / 33554432) + ($e % 33554432) * 128")
            set -l s1 (math "bitxor(bitxor($re6, $re11), $re25)")
            set -l ch (math "bitxor(bitand($e, $f), bitand(bitxor($e, 4294967295), $g))")
            set -l t1 (math "($hh + $s1 + $ch + $ROUND_K[$i] + $w[$i]) % 4294967296")

            set -l ra2 (math "floor($a / 4) + ($a % 4) * 1073741824")
            set -l ra13 (math "floor($a / 8192) + ($a % 8192) * 524288")
            set -l ra22 (math "floor($a / 4194304) + ($a % 4194304) * 1024")
            set -l s0 (math "bitxor(bitxor($ra2, $ra13), $ra22)")
            set -l maj (math "bitxor(bitxor(bitand($a, $b_), bitand($a, $c)), bitand($b_, $c))")
            set -l t2 (math "($s0 + $maj) % 4294967296")

            set hh $g
            set g $f
            set f $e
            set e (math "($d + $t1) % 4294967296")
            set d $c
            set c $b_
            set b_ $a
            set a (math "($t1 + $t2) % 4294967296")
        end

        set h0 (math "($h0 + $a) % 4294967296")
        set h1 (math "($h1 + $b_) % 4294967296")
        set h2 (math "($h2 + $c) % 4294967296")
        set h3 (math "($h3 + $d) % 4294967296")
        set h4 (math "($h4 + $e) % 4294967296")
        set h5 (math "($h5 + $f) % 4294967296")
        set h6 (math "($h6 + $g) % 4294967296")
        set h7 (math "($h7 + $hh) % 4294967296")
    end

    printf '%08x%08x%08x%08x%08x%08x%08x%08x\n' $h0 $h1 $h2 $h3 $h4 $h5 $h6 $h7
end

function reverse_suffix --argument-names hex
    set -l prefix (string sub -s 1 -l 56 -- $hex)
    set -l suffix_chars (string split '' -- (string sub -s 57 -l 8 -- $hex))
    set -l rev (string join '' -- $suffix_chars[-1..1])
    echo "$prefix$rev"
end

function interleave --argument-names s1 s2
    set -l a (string split '' -- $s1)
    set -l b (string split '' -- $s2)
    set -l la (count $a)
    set -l lb (count $b)
    set -l maxl $la
    if test $lb -gt $maxl
        set maxl $lb
    end
    set -l out
    for k in (seq 1 $maxl)
        if test $k -le $la
            set -a out $a[$k]
        end
        if test $k -le $lb
            set -a out $b[$k]
        end
    end
    printf '%s' (string join '' -- $out)
end

if test (count $argv) -lt 1
    echo "Usage: fish sha257sum.fish <string> | -f <file>" >&2
    exit 1
end

set -l buf_file (mktemp)

if test "$argv[1]" = "-f"
    if test (count $argv) -lt 2
        echo "Usage: fish sha257sum.fish -f <file>" >&2
        rm -f $buf_file
        exit 1
    end
    if not test -f "$argv[2]"
        echo "Error: File $argv[2] not found." >&2
        rm -f $buf_file
        exit 1
    end
    cat -- "$argv[2]" > $buf_file
else
    printf '%s' "$argv[1]" > $buf_file
end

for i in (seq 0 34)
    set -l hex (sha256_file $buf_file)
    set -l inter (reverse_suffix $hex)
    set -l salt_idx (math "$i % 10 + 1")
    interleave $inter $SALTS[$salt_idx] > "$buf_file.new"
    mv "$buf_file.new" $buf_file
end

set -l final_hex (sha256_file $buf_file)
reverse_suffix $final_hex
rm -f $buf_file
