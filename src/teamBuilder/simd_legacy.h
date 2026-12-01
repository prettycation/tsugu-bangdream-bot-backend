#pragma once
#include <cstring>
#include <cstddef>
// AVX2's two independent 128-bit lanes, implemented using SSSE3/SSE4.1.
struct alignas(32) LegacyVec { __m128i lo, hi; };
static inline LegacyVec legacy_load(const LegacyVec* p) { LegacyVec v; std::memcpy(&v, p, sizeof(v)); return v; }
static inline void legacy_store(LegacyVec* p, LegacyVec v) { std::memcpy(p, &v, sizeof(v)); }
static inline LegacyVec legacy_broadcast(__m128i x) { return {x, x}; }
static inline LegacyVec legacy_set32(int x) { return legacy_broadcast(_mm_set1_epi32(x)); }
static inline LegacyVec legacy_set8(char x) { return legacy_broadcast(_mm_set1_epi8(x)); }
static inline LegacyVec legacy_zero() { return legacy_broadcast(_mm_setzero_si128()); }
#define LEGACY_BINARY(name, op) static inline LegacyVec name(LegacyVec a, LegacyVec b) { return {op(a.lo,b.lo), op(a.hi,b.hi)}; }
LEGACY_BINARY(legacy_and, _mm_and_si128)
LEGACY_BINARY(legacy_or, _mm_or_si128)
LEGACY_BINARY(legacy_xor, _mm_xor_si128)
LEGACY_BINARY(legacy_eq32, _mm_cmpeq_epi32)
LEGACY_BINARY(legacy_gt32, _mm_cmpgt_epi32)
LEGACY_BINARY(legacy_add32, _mm_add_epi32)
LEGACY_BINARY(legacy_max32, _mm_max_epi32)
LEGACY_BINARY(legacy_shuffle8, _mm_shuffle_epi8)
LEGACY_BINARY(legacy_unpacklo8, _mm_unpacklo_epi8)
LEGACY_BINARY(legacy_unpackhi8, _mm_unpackhi_epi8)
#undef LEGACY_BINARY
static inline int legacy_movemask(LegacyVec v) { return _mm_movemask_ps(_mm_castsi128_ps(v.lo)) | (_mm_movemask_ps(_mm_castsi128_ps(v.hi)) << 4); }
static inline LegacyVec legacy_blendv(LegacyVec a, LegacyVec b, LegacyVec mask) { return {_mm_blendv_epi8(a.lo,b.lo,mask.lo), _mm_blendv_epi8(a.hi,b.hi,mask.hi)}; }
template<int mask> static inline LegacyVec legacy_blend16(LegacyVec a, LegacyVec b) { return {_mm_blend_epi16(a.lo,b.lo,mask), _mm_blend_epi16(a.hi,b.hi,mask)}; }
template<int scale> static inline LegacyVec legacy_gather(const int* base, LegacyVec index) {
    int indices[8], values[8];
    std::memcpy(indices, &index, sizeof(index));
    for (int i=0; i<8; ++i) std::memcpy(&values[i], reinterpret_cast<const char*>(base) + static_cast<std::ptrdiff_t>(indices[i])*scale, sizeof(int));
    LegacyVec v; std::memcpy(&v, values, sizeof(v)); return v;
}
#define __m256i LegacyVec
#define _mm256_load_si256 legacy_load
#define _mm256_store_si256 legacy_store
#define _mm256_broadcastsi128_si256 legacy_broadcast
#define _mm256_set1_epi32 legacy_set32
#define _mm256_set1_epi8 legacy_set8
#define _mm256_setzero_si256 legacy_zero
#define _mm256_and_si256 legacy_and
#define _mm256_or_si256 legacy_or
#define _mm256_xor_si256 legacy_xor
#define _mm256_cmpeq_epi32 legacy_eq32
#define _mm256_cmpgt_epi32 legacy_gt32
#define _mm256_add_epi32 legacy_add32
#define _mm256_max_epi32 legacy_max32
#define _mm256_shuffle_epi8 legacy_shuffle8
#define _mm256_unpacklo_epi8 legacy_unpacklo8
#define _mm256_unpackhi_epi8 legacy_unpackhi8
#define _mm256_castsi256_ps(x) (x)
#define _mm256_movemask_ps legacy_movemask
#define _mm256_blendv_epi8 legacy_blendv
#define _mm256_blend_epi16(a,b,m) legacy_blend16<m>(a,b)
#define _mm256_i32gather_epi32(b,i,s) legacy_gather<s>(b,i)
