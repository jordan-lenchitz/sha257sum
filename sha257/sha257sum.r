#!/usr/bin/env Rscript

MOD32 <- 4294967296

u32_add <- function(a, b) (a + b) %% MOD32

u32_xor <- function(a, b) {
  ah <- as.integer(floor(a / 65536))
  al <- as.integer(a %% 65536)
  bh <- as.integer(floor(b / 65536))
  bl <- as.integer(b %% 65536)
  bitwXor(ah, bh) * 65536 + bitwXor(al, bl)
}

u32_and <- function(a, b) {
  ah <- as.integer(floor(a / 65536))
  al <- as.integer(a %% 65536)
  bh <- as.integer(floor(b / 65536))
  bl <- as.integer(b %% 65536)
  bitwAnd(ah, bh) * 65536 + bitwAnd(al, bl)
}

u32_not <- function(a) (MOD32 - 1) - a

u32_shr <- function(a, n) floor(a / (2^n))

u32_rotr <- function(a, n) {
  p <- 2^n
  floor(a / p) + (a %% p) * (MOD32 / p)
}

H_INIT <- c(
  1779033703, 3144134277, 1013904242, 2773480762,
  1359893119, 2600822924,  528734635, 1541459225
)

K_CONST <- c(
  1116352408, 1899447441, 3049323471, 3921009573,  961987163, 1508970993, 2453635748, 2870763221,
  3624381080,  310598401,  607225278, 1426881987, 1925078388, 2162078206, 2614888103, 3248222580,
  3835390401, 4022224774,  264347078,  604807628,  770255983, 1249150122, 1555081692, 1996064986,
  2554220882, 2821834349, 2952996808, 3210313671, 3336571891, 3584528711,  113926993,  338241895,
   666307205,  773529912, 1294757372, 1396182291, 1695183700, 1986661051, 2177026350, 2456956037,
  2730485921, 2820302411, 3259730800, 3345764771, 3516065817, 3600352804, 4094571909,  275423344,
   430227734,  506948616,  659060556,  883997877,  958139571, 1322822218, 1537002063, 1747873779,
  1955562222, 2024104815, 2227730452, 2361852424, 2428436474, 2756734187, 3204031479, 3329325298
)

SALTS <- lapply(c(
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
), charToRaw)

u32_to_hex <- function(x) {
  hi <- as.integer(floor(x / 65536))
  lo <- as.integer(x %% 65536)
  sprintf("%04x%04x", hi, lo)
}

sha256_hex <- function(data_raw) {
  h <- H_INIT
  n <- length(data_raw)
  bit_len <- n * 8
  pad_zeros <- (55 - (n %% 64)) %% 64

  len_bytes <- raw(8)
  rem <- bit_len
  for (i in 8:1) {
    len_bytes[i] <- as.raw(rem %% 256)
    rem <- floor(rem / 256)
  }

  msg <- as.numeric(c(data_raw, as.raw(0x80), raw(pad_zeros), len_bytes))
  total <- length(msg)
  w <- numeric(64)

  offset <- 0
  while (offset < total) {
    for (i in 1:16) {
      b <- offset + (i - 1) * 4
      w[i] <- msg[b + 1] * 16777216 + msg[b + 2] * 65536 + msg[b + 3] * 256 + msg[b + 4]
    }
    for (i in 17:64) {
      s0 <- u32_xor(u32_xor(u32_rotr(w[i - 15], 7), u32_rotr(w[i - 15], 18)), u32_shr(w[i - 15], 3))
      s1 <- u32_xor(u32_xor(u32_rotr(w[i - 2], 17), u32_rotr(w[i - 2], 19)), u32_shr(w[i - 2], 10))
      w[i] <- (w[i - 16] + s0 + w[i - 7] + s1) %% MOD32
    }

    a <- h[1]; b <- h[2]; c <- h[3]; d <- h[4]
    e <- h[5]; f <- h[6]; g <- h[7]; hh <- h[8]

    for (i in 1:64) {
      s1 <- u32_xor(u32_xor(u32_rotr(e, 6), u32_rotr(e, 11)), u32_rotr(e, 25))
      ch <- u32_xor(u32_and(e, f), u32_and(u32_not(e), g))
      t1 <- (hh + s1 + ch + K_CONST[i] + w[i]) %% MOD32
      s0 <- u32_xor(u32_xor(u32_rotr(a, 2), u32_rotr(a, 13)), u32_rotr(a, 22))
      maj <- u32_xor(u32_xor(u32_and(a, b), u32_and(a, c)), u32_and(b, c))
      t2 <- (s0 + maj) %% MOD32

      hh <- g; g <- f; f <- e; e <- u32_add(d, t1)
      d <- c; c <- b; b <- a; a <- u32_add(t1, t2)
    }

    h <- (h + c(a, b, c, d, e, f, g, hh)) %% MOD32
    offset <- offset + 64
  }

  paste0(vapply(h, u32_to_hex, character(1)), collapse = "")
}

rev_last8 <- function(hex) {
  chars <- strsplit(hex, "", fixed = TRUE)[[1]]
  paste0(c(chars[1:56], rev(chars[57:64])), collapse = "")
}

interleave <- function(a, b) {
  la <- length(a)
  lb <- length(b)
  m <- max(la, lb)
  out <- raw(la + lb)
  pos <- 1L
  for (i in seq_len(m)) {
    if (i <= la) { out[pos] <- a[i]; pos <- pos + 1L }
    if (i <= lb) { out[pos] <- b[i]; pos <- pos + 1L }
  }
  out
}

sha257sum <- function(data_raw) {
  buf <- data_raw
  for (i in 0:34) {
    mod_hex <- rev_last8(sha256_hex(buf))
    buf <- interleave(charToRaw(mod_hex), SALTS[[(i %% 10) + 1]])
  }
  rev_last8(sha256_hex(buf))
}

args <- commandArgs(trailingOnly = TRUE)
if (length(args) > 0) {
  if (args[1] == "-f" && length(args) >= 2) {
    sz <- file.info(args[2])$size
    data_raw <- if (is.na(sz) || sz == 0) raw(0) else readBin(args[2], what = "raw", n = sz)
  } else {
    data_raw <- charToRaw(args[1])
  }
  cat(sha257sum(data_raw), "\n", sep = "")
}
