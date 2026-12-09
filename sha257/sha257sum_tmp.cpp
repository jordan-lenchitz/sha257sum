// SHA-257 via C++20 Template Metaprogramming (100% compile-time computation).
// Pass input hex at compile time via -DINPUT_HEX="6b6576696e" (empty string for empty file).
#include <array>
#include <cstdint>
#include <cstdio>

#ifndef INPUT_HEX
#define INPUT_HEX ""
#endif

namespace tmp {

template <std::size_t N>
struct FixedStr {
    char data[N]{};
    constexpr FixedStr(const char (&s)[N]) {
        for (std::size_t i = 0; i < N; ++i) data[i] = s[i];
    }
    static constexpr std::size_t len = N - 1;
};

struct State {
    std::array<uint32_t, 8> h;
};

struct WSchedule {
    std::array<uint32_t, 64> w;
};

struct Buf {
    std::array<uint8_t, 256> data{};
    std::size_t len = 0;
};

inline constexpr std::array<uint32_t, 8> H_INIT = {
    0x6a09e667u, 0xbb67ae85u, 0x3c6ef372u, 0xa54ff53au,
    0x510e527fu, 0x9b05688cu, 0x1f83d9abu, 0x5be0cd19u
};

inline constexpr std::array<uint32_t, 64> K_CONST = {
    0x428a2f98u, 0x71374491u, 0xb5c0fbcfu, 0xe9b5dba5u, 0x3956c25bu, 0x59f111f1u, 0x923f82a4u, 0xab1c5ed5u,
    0xd807aa98u, 0x12835b01u, 0x243185beu, 0x550c7dc3u, 0x72be5d74u, 0x80deb1feu, 0x9bdc06a7u, 0xc19bf174u,
    0xe49b69c1u, 0xefbe4786u, 0x0fc19dc6u, 0x240ca1ccu, 0x2de92c6fu, 0x4a7484aau, 0x5cb0a9dcu, 0x76f988dau,
    0x983e5152u, 0xa831c66du, 0xb00327c8u, 0xbf597fc7u, 0xc6e00bf3u, 0xd5a79147u, 0x06ca6351u, 0x14292967u,
    0x27b70a85u, 0x2e1b2138u, 0x4d2c6dfcu, 0x53380d13u, 0x650a7354u, 0x766a0abbu, 0x81c2c92eu, 0x92722c85u,
    0xa2bfe8a1u, 0xa81a664bu, 0xc24b8b70u, 0xc76c51a3u, 0xd192e819u, 0xd6990624u, 0xf40e3585u, 0x106aa070u,
    0x19a4c116u, 0x1e376c08u, 0x2748774cu, 0x34b0bcb5u, 0x391c0cb3u, 0x4ed8aa4au, 0x5b9cca4fu, 0x682e6ff3u,
    0x748f82eeu, 0x78a5636fu, 0x84c87814u, 0x8cc70208u, 0x90befffau, 0xa4506cebu, 0xbef9a3f7u, 0xc67178f2u
};

inline constexpr const char* SALTS[10] = {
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
};

template <uint32_t X, unsigned N>
struct RotR {
    static constexpr uint32_t value = (X >> N) | (X << (32u - N));
};

template <uint32_t X>
struct Sigma0 {
    static constexpr uint32_t value = RotR<X, 2>::value ^ RotR<X, 13>::value ^ RotR<X, 22>::value;
};

template <uint32_t X>
struct Sigma1 {
    static constexpr uint32_t value = RotR<X, 6>::value ^ RotR<X, 11>::value ^ RotR<X, 25>::value;
};

template <uint32_t X>
struct SmallSigma0 {
    static constexpr uint32_t value = RotR<X, 7>::value ^ RotR<X, 18>::value ^ (X >> 3);
};

template <uint32_t X>
struct SmallSigma1 {
    static constexpr uint32_t value = RotR<X, 17>::value ^ RotR<X, 19>::value ^ (X >> 10);
};

// Recursive template for SHA-256 64-step compression
template <std::size_t Step, WSchedule W,
          uint32_t A, uint32_t B, uint32_t C, uint32_t D,
          uint32_t E, uint32_t F, uint32_t G, uint32_t H>
struct Compress {
    static constexpr uint32_t s1 = Sigma1<E>::value;
    static constexpr uint32_t ch = (E & F) ^ ((~E) & G);
    static constexpr uint32_t t1 = H + s1 + ch + K_CONST[Step] + W.w[Step];
    static constexpr uint32_t s0 = Sigma0<A>::value;
    static constexpr uint32_t maj = (A & B) ^ (A & C) ^ (B & C);
    static constexpr uint32_t t2 = s0 + maj;
    static constexpr std::array<uint32_t, 8> value =
        Compress<Step + 1, W, t1 + t2, A, B, C, D + t1, E, F, G>::value;
};

template <WSchedule W,
          uint32_t A, uint32_t B, uint32_t C, uint32_t D,
          uint32_t E, uint32_t F, uint32_t G, uint32_t H>
struct Compress<64, W, A, B, C, D, E, F, G, H> {
    static constexpr std::array<uint32_t, 8> value = {A, B, C, D, E, F, G, H};
};

// Recursive template for message schedule expansion
template <std::size_t I, WSchedule W>
struct ExpandW {
    static constexpr WSchedule next() {
        WSchedule out = W;
        out.w[I] = W.w[I - 16] + SmallSigma0<W.w[I - 15]>::value
                 + W.w[I - 7] + SmallSigma1<W.w[I - 2]>::value;
        return out;
    }
    static constexpr WSchedule value = ExpandW<I + 1, next()>::value;
};

template <WSchedule W>
struct ExpandW<64, W> {
    static constexpr WSchedule value = W;
};

constexpr Buf pad_message(Buf in) {
    Buf out{};
    for (std::size_t i = 0; i < in.len; ++i) out.data[i] = in.data[i];
    out.data[in.len] = 0x80u;
    std::size_t pad_zeros = (55 - (in.len % 64) + 64) % 64;
    std::size_t total = in.len + 1 + pad_zeros + 8;
    uint64_t bit_len = static_cast<uint64_t>(in.len) * 8ull;
    for (int i = 0; i < 8; ++i) {
        out.data[total - 8 + i] = static_cast<uint8_t>((bit_len >> (56 - i * 8)) & 0xffu);
    }
    out.len = total;
    return out;
}

constexpr WSchedule load_block(Buf msg, std::size_t offset) {
    WSchedule w{};
    for (std::size_t i = 0; i < 16; ++i) {
        std::size_t b = offset + i * 4;
        w.w[i] = (static_cast<uint32_t>(msg.data[b]) << 24)
               | (static_cast<uint32_t>(msg.data[b + 1]) << 16)
               | (static_cast<uint32_t>(msg.data[b + 2]) << 8)
               | static_cast<uint32_t>(msg.data[b + 3]);
    }
    return w;
}

// Recursive template over 64-byte blocks
template <Buf Msg, std::size_t Offset, State S>
struct ProcessBlocks {
    static constexpr WSchedule W = ExpandW<16, load_block(Msg, Offset)>::value;
    static constexpr auto delta = Compress<0, W,
        S.h[0], S.h[1], S.h[2], S.h[3], S.h[4], S.h[5], S.h[6], S.h[7]>::value;
    static constexpr State next_state = {{
        S.h[0] + delta[0], S.h[1] + delta[1], S.h[2] + delta[2], S.h[3] + delta[3],
        S.h[4] + delta[4], S.h[5] + delta[5], S.h[6] + delta[6], S.h[7] + delta[7]
    }};
    static constexpr State value = ProcessBlocks<Msg, Offset + 64, next_state>::value;
};

template <Buf Msg, State S>
struct ProcessBlocks<Msg, Msg.len, S> {
    static constexpr State value = S;
};

constexpr std::array<char, 65> state_to_rev8_hex(State s) {
    constexpr char digits[] = "0123456789abcdef";
    std::array<char, 65> hex{};
    for (std::size_t i = 0; i < 8; ++i) {
        for (int j = 0; j < 8; ++j) {
            hex[i * 8 + j] = digits[(s.h[i] >> (28 - j * 4)) & 0xfu];
        }
    }
    for (std::size_t i = 0; i < 4; ++i) {
        char tmp = hex[56 + i];
        hex[56 + i] = hex[63 - i];
        hex[63 - i] = tmp;
    }
    hex[64] = '\0';
    return hex;
}

constexpr Buf interleave_salt(std::array<char, 65> hex, std::size_t salt_idx) {
    const char* salt = SALTS[salt_idx];
    std::size_t slen = 0;
    while (salt[slen] != '\0') ++slen;
    std::size_t max_len = slen > 64 ? slen : 64;
    Buf out{};
    std::size_t pos = 0;
    for (std::size_t i = 0; i < max_len; ++i) {
        if (i < 64) out.data[pos++] = static_cast<uint8_t>(hex[i]);
        if (i < slen) out.data[pos++] = static_cast<uint8_t>(salt[i]);
    }
    out.len = pos;
    return out;
}

// Recursive template over the 35 SHA-257 salt-interleaved rounds
template <std::size_t Round, Buf Current>
struct Sha257Rounds {
    static constexpr State st = ProcessBlocks<pad_message(Current), 0, State{H_INIT}>::value;
    static constexpr auto mod_hex = state_to_rev8_hex(st);
    static constexpr Buf next_buf = interleave_salt(mod_hex, Round % 10);
    static constexpr std::array<char, 65> value = Sha257Rounds<Round + 1, next_buf>::value;
};

template <Buf Current>
struct Sha257Rounds<35, Current> {
    static constexpr State st = ProcessBlocks<pad_message(Current), 0, State{H_INIT}>::value;
    static constexpr std::array<char, 65> value = state_to_rev8_hex(st);
};

constexpr uint8_t hex_nibble(char c) {
    if (c >= '0' && c <= '9') return static_cast<uint8_t>(c - '0');
    if (c >= 'a' && c <= 'f') return static_cast<uint8_t>(c - 'a' + 10);
    if (c >= 'A' && c <= 'F') return static_cast<uint8_t>(c - 'A' + 10);
    return 0;
}

template <FixedStr Hex>
constexpr Buf parse_hex() {
    Buf b{};
    for (std::size_t i = 0; i + 1 < Hex.len; i += 2) {
        b.data[b.len++] = static_cast<uint8_t>((hex_nibble(Hex.data[i]) << 4) | hex_nibble(Hex.data[i + 1]));
    }
    return b;
}

inline constexpr std::array<char, 65> COMPILE_TIME_DIGEST =
    Sha257Rounds<0, parse_hex<FixedStr(INPUT_HEX)>()>::value;

} // namespace tmp

int main() {
    std::puts(tmp::COMPILE_TIME_DIGEST.data());
    return 0;
}
