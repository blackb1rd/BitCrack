# BitCrack Benchmark Suite

GPU performance benchmarks using Google Benchmark framework.

## Quick Start

```bash
# Run all benchmarks
./run_benchmark.sh

# Run specific benchmark
./run_benchmark.sh --filter BM_GPUStep --min-time 3s

# View results
xdg-open results/benchmark_chart.html
```

## Prerequisites

### Build Requirements

- CMake 3.18+
- CUDA Toolkit 11.0+
- vcpkg (for Google Benchmark)
- NVIDIA GPU with compute capability 5.0+

### Runtime Requirements

- NVIDIA GPU with CUDA support
- nvidia-smi (comes with NVIDIA drivers)
- Python 3 and jq (for chart generation)

## Building

The benchmark is built as part of the main BitCrack project:

```bash
# Build with vcpkg preset
cmake --preset release-vcpkg
cmake --build bin/build/release --target BitCrackBenchmark

# Or use debug build
cmake --preset debug-vcpkg
cmake --build bin/build/debug --target BitCrackBenchmark
```

The benchmark binary will be located at:
- Release: `bin/build/release/bin/BitCrackBenchmark`
- Debug: `bin/build/debug/bin/BitCrackBenchmark`

## Running Benchmarks

### Using the Wrapper Script (Recommended)

The `run_benchmark.sh` script provides an easy interface:

```bash
# Run all benchmarks with default settings
./run_benchmark.sh

# Run only GPU step benchmarks
./run_benchmark.sh --filter BM_GPUStep

# Run with longer duration for more accurate results
./run_benchmark.sh --min-time 5s

# Run with repetitions for statistical analysis
./run_benchmark.sh --repetitions 5

# Combine options
./run_benchmark.sh --filter "BM_GPU.*" --min-time 3s --repetitions 3
```


### Running Directly

You can also run the benchmark binary directly:

```bash
# Run all benchmarks
../bin/build/release/bin/BitCrackBenchmark

# Save to JSON
../bin/build/release/bin/BitCrackBenchmark \
  --benchmark_format=json \
  --benchmark_out=results/benchmark_$(date +%Y%m%d_%H%M%S).json

# Filter benchmarks
../bin/build/release/bin/BitCrackBenchmark --benchmark_filter=BM_GPUStep

# List available benchmarks
../bin/build/release/bin/BitCrackBenchmark --benchmark_list_tests
```

## Available Benchmarks

| Benchmark | Description | Typical Time |
|-----------|-------------|--------------|
| `BM_SmallKeyspace` | Small keyspace search (2^20 keys) | ~10ms |
| `BM_MediumKeyspace` | Medium keyspace search (2^28 keys) | ~2s |
| `BM_GPUInitialization` | GPU device initialization overhead | ~250ms |
| `BM_GPUStep` | Raw GPU throughput per iteration | ~2ms |
| `BM_GPUConfig/32/256/32` | Default GPU config (32 blocks, 256 threads, 32 points) | ~2ms |
| `BM_GPUConfig/64/256/32` | More blocks config | ~3ms |

## Performance Metrics

The benchmarks measure:

- **Keys/s**: Throughput in billions of keys per second (GKeys/s)
- **Real Time**: Wall-clock time per iteration
- **CPU Time**: CPU time spent (typically low for GPU work)
- **Iterations**: Number of times the benchmark ran

Example output:
```
BM_GPUStep    1.81 ms    0.023 ms    10000    Keys/s=11.3G/s
```

## Results and Charts

### Automatic Chart Generation

The `run_benchmark.sh` script automatically:

1. Runs the benchmark suite
2. Saves results to `results/benchmark_YYYYMMDD_HHMMSS.json`
3. Updates `results/LATEST.json` symlink
4. Generates `results/benchmark_chart.html` with interactive visualizations

All in one command! No separate chart generation step needed.

### Viewing Charts

```bash
# After running benchmark, view the chart
xdg-open results/benchmark_chart.html

# Or open in browser
firefox results/benchmark_chart.html
```

The chart includes:

- **Line graphs** showing Keys/s performance trends across benchmark runs
- **Bar charts** comparing execution times
- **Interactive tooltips** with git commit, branch, and dirty status
- **Statistics cards** showing peak performance and best times
- **Git tracking** - each data point shows the git commit it was run on

## Tracking Benchmark Results

Benchmark results are timestamped and ignored by git by default to prevent repository bloat. However, you can track important results:

### Git Commit Tracking

**New:** Benchmark results now automatically include git commit metadata for performance regression tracking:

- **Commit Hash**: Short SHA of the current commit (e.g., `ed79789`)
- **Branch Name**: The active git branch (e.g., `main`)
- **Dirty Flag**: Indicates if working directory has uncommitted changes

This metadata appears in:
- **Chart labels**: `2025-11-06 19:31 (ed79789)`
- **Tooltips**: Shows branch name and dirty status when hovering over data points
- **JSON context**: Available in `.context.git_commit`, `.context.git_branch`, `.context.git_dirty`

This allows you to correlate performance changes with specific code commits, making it easy to identify performance regressions or improvements.

### Method 1: Track Latest Result (Recommended)

The `LATEST.json` and `benchmark_chart.html` files are automatically updated and tracked in git:

```bash
# After running benchmark
./run_benchmark.sh

# View the chart
xdg-open results/benchmark_chart.html

# Commit the latest result
cd ..
git add benchmark/results/LATEST.json benchmark/results/benchmark_chart.html
git commit -m "Update benchmark results - $(date +%Y-%m-%d)"
```

### Method 2: Track Specific Timestamped File

To track a specific timestamped file:

```bash
# Force add a specific timestamped file
git add -f results/benchmark_20251106_120000.json
git commit -m "Add specific benchmark: GTX 1660 Ti baseline"
```

## Configuration Options

### Google Benchmark Options

When running the binary directly, you can use standard Google Benchmark options:

```bash
--benchmark_min_time=<seconds>    # Minimum time per benchmark
--benchmark_repetitions=<n>       # Repeat each benchmark n times
--benchmark_format=<json|console> # Output format
--benchmark_out=<filename>        # Output file
--benchmark_filter=<regex>        # Filter benchmarks by name
--benchmark_list_tests            # List all benchmarks
--benchmark_counters_tabular=true # Display counters in table format
```

## Interpreting Results

### Keys/Second Performance

- **< 5 GKeys/s**: Poor performance, check GPU utilization
- **5-10 GKeys/s**: Acceptable, may need tuning
- **10-15 GKeys/s**: Good performance (typical for GTX 1660 Ti)
- **15-20 GKeys/s**: Excellent performance
- **> 20 GKeys/s**: Outstanding (high-end GPU or optimal config)

### GPU Configuration Impact

The `BM_GPUConfig/*` benchmarks show how different settings affect performance:

- **More blocks** (32 → 64): Usually increases throughput but may hit memory limits
- **More threads** (256 → 512): May improve or degrade depending on GPU
- **More points** (32 → 64): Increases work per thread, may improve efficiency

## Troubleshooting

### Benchmark Binary Not Found

```bash
# Build the benchmark first
cmake --build bin/build/release --target BitCrackBenchmark
```

### GPU Not Detected

```bash
# Check NVIDIA driver
nvidia-smi

# Verify CUDA is available
nvcc --version
```

### Low Performance

1. Check GPU isn't throttling:

   ```bash
   nvidia-smi dmon -i 0 -s pucvmet
   ```

2. Verify you're using the release build:

   ```bash
   cmake --build bin/build/release --target BitCrackBenchmark
   ```

3. Try different GPU configurations:

   ```bash
   ./run_benchmark.sh --filter BM_GPUConfig
   ```

### Chart Generation Fails

Ensure Python 3 and jq are installed:

```bash
sudo apt-get install python3 jq
```

### Permission Denied

```bash
# Make script executable
chmod +x run_benchmark.sh
```

## Performance Tips

1. **Cooling**: Ensure adequate cooling for sustained benchmark runs
2. **Monitoring**: Use `nvidia-smi -l 1` in another terminal to monitor GPU usage
3. **Release Builds**: Always use release builds for accurate performance measurements
4. **Repetitions**: Use `--repetitions` for statistical significance

## Files

## Files

- `benchmark_main.cpp` - Benchmark source code
- `CMakeLists.txt` - CMake build configuration
- `run_benchmark.sh` - All-in-one benchmark runner (runs tests + generates charts)
- `BENCHMARK_GUIDE.md` - Comprehensive documentation
- `results/` - Benchmark results and charts
  - `LATEST.json` - Symlink to most recent results
  - `benchmark_chart.html` - Interactive performance chart
  - `benchmark_YYYYMMDD_HHMMSS.json` - Individual benchmark results

## CI/CD Integration

This benchmark system is designed for **local execution only** since GitHub Actions doesn't provide GPU runners. The results can be committed to the repository for tracking performance over time.

## Example Workflow

```bash
# 1. Run benchmark
./run_benchmark.sh

# 2. Review results
cat results/LATEST.json | jq '.benchmarks[] | {name, "Keys/s"}'

# 3. View chart
xdg-open results/benchmark_chart.html

# 4. Commit results (optional)
git add results/LATEST.json results/benchmark_chart.html
git commit -m "Update benchmark results - $(date +%Y-%m-%d)"
```

## Further Reading

- [BENCHMARK_GUIDE.md](BENCHMARK_GUIDE.md) - Comprehensive guide
- [Google Benchmark Documentation](https://github.com/google/benchmark)
- [CUDA Best Practices](https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/)

## Notes

- GitHub Actions CI does **not** run GPU benchmarks (no GPU available)
- All GPU benchmarks must be run locally or on systems with CUDA hardware
- Results are stored locally and can be version controlled if desired
- Benchmark results automatically include git commit metadata for performance tracking
