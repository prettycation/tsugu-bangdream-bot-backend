#include <node_api.h>
#include <cstdint>
#include <string>
#include <vector>
#include <memory>
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <intrin.h>
using Handle = HMODULE;
#else
#include <dlfcn.h>
using Handle = void*;
#endif

using Calc = int (*)(int, int, int*, int*, int*);
struct Library {
    Handle handle = nullptr;
    Calc functions[3] = {};
    ~Library() {
        if (!handle) return;
#ifdef _WIN32
        FreeLibrary(handle);
#else
        dlclose(handle);
#endif
    }
};
static napi_value fail(napi_env env, const char* message) {
    napi_throw_error(env, nullptr, message);
    return nullptr;
}
#define CHECK(expr) if ((expr) != napi_ok) return fail(env, #expr)

static bool cpuSupportsAvx2() {
#if defined(_MSC_VER) && defined(_M_X64)
    int info[4];
    __cpuid(info, 0);
    if (info[0] < 7) return false;
    __cpuidex(info, 1, 0);
    const unsigned features = static_cast<unsigned>(info[2]);
    const unsigned required = (1u << 12) | (1u << 23) | (1u << 27) | (1u << 28);
    if ((features & required) != required || (_xgetbv(0) & 6) != 6) return false;
    __cpuidex(info, 7, 0);
    return (info[1] & ((1 << 3) | (1 << 5))) == ((1 << 3) | (1 << 5));
#elif defined(__x86_64__) && defined(__GNUC__)
    __builtin_cpu_init();
    return __builtin_cpu_supports("avx2") && __builtin_cpu_supports("bmi") &&
           __builtin_cpu_supports("fma") && __builtin_cpu_supports("popcnt");
#else
    return false;
#endif
}

static bool cpuSupportsLegacy() {
#if defined(_MSC_VER) && defined(_M_X64)
    int info[4];
    __cpuid(info, 1);
    const unsigned features = static_cast<unsigned>(info[2]);
    const unsigned required = (1u << 9) | (1u << 19) | (1u << 23);
    return (features & required) == required;
#elif defined(__x86_64__) && defined(__GNUC__)
    __builtin_cpu_init();
    return __builtin_cpu_supports("ssse3") && __builtin_cpu_supports("sse4.1") &&
           __builtin_cpu_supports("popcnt");
#else
    return false;
#endif
}

static napi_value invoke(napi_env env, napi_callback_info info) {
    size_t argc = 5;
    napi_value args[5];
    void* data = nullptr;
    CHECK(napi_get_cb_info(env, info, &argc, args, nullptr, &data));
    if (argc != 5) return fail(env, "Expected n, score, masks, scores, output");
    int32_t n, score;
    CHECK(napi_get_value_int32(env, args[0], &n));
    CHECK(napi_get_value_int32(env, args[1], &score));
    if (n < 0 || n > 65536) return fail(env, "Team count out of range (maximum 65536)");
    size_t minimum[3] = {static_cast<size_t>(n), static_cast<size_t>(n) * 3, 3};
    int* buffers[3];
    for (int i = 0; i < 3; ++i) {
        napi_typedarray_type type;
        size_t length;
        void* ptr;
        CHECK(napi_get_typedarray_info(env, args[i+2], &type, &length, &ptr, nullptr, nullptr));
        if (type != napi_int32_array || length < minimum[i]) return fail(env, "Invalid Int32Array length/type");
        buffers[i] = static_cast<int*>(ptr);
    }
    for (int i = 0; i < n; ++i) {
        uint32_t mask = static_cast<uint32_t>(buffers[0][i]);
        int count = 0;
        while (mask) { mask &= mask - 1; ++count; }
        if (count != 5) return fail(env, "Expected five-card team masks");
    }
    auto calc = *static_cast<Calc*>(data);
    napi_value result;
    CHECK(napi_create_int32(env, n == 0 ? score : calc(n, score, buffers[0], buffers[1], buffers[2]), &result));
    return result;
}
static void cleanup(void* ptr) { delete static_cast<Library*>(ptr); }
static napi_value load(napi_env env, napi_callback_info info) {
    size_t argc = 2, len;
    napi_value args[2];
    CHECK(napi_get_cb_info(env, info, &argc, args, nullptr, nullptr));
    if (argc < 1) return fail(env, "Expected library directory and optional backend (auto, avx2, sse41)");
    std::string mode = "auto";
    if (argc == 2) {
        char value[16];
        CHECK(napi_get_value_string_utf8(env, args[1], value, sizeof(value), &len));
        mode.assign(value, len);
    }
    if (mode != "auto" && mode != "avx2" && mode != "sse41")
        return fail(env, "Unknown TeamBuilder backend");
    const bool avx2 = mode == "avx2" || (mode == "auto" && cpuSupportsAvx2());
    if (avx2 && !cpuSupportsAvx2()) return fail(env, "AVX2 backend requires AVX2, BMI1, FMA and POPCNT");
    if (!avx2 && !cpuSupportsLegacy()) return fail(env, "Legacy backend requires SSSE3, SSE4.1 and POPCNT");
    napi_value arg = args[0];
    std::unique_ptr<Library> lib(new Library());
#ifdef _WIN32
    CHECK(napi_get_value_string_utf16(env, arg, nullptr, 0, &len));
    std::vector<char16_t> path(len+1);
    CHECK(napi_get_value_string_utf16(env, arg, path.data(), path.size(), &len));
    std::u16string filename(path.data(), len);
    filename += avx2 ? u"/libcalc.dll" : u"/libcalc_legacy.dll";
    lib->handle = LoadLibraryW(reinterpret_cast<const wchar_t*>(filename.c_str()));
    if (!lib->handle) return fail(env, ("LoadLibraryW failed: " + std::to_string(GetLastError())).c_str());
#else
    CHECK(napi_get_value_string_utf8(env, arg, nullptr, 0, &len));
    std::vector<char> path(len+1);
    CHECK(napi_get_value_string_utf8(env, arg, path.data(), path.size(), &len));
    std::string filename(path.data(), len);
    filename += avx2 ? "/libcalc.so" : "/libcalc_legacy.so";
    lib->handle = dlopen(filename.c_str(), RTLD_NOW | RTLD_LOCAL);
    if (!lib->handle) return fail(env, dlerror());
#endif
    const char* names[] = {"calc", "calc1", "calc2"};
    for (int i = 0; i < 3; ++i) {
#ifdef _WIN32
        lib->functions[i] = reinterpret_cast<Calc>(GetProcAddress(lib->handle, names[i]));
#else
        lib->functions[i] = reinterpret_cast<Calc>(dlsym(lib->handle, names[i]));
#endif
        if (!lib->functions[i]) return fail(env, names[i]);
    }
    napi_value result;
    CHECK(napi_create_object(env, &result));
    napi_value variant;
    CHECK(napi_create_string_utf8(env, avx2 ? "avx2" : "sse41", NAPI_AUTO_LENGTH, &variant));
    CHECK(napi_set_named_property(env, result, "variant", variant));
    CHECK(napi_add_env_cleanup_hook(env, cleanup, lib.get()));
    Library* owner = lib.release();
    for (int i = 0; i < 3; ++i) {
        napi_value fn;
        CHECK(napi_create_function(env, names[i], NAPI_AUTO_LENGTH, invoke, &owner->functions[i], &fn));
        CHECK(napi_set_named_property(env, result, names[i], fn));
    }
    return result;
}
NAPI_MODULE_INIT() {
    napi_value fn;
    CHECK(napi_create_function(env, "load", NAPI_AUTO_LENGTH, load, nullptr, &fn));
    CHECK(napi_set_named_property(env, exports, "load", fn));
    return exports;
}
