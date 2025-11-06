cmake_minimum_required(VERSION 3.18)
project(BitCrack LANGUAGES CXX CUDA)

# Require C++11
set(CMAKE_CXX_STANDARD 11)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CUDA_STANDARD 11)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)

# Set CUDA architecture
if(NOT DEFINED CMAKE_CUDA_ARCHITECTURES)
    set(CMAKE_CUDA_ARCHITECTURES 50 52 60 61 70 75 80 86)
endif()

# Enable position independent code
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

# Set output directories
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)

# Find CUDA
find_package(CUDAToolkit REQUIRED)

# Set compiler flags (append to existing flags)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

if(CMAKE_BUILD_TYPE STREQUAL "Release")
    set(CMAKE_CXX_FLAGS_RELEASE "${CMAKE_CXX_FLAGS_RELEASE} -O2")
endif()
set(CMAKE_CUDA_FLAGS "${CMAKE_CUDA_FLAGS} -Xptxas=-v")

# Include directories for all targets
include_directories(
    ${CMAKE_SOURCE_DIR}/util
    ${CMAKE_SOURCE_DIR}/AddressUtil
    ${CMAKE_SOURCE_DIR}/CmdParse
    ${CMAKE_SOURCE_DIR}/CryptoUtil
    ${CMAKE_SOURCE_DIR}/KeyFinderLib
    ${CMAKE_SOURCE_DIR}/CudaKeySearchDevice
    ${CMAKE_SOURCE_DIR}/cudaMath
    ${CMAKE_SOURCE_DIR}/cudaUtil
    ${CMAKE_SOURCE_DIR}/secp256k1lib
    ${CMAKE_SOURCE_DIR}/Logger
)

# Add subdirectories
add_subdirectory(util)
add_subdirectory(CryptoUtil)
add_subdirectory(secp256k1lib)
add_subdirectory(AddressUtil)
add_subdirectory(CmdParse)
add_subdirectory(Logger)
add_subdirectory(KeyFinderLib)
add_subdirectory(cudaUtil)
add_subdirectory(CudaKeySearchDevice)
add_subdirectory(KeyFinder)
add_subdirectory(AddrGen)
add_subdirectory(cudaInfo)

# Add benchmark subdirectory if Google Benchmark is available
find_package(benchmark CONFIG QUIET)
if(benchmark_FOUND)
    message(STATUS "Google Benchmark found - building benchmarks")
    add_subdirectory(benchmark)
else()
    message(STATUS "Google Benchmark not found - skipping benchmarks")
endif()

# Enable testing
enable_testing()

# Add test for cuBitCrack with known result
# This test searches for a private key in the range 1 to 3ffffffffffffffff
# The expected result is 0000000000000000000000000000000000000000000000000000000000000007
# for address 14oFNXucftsHiUMY8uctg6N487riuyXs4h
add_test(
    NAME cuBitCrack_keyspace_test
    COMMAND cuBitCrack --keyspace 00000000000000001:3ffffffffffffffff -c 14oFNXucftsHiUMY8uctg6N487riuyXs4h
    WORKING_DIRECTORY ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}
)

# Set test properties
set_tests_properties(cuBitCrack_keyspace_test PROPERTIES
    PASS_REGULAR_EXPRESSION "0000000000000000000000000000000000000000000000000000000000000007"
    LABELS "functional"
    TIMEOUT 300
)
