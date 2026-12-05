#!/bin/ksh

SALTS=(
    "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA"
    "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB"
    "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC"
    "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD"
    "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE"
    "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF"
    "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG"
    "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH"
    "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II"
    "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"
)

ROUND_K=(
    1116352408 1899447441 3049323471 3921009573  961987163 1508970993 2453635748 2870763221
    3624381080  310598401  607225278 1426881987 1925078388 2162078206 2614888103 3248222580
    3835390401 4022224774  264347078  604807628  770255983 1249150122 1555081692 1996064986
    2554220882 2821834349 2952996808 3210313671 3336571891 3584528711  113926993  338241895
     666307205  773529912 1294757372 1396182291 1695183700 1986661051 2177026350 2456956037
    2730485921 2820302411 3259730800 3345764771 3516065817 3600352804 4094571909  275423344
     430227734  506948616  659060556  883997877  958139571 1322822218 1537002063 1747873779
    1955562222 2024104815 2227730452 2361852424 2428436474 2756734187 3204031479 3329325298
)

function sha256_file {
    typeset -a b
    typeset -a w
    typeset val n=0 len bit_len pad_zeros j total off i v15 v2 s0 s1
    typeset a b_ c d e f g hh ch maj t1 t2
    typeset h0=1779033703 h1=3144134277 h2=1013904242 h3=2773480762
    typeset h4=1359893119 h5=2600822924 h6=528734635  h7=1541459225
    typeset mask=4294967295

    for val in $(od -An -vtu1 "$1"); do
        b[n]=$val
        n=$(( n + 1 ))
    done

    len=$n
    bit_len=$(( len * 8 ))
    b[n]=128
    n=$(( n + 1 ))
    pad_zeros=$(( (55 - (len % 64) + 64) % 64 ))
    for (( j = 0; j < pad_zeros; j++ )); do
        b[n]=0
        n=$(( n + 1 ))
    done
    for (( j = 7; j >= 0; j-- )); do
        b[n]=$(( (bit_len >> (j * 8)) & 255 ))
        n=$(( n + 1 ))
    done
    total=$n

    for (( off = 0; off < total; off += 64 )); do
        for (( i = 0; i < 16; i++ )); do
            j=$(( off + i * 4 ))
            w[i]=$(( (b[j] << 24) | (b[j+1] << 16) | (b[j+2] << 8) | b[j+3] ))
        done
        for (( i = 16; i < 64; i++ )); do
            v15=${w[i-15]}
            v2=${w[i-2]}
            s0=$(( (((v15 >> 7) | ((v15 << 25) & mask)) ^ ((v15 >> 18) | ((v15 << 14) & mask)) ^ (v15 >> 3)) & mask ))
            s1=$(( (((v2 >> 17) | ((v2 << 15) & mask)) ^ ((v2 >> 19) | ((v2 << 13) & mask)) ^ (v2 >> 10)) & mask ))
            w[i]=$(( (w[i-16] + s0 + w[i-7] + s1) & mask ))
        done

        a=$h0 b_=$h1 c=$h2 d=$h3 e=$h4 f=$h5 g=$h6 hh=$h7
        for (( i = 0; i < 64; i++ )); do
            s1=$(( (((e >> 6) | ((e << 26) & mask)) ^ ((e >> 11) | ((e << 21) & mask)) ^ ((e >> 25) | ((e << 7) & mask))) & mask ))
            ch=$(( ((e & f) ^ ((e ^ mask) & g)) & mask ))
            t1=$(( (hh + s1 + ch + ROUND_K[i] + w[i]) & mask ))
            s0=$(( (((a >> 2) | ((a << 30) & mask)) ^ ((a >> 13) | ((a << 19) & mask)) ^ ((a >> 22) | ((a << 10) & mask))) & mask ))
            maj=$(( ((a & b_) ^ (a & c) ^ (b_ & c)) & mask ))
            t2=$(( (s0 + maj) & mask ))

            hh=$g; g=$f; f=$e
            e=$(( (d + t1) & mask ))
            d=$c; c=$b_; b_=$a
            a=$(( (t1 + t2) & mask ))
        done

        h0=$(( (h0 + a) & mask )); h1=$(( (h1 + b_) & mask ))
        h2=$(( (h2 + c) & mask )); h3=$(( (h3 + d) & mask ))
        h4=$(( (h4 + e) & mask )); h5=$(( (h5 + f) & mask ))
        h6=$(( (h6 + g) & mask )); h7=$(( (h7 + hh) & mask ))
    done

    printf '%08x%08x%08x%08x%08x%08x%08x%08x' "$h0" "$h1" "$h2" "$h3" "$h4" "$h5" "$h6" "$h7"
}

BUF_FILE=$(mktemp)

if [ "$1" = "-f" ]; then
    if [ -f "$2" ]; then
        cat "$2" > "$BUF_FILE"
    else
        echo "Error: File $2 not found."
        rm "$BUF_FILE"
        exit 1
    fi
elif [ -n "$1" ]; then
    printf '%s' "$1" > "$BUF_FILE"
else
    echo "Usage: $0 <string> | -f <file>"
    rm "$BUF_FILE"
    exit 1
fi

for i in {0..34}; do
    HEX=$(sha256_file "$BUF_FILE")
    SALT="${SALTS[$((i % 10))]}"
    echo "$HEX" | awk -v salt="$SALT" '
    {
        prefix = substr($1, 1, 56)
        suffix = substr($1, 57, 8)
        rev_suffix = ""
        for (j = length(suffix); j > 0; j--) rev_suffix = rev_suffix substr(suffix, j, 1)
        inter = prefix rev_suffix

        l1 = length(inter)
        l2 = length(salt)
        maxL = (l1 > l2 ? l1 : l2)
        for (k = 1; k <= maxL; k++) {
            if (k <= l1) printf "%s", substr(inter, k, 1)
            if (k <= l2) printf "%s", substr(salt, k, 1)
        }
    }' > "$BUF_FILE.new"
    mv "$BUF_FILE.new" "$BUF_FILE"
done

FINAL_HEX=$(sha256_file "$BUF_FILE")
echo "$FINAL_HEX" | awk '
{
    prefix = substr($1, 1, 56)
    suffix = substr($1, 57, 8)
    rev_suffix = ""
    for (j = length(suffix); j > 0; j--) rev_suffix = rev_suffix substr(suffix, j, 1)
    print prefix rev_suffix
}'

rm "$BUF_FILE"
