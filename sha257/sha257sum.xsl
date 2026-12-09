<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="text" encoding="UTF-8"/>
  <xsl:param name="input_hex" select="''"/>

  <xsl:variable name="HEX" select="'0123456789abcdef'"/>
  <xsl:variable name="ASCII"> !"#$%&amp;'()*+,-./0123456789:;&lt;=&gt;?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\]^_`abcdefghijklmnopqrstuvwxyz{|}~</xsl:variable>

  <!-- 16x16 nibble lookup tables for XOR and AND (256 chars each) -->
  <xsl:variable name="XOR_TBL" select="concat(
    '0123456789abcdef','1032547698badcfe','23016745ab89efcd','32107654ba98fedc',
    '45670123cdef89ab','54761032dcfe98ba','67452301efcdab89','76543210fedcba98',
    '89abcdef01234567','98badcfe10325476','ab89efcd23016745','ba98fedc32107654',
    'cdef89ab45670123','dcfe98ba54761032','efcdab8967452301','fedcba9876543210')"/>

  <xsl:variable name="AND_TBL" select="concat(
    '0000000000000000','0101010101010101','0022002200220022','0123012301230123',
    '0000444400004444','0101454501014545','0022446600224466','0123456701234567',
    '0000000088888888','0101010189898989','0022002288aa88aa','0123012389ab89ab',
    '000044448888cccc','010145458989cdcd','0022446688aaccee','0123456789abcdef')"/>

  <xsl:variable name="H_INIT" select="'6a09e667bb67ae853c6ef372a54ff53a510e527f9b05688c1f83d9ab5be0cd19'"/>

  <xsl:variable name="K_HEX" select="concat(
    '428a2f9871374491b5c0fbcfe9b5dba53956c25b59f111f1923f82a4ab1c5ed5',
    'd807aa9812835b01243185be550c7dc372be5d7480deb1fe9bdc06a7c19bf174',
    'e49b69c1efbe47860fc19dc6240ca1cc2de92c6f4a7484aa5cb0a9dc76f988da',
    '983e5152a831c66db00327c8bf597fc7c6e00bf3d5a7914706ca635114292967',
    '27b70a852e1b21384d2c6dfc53380d13650a7354766a0abb81c2c92e92722c85',
    'a2bfe8a1a81a664bc24b8b70c76c51a3d192e819d6990624f40e3585106aa070',
    '19a4c1161e376c082748774c34b0bcb5391c0cb34ed8aa4a5b9cca4f682e6ff3',
    '748f82ee78a5636f84c878148cc7020890befffaa4506cebbef9a3f7c67178f2')"/>

  <!-- Convert 8-char hex word to 32-bit unsigned integer -->
  <xsl:template name="hex2u32">
    <xsl:param name="h"/>
    <xsl:value-of select="format-number(
      string-length(substring-before($HEX, substring($h, 1, 1))) * 268435456 +
      string-length(substring-before($HEX, substring($h, 2, 1))) * 16777216 +
      string-length(substring-before($HEX, substring($h, 3, 1))) * 1048576 +
      string-length(substring-before($HEX, substring($h, 4, 1))) * 65536 +
      string-length(substring-before($HEX, substring($h, 5, 1))) * 4096 +
      string-length(substring-before($HEX, substring($h, 6, 1))) * 256 +
      string-length(substring-before($HEX, substring($h, 7, 1))) * 16 +
      string-length(substring-before($HEX, substring($h, 8, 1))), '0')"/>
  </xsl:template>

  <!-- Convert 32-bit unsigned integer to 8-char hex word -->
  <xsl:template name="u32tohex">
    <xsl:param name="v"/>
    <xsl:variable name="u" select="$v mod 4294967296"/>
    <xsl:value-of select="concat(
      substring($HEX, floor($u div 268435456) mod 16 + 1, 1),
      substring($HEX, floor($u div 16777216) mod 16 + 1, 1),
      substring($HEX, floor($u div 1048576) mod 16 + 1, 1),
      substring($HEX, floor($u div 65536) mod 16 + 1, 1),
      substring($HEX, floor($u div 4096) mod 16 + 1, 1),
      substring($HEX, floor($u div 256) mod 16 + 1, 1),
      substring($HEX, floor($u div 16) mod 16 + 1, 1),
      substring($HEX, ($u mod 16) + 1, 1))"/>
  </xsl:template>

  <!-- Bitwise XOR on two 8-char hex words -->
  <xsl:template name="xor_hex">
    <xsl:param name="a"/>
    <xsl:param name="b"/>
    <xsl:value-of select="concat(
      substring($XOR_TBL, string-length(substring-before($HEX, substring($a,1,1)))*16 + string-length(substring-before($HEX, substring($b,1,1))) + 1, 1),
      substring($XOR_TBL, string-length(substring-before($HEX, substring($a,2,1)))*16 + string-length(substring-before($HEX, substring($b,2,1))) + 1, 1),
      substring($XOR_TBL, string-length(substring-before($HEX, substring($a,3,1)))*16 + string-length(substring-before($HEX, substring($b,3,1))) + 1, 1),
      substring($XOR_TBL, string-length(substring-before($HEX, substring($a,4,1)))*16 + string-length(substring-before($HEX, substring($b,4,1))) + 1, 1),
      substring($XOR_TBL, string-length(substring-before($HEX, substring($a,5,1)))*16 + string-length(substring-before($HEX, substring($b,5,1))) + 1, 1),
      substring($XOR_TBL, string-length(substring-before($HEX, substring($a,6,1)))*16 + string-length(substring-before($HEX, substring($b,6,1))) + 1, 1),
      substring($XOR_TBL, string-length(substring-before($HEX, substring($a,7,1)))*16 + string-length(substring-before($HEX, substring($b,7,1))) + 1, 1),
      substring($XOR_TBL, string-length(substring-before($HEX, substring($a,8,1)))*16 + string-length(substring-before($HEX, substring($b,8,1))) + 1, 1))"/>
  </xsl:template>

  <!-- Bitwise AND on two 8-char hex words -->
  <xsl:template name="and_hex">
    <xsl:param name="a"/>
    <xsl:param name="b"/>
    <xsl:value-of select="concat(
      substring($AND_TBL, string-length(substring-before($HEX, substring($a,1,1)))*16 + string-length(substring-before($HEX, substring($b,1,1))) + 1, 1),
      substring($AND_TBL, string-length(substring-before($HEX, substring($a,2,1)))*16 + string-length(substring-before($HEX, substring($b,2,1))) + 1, 1),
      substring($AND_TBL, string-length(substring-before($HEX, substring($a,3,1)))*16 + string-length(substring-before($HEX, substring($b,3,1))) + 1, 1),
      substring($AND_TBL, string-length(substring-before($HEX, substring($a,4,1)))*16 + string-length(substring-before($HEX, substring($b,4,1))) + 1, 1),
      substring($AND_TBL, string-length(substring-before($HEX, substring($a,5,1)))*16 + string-length(substring-before($HEX, substring($b,5,1))) + 1, 1),
      substring($AND_TBL, string-length(substring-before($HEX, substring($a,6,1)))*16 + string-length(substring-before($HEX, substring($b,6,1))) + 1, 1),
      substring($AND_TBL, string-length(substring-before($HEX, substring($a,7,1)))*16 + string-length(substring-before($HEX, substring($b,7,1))) + 1, 1),
      substring($AND_TBL, string-length(substring-before($HEX, substring($a,8,1)))*16 + string-length(substring-before($HEX, substring($b,8,1))) + 1, 1))"/>
  </xsl:template>

  <!-- Rotate right by n bits on numeric u32, returning 8-char hex -->
  <xsl:template name="rotr_hex">
    <xsl:param name="v"/>
    <xsl:param name="p"/>
    <xsl:call-template name="u32tohex">
      <xsl:with-param name="v" select="floor($v div $p) + ($v mod $p) * (4294967296 div $p)"/>
    </xsl:call-template>
  </xsl:template>

  <!-- Expand W[0..15] (128 hex chars) to W[0..63] (512 hex chars) -->
  <xsl:template name="expand_w">
    <xsl:param name="w"/>
    <xsl:param name="i" select="16"/>
    <xsl:choose>
      <xsl:when test="$i = 64"><xsl:value-of select="$w"/></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="w16"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($w, ($i - 16)*8 + 1, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="w15"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($w, ($i - 15)*8 + 1, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="w7"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($w, ($i - 7)*8 + 1, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="w2"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($w, ($i - 2)*8 + 1, 8)"/></xsl:call-template></xsl:variable>

        <xsl:variable name="r7"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$w15"/><xsl:with-param name="p" select="128"/></xsl:call-template></xsl:variable>
        <xsl:variable name="r18"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$w15"/><xsl:with-param name="p" select="262144"/></xsl:call-template></xsl:variable>
        <xsl:variable name="sh3"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="floor($w15 div 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s0a"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$r7"/><xsl:with-param name="b" select="$r18"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s0h"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$s0a"/><xsl:with-param name="b" select="$sh3"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s0"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="$s0h"/></xsl:call-template></xsl:variable>

        <xsl:variable name="r17"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$w2"/><xsl:with-param name="p" select="131072"/></xsl:call-template></xsl:variable>
        <xsl:variable name="r19"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$w2"/><xsl:with-param name="p" select="524288"/></xsl:call-template></xsl:variable>
        <xsl:variable name="sh10"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="floor($w2 div 1024)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s1a"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$r17"/><xsl:with-param name="b" select="$r19"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s1h"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$s1a"/><xsl:with-param name="b" select="$sh10"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s1"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="$s1h"/></xsl:call-template></xsl:variable>

        <xsl:variable name="wn">
          <xsl:call-template name="u32tohex">
            <xsl:with-param name="v" select="($w16 + $s0 + $w7 + $s1) mod 4294967296"/>
          </xsl:call-template>
        </xsl:variable>
        <xsl:call-template name="expand_w">
          <xsl:with-param name="w" select="concat($w, $wn)"/>
          <xsl:with-param name="i" select="$i + 1"/>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- 64-step SHA-256 compression -->
  <xsl:template name="compress">
    <xsl:param name="w"/>
    <xsl:param name="i" select="0"/>
    <xsl:param name="a"/><xsl:param name="b"/><xsl:param name="c"/><xsl:param name="d"/>
    <xsl:param name="e"/><xsl:param name="f"/><xsl:param name="g"/><xsl:param name="hh"/>
    <xsl:param name="h0"/><xsl:param name="h1"/><xsl:param name="h2"/><xsl:param name="h3"/>
    <xsl:param name="h4"/><xsl:param name="h5"/><xsl:param name="h6"/><xsl:param name="h7"/>
    <xsl:choose>
      <xsl:when test="$i = 64">
        <xsl:call-template name="u32tohex"><xsl:with-param name="v" select="($h0 + $a) mod 4294967296"/></xsl:call-template>
        <xsl:call-template name="u32tohex"><xsl:with-param name="v" select="($h1 + $b) mod 4294967296"/></xsl:call-template>
        <xsl:call-template name="u32tohex"><xsl:with-param name="v" select="($h2 + $c) mod 4294967296"/></xsl:call-template>
        <xsl:call-template name="u32tohex"><xsl:with-param name="v" select="($h3 + $d) mod 4294967296"/></xsl:call-template>
        <xsl:call-template name="u32tohex"><xsl:with-param name="v" select="($h4 + $e) mod 4294967296"/></xsl:call-template>
        <xsl:call-template name="u32tohex"><xsl:with-param name="v" select="($h5 + $f) mod 4294967296"/></xsl:call-template>
        <xsl:call-template name="u32tohex"><xsl:with-param name="v" select="($h6 + $g) mod 4294967296"/></xsl:call-template>
        <xsl:call-template name="u32tohex"><xsl:with-param name="v" select="($h7 + $hh) mod 4294967296"/></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="eh"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="$e"/></xsl:call-template></xsl:variable>
        <xsl:variable name="fh"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="$f"/></xsl:call-template></xsl:variable>
        <xsl:variable name="gh"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="$g"/></xsl:call-template></xsl:variable>
        <xsl:variable name="neh"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="4294967295 - $e"/></xsl:call-template></xsl:variable>

        <xsl:variable name="er6"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$e"/><xsl:with-param name="p" select="64"/></xsl:call-template></xsl:variable>
        <xsl:variable name="er11"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$e"/><xsl:with-param name="p" select="2048"/></xsl:call-template></xsl:variable>
        <xsl:variable name="er25"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$e"/><xsl:with-param name="p" select="33554432"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s1a"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$er6"/><xsl:with-param name="b" select="$er11"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s1h"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$s1a"/><xsl:with-param name="b" select="$er25"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s1"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="$s1h"/></xsl:call-template></xsl:variable>

        <xsl:variable name="ef"><xsl:call-template name="and_hex"><xsl:with-param name="a" select="$eh"/><xsl:with-param name="b" select="$fh"/></xsl:call-template></xsl:variable>
        <xsl:variable name="neg"><xsl:call-template name="and_hex"><xsl:with-param name="a" select="$neh"/><xsl:with-param name="b" select="$gh"/></xsl:call-template></xsl:variable>
        <xsl:variable name="chh"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$ef"/><xsl:with-param name="b" select="$neg"/></xsl:call-template></xsl:variable>
        <xsl:variable name="ch"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="$chh"/></xsl:call-template></xsl:variable>

        <xsl:variable name="ki"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($K_HEX, $i*8 + 1, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="wi"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($w, $i*8 + 1, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="t1" select="($hh + $s1 + $ch + $ki + $wi) mod 4294967296"/>

        <xsl:variable name="ah"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="$a"/></xsl:call-template></xsl:variable>
        <xsl:variable name="bh"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="$b"/></xsl:call-template></xsl:variable>
        <xsl:variable name="ch2"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="$c"/></xsl:call-template></xsl:variable>

        <xsl:variable name="ar2"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$a"/><xsl:with-param name="p" select="4"/></xsl:call-template></xsl:variable>
        <xsl:variable name="ar13"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$a"/><xsl:with-param name="p" select="8192"/></xsl:call-template></xsl:variable>
        <xsl:variable name="ar22"><xsl:call-template name="rotr_hex"><xsl:with-param name="v" select="$a"/><xsl:with-param name="p" select="4194304"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s0a"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$ar2"/><xsl:with-param name="b" select="$ar13"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s0h"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$s0a"/><xsl:with-param name="b" select="$ar22"/></xsl:call-template></xsl:variable>
        <xsl:variable name="s0"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="$s0h"/></xsl:call-template></xsl:variable>

        <xsl:variable name="ab"><xsl:call-template name="and_hex"><xsl:with-param name="a" select="$ah"/><xsl:with-param name="b" select="$bh"/></xsl:call-template></xsl:variable>
        <xsl:variable name="ac"><xsl:call-template name="and_hex"><xsl:with-param name="a" select="$ah"/><xsl:with-param name="b" select="$ch2"/></xsl:call-template></xsl:variable>
        <xsl:variable name="bc"><xsl:call-template name="and_hex"><xsl:with-param name="a" select="$bh"/><xsl:with-param name="b" select="$ch2"/></xsl:call-template></xsl:variable>
        <xsl:variable name="ma1"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$ab"/><xsl:with-param name="b" select="$ac"/></xsl:call-template></xsl:variable>
        <xsl:variable name="majh"><xsl:call-template name="xor_hex"><xsl:with-param name="a" select="$ma1"/><xsl:with-param name="b" select="$bc"/></xsl:call-template></xsl:variable>
        <xsl:variable name="maj"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="$majh"/></xsl:call-template></xsl:variable>

        <xsl:variable name="t2" select="($s0 + $maj) mod 4294967296"/>

        <xsl:call-template name="compress">
          <xsl:with-param name="w" select="$w"/>
          <xsl:with-param name="i" select="$i + 1"/>
          <xsl:with-param name="a" select="($t1 + $t2) mod 4294967296"/>
          <xsl:with-param name="b" select="$a"/>
          <xsl:with-param name="c" select="$b"/>
          <xsl:with-param name="d" select="$c"/>
          <xsl:with-param name="e" select="($d + $t1) mod 4294967296"/>
          <xsl:with-param name="f" select="$e"/>
          <xsl:with-param name="g" select="$f"/>
          <xsl:with-param name="hh" select="$g"/>
          <xsl:with-param name="h0" select="$h0"/><xsl:with-param name="h1" select="$h1"/>
          <xsl:with-param name="h2" select="$h2"/><xsl:with-param name="h3" select="$h3"/>
          <xsl:with-param name="h4" select="$h4"/><xsl:with-param name="h5" select="$h5"/>
          <xsl:with-param name="h6" select="$h6"/><xsl:with-param name="h7" select="$h7"/>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Process all 128-hex-char (64-byte) blocks -->
  <xsl:template name="process_blocks">
    <xsl:param name="msg"/>
    <xsl:param name="h"/>
    <xsl:choose>
      <xsl:when test="string-length($msg) = 0"><xsl:value-of select="$h"/></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="w">
          <xsl:call-template name="expand_w">
            <xsl:with-param name="w" select="substring($msg, 1, 128)"/>
          </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="h0"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($h, 1, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="h1"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($h, 9, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="h2"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($h, 17, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="h3"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($h, 25, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="h4"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($h, 33, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="h5"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($h, 41, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="h6"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($h, 49, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="h7"><xsl:call-template name="hex2u32"><xsl:with-param name="h" select="substring($h, 57, 8)"/></xsl:call-template></xsl:variable>
        <xsl:variable name="nh">
          <xsl:call-template name="compress">
            <xsl:with-param name="w" select="$w"/>
            <xsl:with-param name="a" select="$h0"/><xsl:with-param name="b" select="$h1"/>
            <xsl:with-param name="c" select="$h2"/><xsl:with-param name="d" select="$h3"/>
            <xsl:with-param name="e" select="$h4"/><xsl:with-param name="f" select="$h5"/>
            <xsl:with-param name="g" select="$h6"/><xsl:with-param name="hh" select="$h7"/>
            <xsl:with-param name="h0" select="$h0"/><xsl:with-param name="h1" select="$h1"/>
            <xsl:with-param name="h2" select="$h2"/><xsl:with-param name="h3" select="$h3"/>
            <xsl:with-param name="h4" select="$h4"/><xsl:with-param name="h5" select="$h5"/>
            <xsl:with-param name="h6" select="$h6"/><xsl:with-param name="h7" select="$h7"/>
          </xsl:call-template>
        </xsl:variable>
        <xsl:call-template name="process_blocks">
          <xsl:with-param name="msg" select="substring($msg, 129)"/>
          <xsl:with-param name="h" select="$nh"/>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="zeros">
    <xsl:param name="n"/>
    <xsl:if test="$n &gt; 0">
      <xsl:text>00</xsl:text>
      <xsl:call-template name="zeros"><xsl:with-param name="n" select="$n - 1"/></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template name="sha256_hex">
    <xsl:param name="data_hex"/>
    <xsl:variable name="len" select="string-length($data_hex) div 2"/>
    <xsl:variable name="pad_zeros" select="(55 - ($len mod 64) + 64) mod 64"/>
    <xsl:variable name="bit_len" select="$len * 8"/>
    <xsl:variable name="z"><xsl:call-template name="zeros"><xsl:with-param name="n" select="$pad_zeros"/></xsl:call-template></xsl:variable>
    <xsl:variable name="hi"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="floor($bit_len div 4294967296)"/></xsl:call-template></xsl:variable>
    <xsl:variable name="lo"><xsl:call-template name="u32tohex"><xsl:with-param name="v" select="$bit_len mod 4294967296"/></xsl:call-template></xsl:variable>
    <xsl:call-template name="process_blocks">
      <xsl:with-param name="msg" select="concat($data_hex, '80', $z, $hi, $lo)"/>
      <xsl:with-param name="h" select="$H_INIT"/>
    </xsl:call-template>
  </xsl:template>

  <xsl:template name="rev_last8">
    <xsl:param name="h"/>
    <xsl:value-of select="concat(
      substring($h, 1, 56),
      substring($h, 64, 1), substring($h, 63, 1), substring($h, 62, 1), substring($h, 61, 1),
      substring($h, 60, 1), substring($h, 59, 1), substring($h, 58, 1), substring($h, 57, 1))"/>
  </xsl:template>

  <xsl:template name="str2hex">
    <xsl:param name="s"/>
    <xsl:if test="string-length($s) &gt; 0">
      <xsl:variable name="code" select="string-length(substring-before($ASCII, substring($s, 1, 1))) + 32"/>
      <xsl:value-of select="concat(substring($HEX, floor($code div 16) + 1, 1), substring($HEX, ($code mod 16) + 1, 1))"/>
      <xsl:call-template name="str2hex"><xsl:with-param name="s" select="substring($s, 2)"/></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template name="interleave_hex">
    <xsl:param name="a"/>
    <xsl:param name="b"/>
    <xsl:if test="string-length($a) &gt; 0 or string-length($b) &gt; 0">
      <xsl:if test="string-length($a) &gt; 0"><xsl:value-of select="substring($a, 1, 2)"/></xsl:if>
      <xsl:if test="string-length($b) &gt; 0"><xsl:value-of select="substring($b, 1, 2)"/></xsl:if>
      <xsl:call-template name="interleave_hex">
        <xsl:with-param name="a" select="substring($a, 3)"/>
        <xsl:with-param name="b" select="substring($b, 3)"/>
      </xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template name="get_salt">
    <xsl:param name="idx"/>
    <xsl:choose>
      <xsl:when test="$idx = 0">jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA</xsl:when>
      <xsl:when test="$idx = 1">jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB</xsl:when>
      <xsl:when test="$idx = 2">jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC</xsl:when>
      <xsl:when test="$idx = 3">jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD</xsl:when>
      <xsl:when test="$idx = 4">jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE</xsl:when>
      <xsl:when test="$idx = 5">jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF</xsl:when>
      <xsl:when test="$idx = 6">jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG</xsl:when>
      <xsl:when test="$idx = 7">jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH</xsl:when>
      <xsl:when test="$idx = 8">jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II</xsl:when>
      <xsl:otherwise>jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="sha257_rounds">
    <xsl:param name="buf_hex"/>
    <xsl:param name="round" select="0"/>
    <xsl:variable name="h"><xsl:call-template name="sha256_hex"><xsl:with-param name="data_hex" select="$buf_hex"/></xsl:call-template></xsl:variable>
    <xsl:variable name="mod"><xsl:call-template name="rev_last8"><xsl:with-param name="h" select="$h"/></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="$round = 35"><xsl:value-of select="$mod"/></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="mod_hex"><xsl:call-template name="str2hex"><xsl:with-param name="s" select="$mod"/></xsl:call-template></xsl:variable>
        <xsl:variable name="salt_str"><xsl:call-template name="get_salt"><xsl:with-param name="idx" select="$round mod 10"/></xsl:call-template></xsl:variable>
        <xsl:variable name="salt_hex"><xsl:call-template name="str2hex"><xsl:with-param name="s" select="$salt_str"/></xsl:call-template></xsl:variable>
        <xsl:variable name="next_buf">
          <xsl:call-template name="interleave_hex">
            <xsl:with-param name="a" select="$mod_hex"/>
            <xsl:with-param name="b" select="$salt_hex"/>
          </xsl:call-template>
        </xsl:variable>
        <xsl:call-template name="sha257_rounds">
          <xsl:with-param name="buf_hex" select="$next_buf"/>
          <xsl:with-param name="round" select="$round + 1"/>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="/">
    <xsl:call-template name="sha257_rounds">
      <xsl:with-param name="buf_hex" select="translate($input_hex, 'ABCDEF', 'abcdef')"/>
    </xsl:call-template>
    <xsl:text>&#10;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
