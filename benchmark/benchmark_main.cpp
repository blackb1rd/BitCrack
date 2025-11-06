#include <benchmark/benchmark.h>
#include <cuda_runtime.h>
#include "../KeyFinderLib/KeyFinder.h"
#include "../AddressUtil/AddressUtil.h"

// Benchmark for small keyspace search
static void BM_SmallKeyspace(benchmark::State& state) {
    // Setup
    std::string targetAddress = "14oFNXucftsHiUMY8uctg6N487riuyXs4h";
    secp256k1::uint256 startKey("00000000000000001");
    secp256k1::uint256 endKey("3ffffffffffffffff");

    for (auto _ : state) {
        // Benchmark code here
        // Note: This is a placeholder - actual implementation would call KeyFinder
        benchmark::DoNotOptimize(targetAddress);
    }

    state.SetItemsProcessed(state.iterations());
}

// Benchmark for medium keyspace search
static void BM_MediumKeyspace(benchmark::State& state) {
    // Setup
    std::string targetAddress = "1L5sU9qvJeuwQUdt4y1eiLmquFxKjtHr3E";
    secp256k1::uint256 startKey("10000000000");
    secp256k1::uint256 endKey("1ffffffffff");

    for (auto _ : state) {
        // Benchmark code here
        benchmark::DoNotOptimize(targetAddress);
    }

    state.SetItemsProcessed(state.iterations());
}

// Benchmark GPU initialization
static void BM_GPUInitialization(benchmark::State& state) {
    for (auto _ : state) {
        cudaDeviceProp prop;
        int deviceCount;

        state.PauseTiming();
        cudaGetDeviceCount(&deviceCount);
        state.ResumeTiming();

        if (deviceCount > 0) {
            cudaGetDeviceProperties(&prop, 0);
            benchmark::DoNotOptimize(prop);
        }
    }
}

// Benchmark memory allocation
static void BM_GPUMemoryAllocation(benchmark::State& state) {
    const size_t size = state.range(0) * 1024 * 1024; // MB to bytes

    for (auto _ : state) {
        void* devPtr;
        cudaMalloc(&devPtr, size);
        benchmark::DoNotOptimize(devPtr);
        cudaFree(devPtr);
    }

    state.SetBytesProcessed(state.iterations() * size);
}

// Register benchmarks
BENCHMARK(BM_SmallKeyspace)->Unit(benchmark::kSecond);
BENCHMARK(BM_MediumKeyspace)->Unit(benchmark::kSecond);
BENCHMARK(BM_GPUInitialization)->Unit(benchmark::kMillisecond);
BENCHMARK(BM_GPUMemoryAllocation)
    ->Arg(1)    // 1 MB
    ->Arg(10)   // 10 MB
    ->Arg(100)  // 100 MB
    ->Unit(benchmark::kMillisecond);

BENCHMARK_MAIN();
