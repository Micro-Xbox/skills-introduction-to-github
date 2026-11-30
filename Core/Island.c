// Adapted from NHSE.Core Encryption, XorShift128 and Murmur3 (GPL-3.0).
#include "Island.h"
#include <string.h>
#ifdef __APPLE__
#include <CommonCrypto/CommonCryptor.h>
#else
#include <openssl/evp.h>
#endif

static uint32_t word(const uint8_t *p) {
    uint32_t n;
    memcpy(&n, p, sizeof(n));
    return n;
}

int island_revision(const uint8_t *p, size_t n) {
    static const uint8_t revision[] = {2,0,10,0,40,0,10,0,2,0,0,0,2,0,34,0};
    return n == 0x300 && !memcmp(p, revision, sizeof(revision));
}

static uint32_t advance(uint32_t s[4]) {
    uint32_t t = s[0];
    t ^= t << 11;
    t ^= t >> 8;
    s[0] = s[1]; s[1] = s[2]; s[2] = s[3];
    return s[3] = t ^ s[3] ^ (s[3] >> 19);
}

static void parameter(const uint8_t *p, int index, uint8_t result[16]) {
    uint32_t seed = word(p + 4 * (word(p + index * 4) & 127));
    uint32_t rolls = word(p + 4 * (word(p + (index + 1) * 4) & 127));
    uint32_t state[4];
    for (unsigned i = 0; i < 4; i++)
        state[i] = seed = 0x6c078965u * (seed ^ (seed >> 30)) + i + 1;
    for (unsigned i = 0; i < 2 * ((rolls & 15) + 1); i++)
        advance(state);
    for (unsigned i = 0; i < 16; i++)
        result[i] = advance(state) >> 24;
}

int island_crypt(uint8_t *bytes, size_t size, const uint8_t *header, size_t n) {
    if (!island_revision(header, n) || size > INT32_MAX) return 0;
    uint8_t key[16], ctr[16];
    parameter(header + 256, 0, key);
    parameter(header + 256, 2, ctr);
#ifdef __APPLE__
    CCCryptorRef ctx = NULL;
    if (CCCryptorCreateWithMode(kCCEncrypt, kCCModeCTR, kCCAlgorithmAES,
        ccNoPadding, ctr, key, sizeof(key), NULL, 0, 0, kCCModeOptionCTR_BE, &ctx)
        != kCCSuccess) return 0;
    size_t written = 0;
    CCCryptorStatus status = CCCryptorUpdate(ctx, bytes, size, bytes, size, &written);
    CCCryptorRelease(ctx);
    return status == kCCSuccess && written == size;
#else
    EVP_CIPHER_CTX *ctx = EVP_CIPHER_CTX_new();
    int written = 0;
    int ok = ctx && EVP_EncryptInit_ex(ctx, EVP_aes_128_ctr(), NULL, key, ctr)
        && EVP_EncryptUpdate(ctx, bytes, &written, bytes, (int)size);
    EVP_CIPHER_CTX_free(ctx);
    return ok && written == (int)size;
#endif
}

uint32_t island_hash(const uint8_t *p, size_t n) {
    uint32_t h = 0;
    for (size_t i = 0; i + 4 <= n; i += 4) {
        uint32_t v = word(p+i) * 0xcc9e2d51u;
        h ^= ((v << 15) | (v >> 17)) * 0x1b873593u;
        h = ((h << 13) | (h >> 19)) * 5 + 0xe6546b64u;
    }
    h ^= (uint32_t)n;
    h = (h ^ (h >> 16)) * 0x85ebca6bu;
    h = (h ^ (h >> 13)) * 0xc2b2ae35u;
    return h ^ (h >> 16);
}
