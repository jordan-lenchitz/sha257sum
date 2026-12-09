import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

const List<int> hInit = [
  0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
  0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
];

const List<int> kConst = [
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
];

const List<String> saltStrings = [
  'jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA',
  'jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB',
  'jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC',
  'jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD',
  'jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE',
  'jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF',
  'jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG',
  'jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH',
  'jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II',
  'jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ',
];

int rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & 0xffffffff;

String sha256Hex(Uint8List data) {
  final h = List<int>.from(hInit);
  final len = data.length;
  final bitLen = len * 8;
  final padZeros = (55 - (len % 64) + 64) % 64;
  final total = len + 1 + padZeros + 8;

  final msg = Uint8List(total);
  msg.setRange(0, len, data);
  msg[len] = 0x80;
  for (int i = 0; i < 8; i++) {
    msg[total - 8 + i] = (bitLen >> (56 - i * 8)) & 0xff;
  }

  final w = List<int>.filled(64, 0);
  for (int offset = 0; offset < total; offset += 64) {
    for (int i = 0; i < 16; i++) {
      final base = offset + i * 4;
      w[i] = (msg[base] << 24) |
          (msg[base + 1] << 16) |
          (msg[base + 2] << 8) |
          msg[base + 3];
    }
    for (int i = 16; i < 64; i++) {
      final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
      final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }

    int a = h[0], b = h[1], c = h[2], d = h[3];
    int e = h[4], f = h[5], g = h[6], hh = h[7];

    for (int i = 0; i < 64; i++) {
      final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final ch = (e & f) ^ ((~e & 0xffffffff) & g);
      final t1 = (hh + s1 + ch + kConst[i] + w[i]) & 0xffffffff;
      final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final t2 = (s0 + maj) & 0xffffffff;

      hh = g;
      g = f;
      f = e;
      e = (d + t1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & 0xffffffff;
    }

    h[0] = (h[0] + a) & 0xffffffff;
    h[1] = (h[1] + b) & 0xffffffff;
    h[2] = (h[2] + c) & 0xffffffff;
    h[3] = (h[3] + d) & 0xffffffff;
    h[4] = (h[4] + e) & 0xffffffff;
    h[5] = (h[5] + f) & 0xffffffff;
    h[6] = (h[6] + g) & 0xffffffff;
    h[7] = (h[7] + hh) & 0xffffffff;
  }

  final sb = StringBuffer();
  for (final word in h) {
    sb.write(word.toRadixString(16).padLeft(8, '0'));
  }
  return sb.toString();
}

String reverseLast8(String hex) {
  final suffix = hex.substring(56, 64).split('').reversed.join();
  return hex.substring(0, 56) + suffix;
}

Uint8List interleave(Uint8List a, Uint8List b) {
  final out = Uint8List(a.length + b.length);
  final maxLen = a.length > b.length ? a.length : b.length;
  int pos = 0;
  for (int i = 0; i < maxLen; i++) {
    if (i < a.length) out[pos++] = a[i];
    if (i < b.length) out[pos++] = b[i];
  }
  return out;
}

String sha257sum(Uint8List data) {
  final salts = saltStrings.map((s) => Uint8List.fromList(ascii.encode(s))).toList();
  Uint8List buf = data;
  for (int i = 0; i < 35; i++) {
    final mod = reverseLast8(sha256Hex(buf));
    buf = interleave(Uint8List.fromList(ascii.encode(mod)), salts[i % 10]);
  }
  return reverseLast8(sha256Hex(buf));
}

void main(List<String> args) {
  if (args.isEmpty) return;
  final Uint8List data;
  if (args[0] == '-f' && args.length >= 2) {
    data = File(args[1]).readAsBytesSync();
  } else {
    data = Uint8List.fromList(utf8.encode(args[0]));
  }
  stdout.writeln(sha257sum(data));
}
