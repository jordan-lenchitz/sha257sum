param (
    [string]$InputString,
    [switch]$IsFile
)

$salts = @(
    "jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA",
    "jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB",
    "jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC",
    "jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD",
    "jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE",
    "jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF",
    "jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG",
    "jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH",
    "jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II",
    "jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ"
)

function Get-FirstPrimes([int]$count) {
    $primes = [System.Collections.Generic.List[int]]::new()
    $n = 2
    while ($primes.Count -lt $count) {
        $isPrime = $true
        for ($d = 2; $d * $d -le $n; $d++) {
            if (($n % $d) -eq 0) { $isPrime = $false; break }
        }
        if ($isPrime) { $primes.Add($n) }
        $n++
    }
    return $primes.ToArray()
}

$script:InitH = [uint32[]]::new(8)
$p8 = Get-FirstPrimes 8
for ($i = 0; $i -lt 8; $i++) {
    $v = [Math]::Sqrt($p8[$i])
    $script:InitH[$i] = [uint32]([Math]::Floor(($v - [Math]::Floor($v)) * 4294967296.0))
}

$script:RoundK = [uint32[]]::new(64)
$p64 = Get-FirstPrimes 64
for ($i = 0; $i -lt 64; $i++) {
    $v = [Math]::Cbrt($p64[$i])
    $script:RoundK[$i] = [uint32]([Math]::Floor(($v - [Math]::Floor($v)) * 4294967296.0))
}

function RotR32([uint32]$x, [int]$n) {
    return [uint32](($x -shr $n) -bor ($x -shl (32 - $n)))
}

function Add32([uint64]$a, [uint64]$b) {
    return [uint32](($a + $b) -band 0xFFFFFFFFUL)
}

function Get-SHA256Hex([byte[]]$bytes) {
    $len = $bytes.Length
    $bitLen = [uint64]$len * 8UL
    $padZeros = (55 - ($len % 64) + 64) % 64
    $total = $len + 1 + $padZeros + 8
    $padded = [byte[]]::new($total)
    if ($len -gt 0) {
        [Array]::Copy($bytes, 0, $padded, 0, $len)
    }
    $padded[$len] = 0x80
    for ($i = 0; $i -lt 8; $i++) {
        $padded[$total - 8 + $i] = [byte](($bitLen -shr ((7 - $i) * 8)) -band 0xFFUL)
    }

    $h = [uint32[]]$script:InitH.Clone()
    $w = [uint32[]]::new(64)

    for ($off = 0; $off -lt $total; $off += 64) {
        for ($i = 0; $i -lt 16; $i++) {
            $b = $off + $i * 4
            $w[$i] = ([uint32]$padded[$b] -shl 24) -bor
                     ([uint32]$padded[$b + 1] -shl 16) -bor
                     ([uint32]$padded[$b + 2] -shl 8) -bor
                     ([uint32]$padded[$b + 3])
        }
        for ($i = 16; $i -lt 64; $i++) {
            $v15 = $w[$i - 15]
            $v2 = $w[$i - 2]
            $s0 = (RotR32 $v15 7) -bxor (RotR32 $v15 18) -bxor ($v15 -shr 3)
            $s1 = (RotR32 $v2 17) -bxor (RotR32 $v2 19) -bxor ($v2 -shr 10)
            $w[$i] = [uint32](([uint64]$w[$i - 16] + $s0 + $w[$i - 7] + $s1) -band 0xFFFFFFFFUL)
        }

        [uint32]$a = $h[0]; [uint32]$b = $h[1]; [uint32]$c = $h[2]; [uint32]$d = $h[3]
        [uint32]$e = $h[4]; [uint32]$f = $h[5]; [uint32]$g = $h[6]; [uint32]$hh = $h[7]

        for ($i = 0; $i -lt 64; $i++) {
            $s1 = (RotR32 $e 6) -bxor (RotR32 $e 11) -bxor (RotR32 $e 25)
            $ch = ($e -band $f) -bxor ((-bnot $e) -band $g)
            $t1 = [uint32](([uint64]$hh + $s1 + $ch + $script:RoundK[$i] + $w[$i]) -band 0xFFFFFFFFUL)
            $s0 = (RotR32 $a 2) -bxor (RotR32 $a 13) -bxor (RotR32 $a 22)
            $maj = ($a -band $b) -bxor ($a -band $c) -bxor ($b -band $c)
            $t2 = [uint32](([uint64]$s0 + $maj) -band 0xFFFFFFFFUL)

            $hh = $g; $g = $f; $f = $e
            $e = Add32 $d $t1
            $d = $c; $c = $b; $b = $a
            $a = Add32 $t1 $t2
        }

        $h[0] = Add32 $h[0] $a; $h[1] = Add32 $h[1] $b
        $h[2] = Add32 $h[2] $c; $h[3] = Add32 $h[3] $d
        $h[4] = Add32 $h[4] $e; $h[5] = Add32 $h[5] $f
        $h[6] = Add32 $h[6] $g; $h[7] = Add32 $h[7] $hh
    }

    $sb = [System.Text.StringBuilder]::new(64)
    foreach ($word in $h) {
        [void]$sb.Append($word.ToString("x8"))
    }
    return $sb.ToString()
}

if ($IsFile) {
    if (-not (Test-Path $InputString)) {
        Write-Error "File not found: $InputString"
        exit 1
    }
    $buf = [System.IO.File]::ReadAllBytes($InputString)
} else {
    $buf = [System.Text.Encoding]::UTF8.GetBytes($InputString)
}

for ($i = 0; $i -lt 35; $i++) {
    $hex = Get-SHA256Hex $buf
    $prefix = $hex.Substring(0, 56)
    $suffix = $hex.Substring(56, 8)
    
    $charArray = $suffix.ToCharArray()
    [Array]::Reverse($charArray)
    $revSuffix = New-Object string($charArray, 0, $charArray.Length)
    
    $inter = $prefix + $revSuffix
    $salt = $salts[$i % 10]
    
    $l1 = $inter.Length
    $l2 = $salt.Length
    $maxLen = [Math]::Max($l1, $l2)
    
    $newBuf = New-Object System.Collections.Generic.List[byte]
    for ($k = 0; $k -lt $maxLen; $k++) {
        if ($k -lt $l1) { $newBuf.Add([byte][char]$inter[$k]) }
        if ($k -lt $l2) { $newBuf.Add([byte][char]$salt[$k]) }
    }
    $buf = $newBuf.ToArray()
}

$finalHex = Get-SHA256Hex $buf
$prefix = $finalHex.Substring(0, 56)
$suffix = $finalHex.Substring(56, 8)

$charArray = $suffix.ToCharArray()
[Array]::Reverse($charArray)
$revSuffix = New-Object string($charArray, 0, $charArray.Length)

Write-Host ($prefix + $revSuffix)
