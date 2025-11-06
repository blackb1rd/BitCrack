# BitCrack Benchmark Guide

## Overview

The BitCrack benchmark system uses **Google Benchmark** to measure GPU key search performance. The benchmarks now run **actual KeyFinder searches** using the same CUDA kernels as `cuBitCrack`, providing real-world performance metrics.

## Running Benchmarks

### Quick Start

```bash
# Build the benchmark
cmake --build bin/build/release --target BitCrackBenchmark

# Run all benchmarks
./bin/build/release/bin/BitCrackBenchmark

# Run specific benchmarks
./bin/build/release/bin/BitCrackBenchmark --benchmark_filter=BM_GPUStep

# Run with longer duration for more accurate results
./bin/build/release/bin/BitCrackBenchmark --benchmark_min_time=5s
```

### Save Results to JSON

```bash
# Save benchmark results
./bin/build/release/bin/BitCrackBenchmark \
  --benchmark_format=json \
  --benchmark_out=benchmark/results/benchmark_$(date +%Y%m%d_%H%M%S).json \
  --benchmark_min_time=2s
```

## Available Benchmarks

### 1. BM_SmallKeyspace
- Searches a small keyspace (2^20 keys)
- Target: `14oFNXucftsHiUMY8uctg6N487riuyXs4h`
- Measures end-to-end search performance

### 2. BM_MediumKeyspace
- Searches a medium keyspace (2^28 keys)
- Target: `1L5sU9qvJeuwQUdt4y1eiLmquFxKjtHr3E`
- Measures sustained search performance

### 3. BM_GPUInitialization
- Measures GPU device initialization overhead
- Typical: ~250ms
- Important for cold-start scenarios

### 4. BM_GPUStep
- Measures raw GPU throughput per kernel iteration
- **Key metric**: Keys/second performance
- Typical: ~11 GKeys/s (default config)

### 5. BM_GPUConfig/*
- Tests different GPU configurations
- Benchmarks various block/thread/point combinations:
  - `32/256/32` - Default config (11 GKeys/s)
  - `64/256/32` - More blocks (19 GKeys/s) ⚡
  - `32/512/32` - More threads
  - `32/256/64` - More points per thread

## Generating Charts

### Automatic Chart Generation

```bash
# Generate HTML chart from all JSON results
cd benchmark
./generate_gbench_chart.sh
```

### View Charts

Open the generated chart:
```bash
# Open in default browser (Linux)
xdg-open benchmark/results/benchmark_chart.html

# Or navigate directly
firefox benchmark/results/benchmark_chart.html
```

### Chart Features

The HTML chart displays:
- **Keys/Second Performance** - Line chart showing throughput trends
- **Execution Time Comparison** - Bar chart showing run times
- **Peak Performance Stats** - Cards showing best results
- **Interactive tooltips** - Hover for detailed metrics

## Performance Metrics

### Understanding the Output

```
BM_GPUStep    1.81 ms    0.023 ms    10000    Keys/s=11.3057G/s
              ↑          ↑           ↑        ↑
              Real time  CPU time    Iters    Throughput
```

- **Real time**: Wall-clock time per iteration
- **CPU time**: CPU time spent (low for GPU work)
- **Iterations**: Number of times benchmark ran
- **Keys/s**: Billion keys per second (GKeys/s)

### Expected Performance

**GTX 1660 Ti** (reference):
- BM_GPUStep: ~11 GKeys/s (32 blocks)
- BM_GPUStep: ~19 GKeys/s (64 blocks)
- BM_GPUInitialization: ~250ms

Your mileage may vary depending on:
- GPU model and compute capability
- CUDA driver version
- Memory bandwidth
- Power/thermal limits

## Benchmark vs cuBitCrack

### Are they the same?

**Yes!** The benchmarks now use the **exact same code path** as `cuBitCrack`:

1. ✅ Same `KeyFinder` API
2. ✅ Same `CudaKeySearchDevice` CUDA kernels
3. ✅ Same EC secp256k1 point generation
4. ✅ Same SHA256 + RIPEMD160 hashing
5. ✅ Same address matching logic

### Differences

The only differences are:
- **Duration**: Benchmarks run for shorter time (configurable via `--benchmark_min_time`)
- **Automation**: Benchmarks are repeatable and save JSON results
- **Metrics**: Google Benchmark provides statistical analysis

## Optimization Tips

### Finding Best Configuration

Run the GPU config benchmarks to find your optimal settings:

```bash
./bin/build/release/bin/BitCrackBenchmark \
  --benchmark_filter=BM_GPUConfig \
  --benchmark_min_time=3s
```

Then use the best config in `cuBitCrack`:
```bash
./bin/cuBitCrack -b 64 -t 256 -p 32 <address>
```

### Benchmark Options

```bash
# List all benchmarks
./bin/build/release/bin/BitCrackBenchmark --benchmark_list_tests

# Run with repetitions for statistical significance
./bin/build/release/bin/BitCrackBenchmark \
  --benchmark_repetitions=5 \
  --benchmark_report_aggregates_only=true

# Display counters
./bin/build/release/bin/BitCrackBenchmark \
  --benchmark_counters_tabular=true
```

## Continuous Integration

### Automated Benchmark Tracking

1. Run benchmarks regularly:
```bash
crontab -e
# Add:
0 */6 * * * cd /path/to/BitCrack && ./bin/build/release/bin/BitCrackBenchmark --benchmark_format=json --benchmark_out=benchmark/results/benchmark_$(date +\%Y\%m\%d_\%H\%M\%S).json
```

2. Generate charts automatically:
```bash
cd benchmark && ./generate_gbench_chart.sh
```

3. Track performance regressions over time in the HTML chart

## Troubleshooting

### Benchmark Crashes

Some GPU configurations may exceed device limits:
```bash
# Run only stable configs
./bin/build/release/bin/BitCrackBenchmark \
  --benchmark_filter="BM_GPUStep|BM_GPUConfig/32/256/32|BM_GPUConfig/64/256/32"
```

### Low Performance

Check:
1. GPU not throttling: `nvidia-smi` (check temperature, power limit)
2. Correct device selected: Benchmark uses GPU 0 by default
3. CUDA version compatibility: Requires CUDA 11.0+

### Chart Generation Issues

Ensure Python 3 and jq are installed:
```bash
sudo apt-get install python3 jq
```

## Further Reading

- [Google Benchmark Documentation](https://github.com/google/benchmark)
- [CUDA Best Practices Guide](https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/)
- [BitCrack README](../README.md)
