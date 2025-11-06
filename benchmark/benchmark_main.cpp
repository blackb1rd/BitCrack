#include <benchmark/benchmark.h>
#include <cuda_runtime.h>
#include <atomic>
#include "../KeyFinderLib/KeyFinder.h"
#include "../KeyFinderLib/KeySearchDevice.h"
#include "../CudaKeySearchDevice/CudaKeySearchDevice.h"
#include "../AddressUtil/AddressUtil.h"

// Global variables to track search results and status
static std::atomic<uint64_t> g_totalKeys(0);
static std::atomic<uint64_t> g_totalTime(0);
static std::atomic<bool> g_foundKey(false);

// Callback for when a key is found
void benchmarkResultCallback(KeySearchResult result) {
    g_foundKey = true;
}

// Callback for status updates
void benchmarkStatusCallback(KeySearchStatus status) {
    g_totalKeys = status.total;
    g_totalTime = status.totalTime;
}

// Benchmark for small keyspace search (puzzle #17: 2^16 keys)
static void BM_SmallKeyspace(benchmark::State& state) {
    std::string targetAddress = "14oFNXucftsHiUMY8uctg6N487riuyXs4h";
    secp256k1::uint256 startKey("00000000000000001");
    secp256k1::uint256 endKey("000000000000fffff"); // 2^20 keys for quick benchmark

    // Initialize once
    if (state.thread_index() == 0) {
        g_totalKeys = 0;
        g_totalTime = 0;
        g_foundKey = false;
    }

    for (auto _ : state) {
        state.PauseTiming();

        // Create device context (default: 32 blocks, 256 threads, 32 points per thread)
        KeySearchDevice* device = new CudaKeySearchDevice(0, 256, 32, 32);

        // Create KeyFinder instance
        KeyFinder finder(startKey, endKey, PointCompressionType::COMPRESSED, device, 1);

        // Set target address
        std::vector<std::string> targets = {targetAddress};
        finder.setTargets(targets);

        // Set callbacks
        finder.setResultCallback(benchmarkResultCallback);
        finder.setStatusCallback(benchmarkStatusCallback);
        finder.setStatusInterval(1000); // Update every second

        // Initialize
        finder.init();

        state.ResumeTiming();

        // Run the search
        finder.run();

        state.PauseTiming();
        delete device;
        state.ResumeTiming();
    }

    // Report keys processed
    state.SetItemsProcessed(g_totalKeys.load());
    state.counters["Keys/s"] = benchmark::Counter(g_totalKeys.load(), benchmark::Counter::kIsRate);
}

// Benchmark for medium keyspace search (puzzle #30: 2^30 keys)
static void BM_MediumKeyspace(benchmark::State& state) {
    std::string targetAddress = "1L5sU9qvJeuwQUdt4y1eiLmquFxKjtHr3E";
    secp256k1::uint256 startKey("20000000000000000");
    secp256k1::uint256 endKey("2000000000fffffff"); // 2^28 keys for benchmark

    if (state.thread_index() == 0) {
        g_totalKeys = 0;
        g_totalTime = 0;
        g_foundKey = false;
    }

    for (auto _ : state) {
        state.PauseTiming();

        KeySearchDevice* device = new CudaKeySearchDevice(0, 256, 32, 32);
        KeyFinder finder(startKey, endKey, PointCompressionType::COMPRESSED, device, 1);

        std::vector<std::string> targets = {targetAddress};
        finder.setTargets(targets);
        finder.setResultCallback(benchmarkResultCallback);
        finder.setStatusCallback(benchmarkStatusCallback);
        finder.setStatusInterval(1000);
        finder.init();

        state.ResumeTiming();
        finder.run();

        state.PauseTiming();
        delete device;
        state.ResumeTiming();
    }

    state.SetItemsProcessed(g_totalKeys.load());
    state.counters["Keys/s"] = benchmark::Counter(g_totalKeys.load(), benchmark::Counter::kIsRate);
}

// Benchmark GPU initialization overhead
static void BM_GPUInitialization(benchmark::State& state) {
    for (auto _ : state) {
        KeySearchDevice* device = new CudaKeySearchDevice(0, 256, 32, 32);

        secp256k1::uint256 startKey(1);
        device->init(startKey, PointCompressionType::COMPRESSED, 1);

        benchmark::DoNotOptimize(device);
        delete device;
    }
}

// Benchmark single GPU step performance
static void BM_GPUStep(benchmark::State& state) {
    KeySearchDevice* device = new CudaKeySearchDevice(0, 256, 32, 32);
    secp256k1::uint256 startKey(1);
    device->init(startKey, PointCompressionType::COMPRESSED, 1);

    uint64_t totalKeys = 0;
    for (auto _ : state) {
        device->doStep();
        totalKeys += device->keysPerStep();
    }

    delete device;

    state.SetItemsProcessed(totalKeys);
    state.counters["Keys/s"] = benchmark::Counter(totalKeys, benchmark::Counter::kIsRate);
}

// Benchmark with different GPU configurations
static void BM_GPUConfig(benchmark::State& state) {
    int blocks = state.range(0);
    int threads = state.range(1);
    int pointsPerThread = state.range(2);

    try {
        KeySearchDevice* device = new CudaKeySearchDevice(0, threads, pointsPerThread, blocks);
        secp256k1::uint256 startKey(1);
        device->init(startKey, PointCompressionType::COMPRESSED, 1);

        uint64_t totalKeys = 0;
        for (auto _ : state) {
            device->doStep();
            totalKeys += device->keysPerStep();
        }

        delete device;

        state.SetItemsProcessed(totalKeys);
        state.counters["Keys/s"] = benchmark::Counter(totalKeys, benchmark::Counter::kIsRate);
        state.counters["Blocks"] = blocks;
        state.counters["Threads"] = threads;
        state.counters["Points"] = pointsPerThread;
    } catch (const KeySearchException& e) {
        state.SkipWithError(e.msg.c_str());
    } catch (const std::exception& e) {
        state.SkipWithError(e.what());
    }
}

// Register benchmarks
BENCHMARK(BM_SmallKeyspace)->Unit(benchmark::kSecond)->Iterations(1);
BENCHMARK(BM_MediumKeyspace)->Unit(benchmark::kSecond)->Iterations(1);
BENCHMARK(BM_GPUInitialization)->Unit(benchmark::kMillisecond);
BENCHMARK(BM_GPUStep)->Unit(benchmark::kMillisecond);

// Test different GPU configurations (conservative settings to avoid crashes)
BENCHMARK(BM_GPUConfig)
    ->Args({32, 256, 32})   // Default - safe for all GPUs
    ->Args({64, 256, 32})   // More blocks
    ->Args({32, 256, 64})   // More points per thread
    ->Args({64, 256, 64})   // Balanced configuration
    ->Unit(benchmark::kMillisecond);

BENCHMARK_MAIN();
