// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract Sha257Sum {
    bytes private constant K_BYTES = hex"428a2f9871374491b5c0fbcfe9b5dba5"
        hex"3956c25b59f111f1923f82a4ab1c5ed5"
        hex"d807aa9812835b01243185be550c7dc3"
        hex"72be5d7480deb1fe9bdc06a7c19bf174"
        hex"e49b69c1efbe47860fc19dc6240ca1cc"
        hex"2de92c6f4a7484aa5cb0a9dc76f988da"
        hex"983e5152a831c66db00327c8bf597fc7"
        hex"c6e00bf3d5a7914706ca635114292967"
        hex"27b70a852e1b21384d2c6dfc53380d13"
        hex"650a7354766a0abb81c2c92e92722c85"
        hex"a2bfe8a1a81a664bc24b8b70c76c51a3"
        hex"d192e819d6990624f40e3585106aa070"
        hex"19a4c1161e376c082748774c34b0bcb5"
        hex"391c0cb34ed8aa4a5b9cca4f682e6ff3"
        hex"748f82ee78a5636f84c878148cc70208"
        hex"90befffaa4506cebbef9a3f7c67178f2";

    bytes private constant HEX_DIGITS = "0123456789abcdef";

    function rotr(uint32 x, uint32 n) private pure returns (uint32) {
        return (x >> n) | (x << (32 - n));
    }

    function kWord(bytes memory kd, uint256 i) private pure returns (uint32) {
        uint256 o = i * 4;
        return (uint32(uint8(kd[o])) << 24)
            | (uint32(uint8(kd[o + 1])) << 16)
            | (uint32(uint8(kd[o + 2])) << 8)
            | uint32(uint8(kd[o + 3]));
    }

    function getSalt(uint256 idx) private pure returns (bytes memory) {
        if (idx == 0) return bytes("jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA");
        if (idx == 1) return bytes("jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB");
        if (idx == 2) return bytes("jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC");
        if (idx == 3) return bytes("jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD");
        if (idx == 4) return bytes("jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE");
        if (idx == 5) return bytes("jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF");
        if (idx == 6) return bytes("jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG");
        if (idx == 7) return bytes("jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH");
        if (idx == 8) return bytes("jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II");
        return bytes("jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ");
    }

    function compressBlock(uint32[8] memory h, bytes memory padded, uint256 off, bytes memory kd) private pure {
        uint32[64] memory w;
        unchecked {
            for (uint256 i = 0; i < 16; ++i) {
                uint256 p = off + i * 4;
                w[i] = (uint32(uint8(padded[p])) << 24)
                    | (uint32(uint8(padded[p + 1])) << 16)
                    | (uint32(uint8(padded[p + 2])) << 8)
                    | uint32(uint8(padded[p + 3]));
            }
            for (uint256 i = 16; i < 64; ++i) {
                uint32 v15 = w[i - 15];
                uint32 v2 = w[i - 2];
                uint32 s0 = rotr(v15, 7) ^ rotr(v15, 18) ^ (v15 >> 3);
                uint32 s1 = rotr(v2, 17) ^ rotr(v2, 19) ^ (v2 >> 10);
                w[i] = w[i - 16] + s0 + w[i - 7] + s1;
            }

            uint32[8] memory v;
            for (uint256 i = 0; i < 8; ++i) {
                v[i] = h[i];
            }

            for (uint256 i = 0; i < 64; ++i) {
                uint32 S1 = rotr(v[4], 6) ^ rotr(v[4], 11) ^ rotr(v[4], 25);
                uint32 ch = (v[4] & v[5]) ^ ((~v[4]) & v[6]);
                uint32 t1 = v[7] + S1 + ch + kWord(kd, i) + w[i];
                uint32 S0 = rotr(v[0], 2) ^ rotr(v[0], 13) ^ rotr(v[0], 22);
                uint32 maj = (v[0] & v[1]) ^ (v[0] & v[2]) ^ (v[1] & v[2]);
                uint32 t2 = S0 + maj;

                v[7] = v[6];
                v[6] = v[5];
                v[5] = v[4];
                v[4] = v[3] + t1;
                v[3] = v[2];
                v[2] = v[1];
                v[1] = v[0];
                v[0] = t1 + t2;
            }

            for (uint256 i = 0; i < 8; ++i) {
                h[i] += v[i];
            }
        }
    }

    function sha256Hex(bytes memory data, bytes memory kd) private pure returns (bytes memory) {
        uint256 len = data.length;
        uint256 rem = (len + 9) % 64;
        uint256 plen = len + 9 + (rem == 0 ? 0 : 64 - rem);
        bytes memory padded = new bytes(plen);

        unchecked {
            for (uint256 i = 0; i < len; ++i) {
                padded[i] = data[i];
            }
            padded[len] = 0x80;

            uint64 bitLen = uint64(len) * 8;
            for (uint256 i = 0; i < 8; ++i) {
                padded[plen - 1 - i] = bytes1(uint8(bitLen >> (i * 8)));
            }

            uint32[8] memory h = [
                uint32(0x6a09e667), uint32(0xbb67ae85), uint32(0x3c6ef372), uint32(0xa54ff53a),
                uint32(0x510e527f), uint32(0x9b05688c), uint32(0x1f83d9ab), uint32(0x5be0cd19)
            ];

            for (uint256 off = 0; off < plen; off += 64) {
                compressBlock(h, padded, off, kd);
            }

            bytes memory hexChars = HEX_DIGITS;
            bytes memory out = new bytes(64);
            for (uint256 i = 0; i < 8; ++i) {
                uint32 word = h[i];
                for (uint256 j = 0; j < 8; ++j) {
                    uint256 nib = (word >> ((7 - j) * 4)) & 0xf;
                    out[i * 8 + j] = hexChars[nib];
                }
            }
            return out;
        }
    }

    function reverseSuffix(bytes memory h) private pure {
        unchecked {
            for (uint256 i = 0; i < 4; ++i) {
                bytes1 tmp = h[56 + i];
                h[56 + i] = h[63 - i];
                h[63 - i] = tmp;
            }
        }
    }

    function interleave(bytes memory a, bytes memory b) private pure returns (bytes memory) {
        uint256 la = a.length;
        uint256 lb = b.length;
        uint256 m = la > lb ? la : lb;
        bytes memory out = new bytes(la + lb);
        uint256 p = 0;
        unchecked {
            for (uint256 i = 0; i < m; ++i) {
                if (i < la) out[p++] = a[i];
                if (i < lb) out[p++] = b[i];
            }
        }
        return out;
    }

    function sha257(bytes memory data) public pure returns (bytes memory) {
        bytes memory kd = K_BYTES;
        bytes memory cur = data;
        unchecked {
            for (uint256 roundIdx = 0; roundIdx < 35; ++roundIdx) {
                bytes memory h = sha256Hex(cur, kd);
                reverseSuffix(h);
                cur = interleave(h, getSalt(roundIdx % 10));
            }
        }
        bytes memory finalHash = sha256Hex(cur, kd);
        reverseSuffix(finalHash);
        return finalHash;
    }

    fallback(bytes calldata input) external returns (bytes memory) {
        return sha257(input);
    }
}
