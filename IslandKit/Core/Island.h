#pragma once
#include <stdint.h>
#include <stddef.h>
// Input must be little-endian, as on iPad and x86 test hosts.
int island_crypt(uint8_t *bytes, size_t size, const uint8_t *header, size_t headerSize);
uint32_t island_hash(const uint8_t *bytes, size_t size);
int island_revision(const uint8_t *header, size_t size);
