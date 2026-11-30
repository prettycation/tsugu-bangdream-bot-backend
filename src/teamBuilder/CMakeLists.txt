cmake_minimum_required(VERSION 3.15)
project(calc LANGUAGES CXX)
if(NOT CMAKE_SIZEOF_VOID_P EQUAL 8 OR NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64|amd64)$")
    message(FATAL_ERROR "TeamBuilder requires x86-64")
endif()
add_library(calc SHARED calc.cpp)
set_target_properties(calc PROPERTIES CXX_STANDARD 11 CXX_STANDARD_REQUIRED ON PREFIX "lib"
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/lib"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/lib"
    RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_SOURCE_DIR}/lib"
    LIBRARY_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_SOURCE_DIR}/lib")
if(MSVC)
    target_compile_options(calc PRIVATE /O2 /arch:AVX2)
    set_property(TARGET calc PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
else()
    target_compile_options(calc PRIVATE -O3 -mavx2 -mbmi -mpopcnt -mfma)
    if(MINGW)
        target_link_options(calc PRIVATE -static-libgcc -static-libstdc++)
    endif()
endif()
