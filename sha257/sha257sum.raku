#!/usr/bin/env raku
use v6.d;

constant MASK32 = 0xFFFFFFFF;

constant @H-INIT = (
    0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
    0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
);

constant @K-CONST = (
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
);

constant @SALTS = (
    'jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA',
    'jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB',
    'jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC',
    'jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD',
    'jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE',
    'jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF',
    'jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG',
    'jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH',
    'jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II',
    'jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ'
).map(*.encode('ascii'));

sub rotr(Int $x, Int $n --> Int) {
    (($x +> $n) +| ($x +< (32 - $n))) +& MASK32
}

sub sha256-hex(Blob $data --> Str) {
    my @h = @H-INIT;
    my $len = $data.elems;
    my $bit-len = $len * 8;
    my $pad-zeros = (55 - ($len % 64)) % 64;

    my $msg = Buf.new($data);
    $msg.push(0x80);
    $msg.push(0) for ^$pad-zeros;
    for 7, 6 ... 0 -> $i {
        $msg.push(($bit-len +> ($i * 8)) +& 0xFF);
    }

    my int $total = $msg.elems;
    my @w = 0 xx 64;

    loop (my int $offset = 0; $offset < $total; $offset += 64) {
        for ^16 -> $i {
            my $base = $offset + $i * 4;
            @w[$i] = ($msg[$base] +< 24)
                  +| ($msg[$base + 1] +< 16)
                  +| ($msg[$base + 2] +< 8)
                  +| $msg[$base + 3];
        }
        for 16..63 -> $i {
            my $w15 = @w[$i - 15];
            my $w2 = @w[$i - 2];
            my $s0 = rotr($w15, 7) +^ rotr($w15, 18) +^ ($w15 +> 3);
            my $s1 = rotr($w2, 17) +^ rotr($w2, 19) +^ ($w2 +> 10);
            @w[$i] = (@w[$i - 16] + $s0 + @w[$i - 7] + $s1) +& MASK32;
        }

        my ($a, $b, $c, $d, $e, $f, $g, $hh) = @h;

        for ^64 -> $i {
            my $s1 = rotr($e, 6) +^ rotr($e, 11) +^ rotr($e, 25);
            my $ch = ($e +& $f) +^ ((MASK32 +^ $e) +& $g);
            my $t1 = ($hh + $s1 + $ch + @K-CONST[$i] + @w[$i]) +& MASK32;
            my $s0 = rotr($a, 2) +^ rotr($a, 13) +^ rotr($a, 22);
            my $maj = ($a +& $b) +^ ($a +& $c) +^ ($b +& $c);
            my $t2 = ($s0 + $maj) +& MASK32;

            $hh = $g; $g = $f; $f = $e; $e = ($d + $t1) +& MASK32;
            $d = $c; $c = $b; $b = $a; $a = ($t1 + $t2) +& MASK32;
        }

        @h[0] = (@h[0] + $a) +& MASK32;
        @h[1] = (@h[1] + $b) +& MASK32;
        @h[2] = (@h[2] + $c) +& MASK32;
        @h[3] = (@h[3] + $d) +& MASK32;
        @h[4] = (@h[4] + $e) +& MASK32;
        @h[5] = (@h[5] + $f) +& MASK32;
        @h[6] = (@h[6] + $g) +& MASK32;
        @h[7] = (@h[7] + $hh) +& MASK32;
    }

    @h.map({ sprintf('%08x', $_) }).join
}

sub reverse-last8(Str $hex --> Str) {
    $hex.substr(0, 56) ~ $hex.substr(56, 8).flip
}

sub interleave(Blob $a, Blob $b --> Buf) {
    my $la = $a.elems;
    my $lb = $b.elems;
    my $max-len = $la max $lb;
    my $out = Buf.new;
    for ^$max-len -> $i {
        $out.push($a[$i]) if $i < $la;
        $out.push($b[$i]) if $i < $lb;
    }
    $out
}

sub sha257sum(Blob $data --> Str) {
    my Blob $buf = $data;
    for ^35 -> $i {
        my $mod = reverse-last8(sha256-hex($buf));
        $buf = interleave($mod.encode('ascii'), @SALTS[$i % 10]);
    }
    reverse-last8(sha256-hex($buf))
}

if @*ARGS.elems > 0 {
    my Blob $data = (@*ARGS[0] eq '-f' && @*ARGS.elems >= 2)
        ?? slurp(@*ARGS[1], :bin)
        !! @*ARGS[0].encode('utf-8');
    say sha257sum($data);
}
