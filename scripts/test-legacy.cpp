// Run under an Ivy Bridge CPU model with AVX2 disabled.
#include <dlfcn.h>
#include <cassert>
#include <iostream>
int main(int argc, char** argv) {
    assert(argc == 2);
    __builtin_cpu_init();
    assert(!__builtin_cpu_supports("avx2"));
    assert(__builtin_cpu_supports("sse4.1"));
    void* lib = dlopen(argv[1], RTLD_NOW | RTLD_LOCAL);
    if (!lib) { std::cerr << dlerror() << '\n'; return 1; }
    using Calc = int (*)(int,int,int*,int*,int*);
    int a[] = {31, 992, 31744};
    int b[] = {100,1,1,1,200,1,1,1,300};
    for (const char* name : {"calc", "calc1", "calc2"}) {
        auto calc = reinterpret_cast<Calc>(dlsym(lib, name));
        assert(calc);
        int out[] = {-1,-1,-1};
        // Test the exact search on old hardware; calc2's full randomized path
        // is exercised by the forced SSE4.1 Node test without emulation.
        const int threshold = name[4] == '2' ? 600 : 0;
        assert(calc(3, threshold, a, b, out) == 600);
        if (!threshold) assert(out[0] == 0 && out[1] == 1 && out[2] == 2);
    }
    dlclose(lib);
    std::cout << "Ivy Bridge compatibility: PASS\n";
}
