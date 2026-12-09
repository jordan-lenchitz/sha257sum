#import <Foundation/Foundation.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static const uint32_t H_INIT[8] = {
    0x6a09e667u, 0xbb67ae85u, 0x3c6ef372u, 0xa54ff53au,
    0x510e527fu, 0x9b05688cu, 0x1f83d9abu, 0x5be0cd19u
};

static const uint32_t K_CONST[64] = {
    0x428a2f98u, 0x71374491u, 0xb5c0fbcfu, 0xe9b5dba5u, 0x3956c25bu, 0x59f111f1u, 0x923f82a4u, 0xab1c5ed5u,
    0xd807aa98u, 0x12835b01u, 0x243185beu, 0x550c7dc3u, 0x72be5d74u, 0x80deb1feu, 0x9bdc06a7u, 0xc19bf174u,
    0xe49b69c1u, 0xefbe4786u, 0x0fc19dc6u, 0x240ca1ccu, 0x2de92c6fu, 0x4a7484aau, 0x5cb0a9dcu, 0x76f988dau,
    0x983e5152u, 0xa831c66du, 0xb00327c8u, 0xbf597fc7u, 0xc6e00bf3u, 0xd5a79147u, 0x06ca6351u, 0x14292967u,
    0x27b70a85u, 0x2e1b2138u, 0x4d2c6dfcu, 0x53380d13u, 0x650a7354u, 0x766a0abbu, 0x81c2c92eu, 0x92722c85u,
    0xa2bfe8a1u, 0xa81a664bu, 0xc24b8b70u, 0xc76c51a3u, 0xd192e819u, 0xd6990624u, 0xf40e3585u, 0x106aa070u,
    0x19a4c116u, 0x1e376c08u, 0x2748774cu, 0x34b0bcb5u, 0x391c0cb3u, 0x4ed8aa4au, 0x5b9cca4fu, 0x682e6ff3u,
    0x748f82eeu, 0x78a5636fu, 0x84c87814u, 0x8cc70208u, 0x90befffau, 0xa4506cebu, 0xbef9a3f7u, 0xc67178f2u
};

static inline uint32_t rotr32(uint32_t x, unsigned int n) {
    return (x >> n) | (x << (32u - n));
}

@interface SHA257Hasher : NSObject
+ (NSString *)sha256Hex:(NSData *)data;
+ (NSData *)interleave:(NSData *)a with:(NSData *)b;
+ (NSString *)reverseLast8:(NSString *)hex;
+ (NSString *)compute:(NSData *)data;
@end

@implementation SHA257Hasher

+ (NSString *)sha256Hex:(NSData *)data {
    uint32_t h[8];
    memcpy(h, H_INIT, sizeof(h));

    NSUInteger len = [data length];
    uint64_t bitLen = (uint64_t)len * 8ULL;
    NSUInteger padZeros = (55 - (len % 64) + 64) % 64;
    NSUInteger totalLen = len + 1 + padZeros + 8;

    NSMutableData *padded = [NSMutableData dataWithLength:totalLen];
    uint8_t *msg = (uint8_t *)[padded mutableBytes];
    if (len > 0) {
        memcpy(msg, [data bytes], len);
    }
    msg[len] = 0x80;
    int i;
    NSUInteger offset;
    for (i = 0; i < 8; i++) {
        msg[totalLen - 8 + i] = (uint8_t)((bitLen >> (56 - i * 8)) & 0xffu);
    }

    uint32_t w[64];
    for (offset = 0; offset < totalLen; offset += 64) {
        for (i = 0; i < 16; i++) {
            NSUInteger base = offset + (NSUInteger)i * 4;
            w[i] = ((uint32_t)msg[base] << 24) |
                   ((uint32_t)msg[base + 1] << 16) |
                   ((uint32_t)msg[base + 2] << 8) |
                   (uint32_t)msg[base + 3];
        }
        for (i = 16; i < 64; i++) {
            uint32_t s0 = rotr32(w[i - 15], 7) ^ rotr32(w[i - 15], 18) ^ (w[i - 15] >> 3);
            uint32_t s1 = rotr32(w[i - 2], 17) ^ rotr32(w[i - 2], 19) ^ (w[i - 2] >> 10);
            w[i] = w[i - 16] + s0 + w[i - 7] + s1;
        }

        uint32_t a = h[0], b = h[1], c = h[2], d = h[3];
        uint32_t e = h[4], f = h[5], g = h[6], hh = h[7];

        for (i = 0; i < 64; i++) {
            uint32_t s1 = rotr32(e, 6) ^ rotr32(e, 11) ^ rotr32(e, 25);
            uint32_t ch = (e & f) ^ ((~e) & g);
            uint32_t t1 = hh + s1 + ch + K_CONST[i] + w[i];
            uint32_t s0 = rotr32(a, 2) ^ rotr32(a, 13) ^ rotr32(a, 22);
            uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
            uint32_t t2 = s0 + maj;

            hh = g; g = f; f = e; e = d + t1;
            d = c; c = b; b = a; a = t1 + t2;
        }

        h[0] += a; h[1] += b; h[2] += c; h[3] += d;
        h[4] += e; h[5] += f; h[6] += g; h[7] += hh;
    }

    char out[65];
    for (i = 0; i < 8; i++) {
        snprintf(out + i * 8, 9, "%08x", h[i]);
    }
    out[64] = '\0';
    return [NSString stringWithUTF8String:out];
}

+ (NSString *)reverseLast8:(NSString *)hex {
    const char *s = [hex UTF8String];
    char buf[65];
    memcpy(buf, s, 56);
    int i;
    for (i = 0; i < 8; i++) {
        buf[56 + i] = s[63 - i];
    }
    buf[64] = '\0';
    return [NSString stringWithUTF8String:buf];
}

+ (NSData *)interleave:(NSData *)a with:(NSData *)b {
    NSUInteger la = [a length];
    NSUInteger lb = [b length];
    NSUInteger maxLen = la > lb ? la : lb;
    NSMutableData *out = [NSMutableData dataWithLength:(la + lb)];
    const uint8_t *pa = (const uint8_t *)[a bytes];
    const uint8_t *pb = (const uint8_t *)[b bytes];
    uint8_t *po = (uint8_t *)[out mutableBytes];
    NSUInteger pos = 0, i;
    for (i = 0; i < maxLen; i++) {
        if (i < la) po[pos++] = pa[i];
        if (i < lb) po[pos++] = pb[i];
    }
    return out;
}

+ (NSString *)compute:(NSData *)data {
    NSArray *salts = [NSArray arrayWithObjects:
        @"jordanlenchitz_absurd_salt_part1_stupid_stupid_stupid_1_LLOC_INCREASE_AA",
        @"jordanlenchitz_absurd_salt_part2_very_silly_nonsense_2_LLOC_ENHANCE_BB",
        @"jordanlenchitz_absurd_salt_part3_utterly_pointless_3_LLOC_MAXIMUM_CC",
        @"jordanlenchitz_absurd_salt_part4_final_silly_bits_4_LLOC_OVER_1000_DD",
        @"jordanlenchitz_absurd_salt_part5_more_random_bytes_5_LLOC_ABUNDANCE_EE",
        @"jordanlenchitz_absurd_salt_part6_extra_long_salt_6_LLOC_GENERATE_FF",
        @"jordanlenchitz_absurd_salt_part7_another_salt_block_7_LLOC_FILL_GG",
        @"jordanlenchitz_absurd_salt_part8_just_for_lines_8_LLOC_MANY_MANY_HH",
        @"jordanlenchitz_absurd_salt_part9_yet_another_salt_9_LLOC_MORE_II",
        @"jordanlenchitz_absurd_salt_part10_final_long_salt_10_LLOC_END_OF_SALTS_JJ",
        nil];

    NSData *buf = data;
    int i;
    for (i = 0; i < 35; i++) {
        NSString *mod = [self reverseLast8:[self sha256Hex:buf]];
        NSData *inter = [mod dataUsingEncoding:NSASCIIStringEncoding];
        NSData *salt = [[salts objectAtIndex:(NSUInteger)(i % 10)] dataUsingEncoding:NSASCIIStringEncoding];
        buf = [self interleave:inter with:salt];
    }

    return [self reverseLast8:[self sha256Hex:buf]];
}

@end

int main(int argc, const char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    if (argc < 2) {
        [pool drain];
        return 0;
    }
    NSData *data = nil;
    if (strcmp(argv[1], "-f") == 0 && argc >= 3) {
        NSString *path = [NSString stringWithUTF8String:argv[2]];
        data = [NSData dataWithContentsOfFile:path];
        if (!data) {
            [pool drain];
            return 1;
        }
    } else {
        data = [NSData dataWithBytes:argv[1] length:strlen(argv[1])];
    }
    NSString *res = [SHA257Hasher compute:data];
    printf("%s\n", [res UTF8String]);
    [pool drain];
    return 0;
}
