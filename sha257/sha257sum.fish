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

function sha256_file --argument-names path
    if command -q sha256sum
        set -l parts (string split ' ' -- (sha256sum -- $path))
        echo $parts[1]
    else
        set -l parts (string split ' ' -- (shasum -a 256 -- $path))
        echo $parts[1]
    end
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
