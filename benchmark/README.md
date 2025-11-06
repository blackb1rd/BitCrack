# BitCrack Benchmark Suite# BitCrack Benchmark Suite



GPU performance benchmarks using Google Benchmark framework.This directory contains tools for running GPU benchmarks of BitCrack in a controlled Docker environment with resource limits.



## Quick Start## Prerequisites



```bash- Docker installed and running

# Run all benchmarks- NVIDIA Docker runtime (nvidia-docker2 or nvidia-container-toolkit)

./run_benchmark.sh- CUDA-capable GPU



# Run specific benchmark### Testing Your Setup

./run_benchmark.sh --filter BM_GPUStep --min-time 3s

Before running benchmarks, verify your Docker GPU setup:

# View results

xdg-open results/benchmark_chart.html```bash

```./test_gpu_setup.sh

```

## Prerequisites

This will check:

### Build Requirements- Docker installation and daemon

- NVIDIA driver installation

- CMake 3.18+- NVIDIA Docker runtime

- CUDA Toolkit 11.0+- GPU accessibility from containers

- vcpkg (for Google Benchmark)

- NVIDIA GPU with compute capability 5.0+### Installing NVIDIA Docker Runtime



### Runtime Requirements**Ubuntu/Debian:**



- NVIDIA GPU with CUDA support```bash

- nvidia-smi (comes with NVIDIA drivers)# Add NVIDIA package repositories

- Python 3 and jq (for chart generation)distribution=$(. /etc/os-release;echo $ID$VERSION_ID)

curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add -

## Buildingcurl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | sudo tee /etc/apt/sources.list.d/nvidia-docker.list



The benchmark is built as part of the main BitCrack project:# Install nvidia-docker2

sudo apt-get update

```bashsudo apt-get install -y nvidia-docker2

# Build with vcpkg presetsudo systemctl restart docker

cmake --preset release-vcpkg

cmake --build bin/build/release --target BitCrackBenchmark# Test installation

docker run --rm --gpus all nvidia/cuda:12.0.0-base-ubuntu22.04 nvidia-smi

# Or use debug build```

cmake --preset debug-vcpkg

cmake --build bin/build/debug --target BitCrackBenchmark## Quick Start

```

### Run Default Benchmark

The benchmark binary will be located at:

- Release: `bin/build/release/bin/BitCrackBenchmark````bash

- Debug: `bin/build/debug/bin/BitCrackBenchmark`cd benchmark

chmod +x run_benchmark.sh

## Running Benchmarks./run_benchmark.sh

```

### Using the Wrapper Script (Recommended)

This will:

The `run_benchmark.sh` script provides an easy interface:1. Build a Docker image with BitCrack

2. Run benchmarks with default resource limits (2 CPUs, 4GB RAM)

```bash3. Save results to `benchmark/results/` with timestamps

# Run all benchmarks with default settings (2s min time)

./run_benchmark.sh### Run with Custom Resource Limits



# Run only GPU step benchmarks```bash

./run_benchmark.sh --filter BM_GPUStep# Use 4 CPUs, 8GB RAM, GPU device 1

CPU_LIMIT=4 MEMORY_LIMIT=8g GPU_DEVICE=1 ./run_benchmark.sh

# Run with longer duration for more accurate results```

./run_benchmark.sh --min-time 5s

### Skip Docker Rebuild

# Run with repetitions for statistical analysis

./run_benchmark.sh --repetitions 5If you've already built the image and want to run benchmarks again:



# Combine options```bash

./run_benchmark.sh --filter "BM_GPU.*" --min-time 3s --repetitions 3./run_benchmark.sh --skip-build

``````



### Running Directly## Resource Limits



You can also run the benchmark binary directly:The benchmark script supports the following resource constraints:



```bash| Variable | Default | Description |

# Run all benchmarks|----------|---------|-------------|

../bin/build/release/bin/BitCrackBenchmark| `CPU_LIMIT` | `2` | Number of CPU cores |

| `MEMORY_LIMIT` | `4g` | Memory limit (e.g., 2g, 4g, 8g) |

# Save to JSON| `GPU_DEVICE` | `0` | GPU device ID to use |

../bin/build/release/bin/BitCrackBenchmark \

  --benchmark_format=json \## Benchmark Tests

  --benchmark_out=results/benchmark_$(date +%Y%m%d_%H%M%S).json

The script includes predefined test cases:

# Filter benchmarks

../bin/build/release/bin/BitCrackBenchmark --benchmark_filter=BM_GPUStep1. **Small Keyspace Test**

   - Keyspace: `00000000000000001:3ffffffffffffffff`

# List available benchmarks   - Target: `19ZewH8Kk1PDbSNdJ97FP4EiCjTRaZMZQA`

../bin/build/release/bin/BitCrackBenchmark --benchmark_list_tests   - Purpose: Quick validation test with known result

```

2. **Medium Keyspace Test**

## Available Benchmarks   - Keyspace: `1:10000000`

   - Target: `1FshYsUh3mqgsG29XpZ23eLjWV8Ur3VwH`

| Benchmark | Description | Typical Time |   - Purpose: Performance measurement

|-----------|-------------|--------------|

| `BM_SmallKeyspace` | Small keyspace search (2^20 keys) | ~10ms |## Output Files

| `BM_MediumKeyspace` | Medium keyspace search (2^28 keys) | ~2s |

| `BM_GPUInitialization` | GPU device initialization overhead | ~250ms |Each benchmark run creates timestamped files in `benchmark/results/`:

| `BM_GPUStep` | Raw GPU throughput per iteration | ~2ms |

| `BM_GPUConfig/32/256/32` | Default GPU config (32 blocks, 256 threads, 32 points) | ~2ms |- `benchmark_YYYYMMDD_HHMMSS.json` - Raw benchmark data in JSON format

| `BM_GPUConfig/64/256/32` | More blocks config | ~3ms |- `benchmark_YYYYMMDD_HHMMSS.md` - Human-readable report in Markdown

- `system_info_YYYYMMDD_HHMMSS.txt` - System configuration details

## Performance Metrics

### Example Output Structure

The benchmarks measure:

```

- **Keys/s**: Throughput in billions of keys per second (GKeys/s)benchmark/

- **Real Time**: Wall-clock time per iteration├── Dockerfile

- **CPU Time**: CPU time spent (typically low for GPU work)├── README.md

- **Iterations**: Number of times the benchmark ran├── run_benchmark.sh

├── generate_chart.sh               # Generate HTML chart from results

Example output:└── results/

```    ├── LATEST.md                    # Latest run (tracked in git)

BM_GPUStep    1.81 ms    0.023 ms    10000    Keys/s=11.3G/s    ├── benchmark_chart.html         # Visual chart (tracked in git)

```    ├── benchmark_20251106_120000.json  # Raw data (ignored)

    ├── benchmark_20251106_120000.md    # Report (ignored)

## Results and Charts    └── system_info_20251106_120000.txt # System info (ignored)

```

### Automatic Chart Generation

## Visual Charts

The `run_benchmark.sh` script automatically:

1. Saves benchmark results to `results/benchmark_YYYYMMDD_HHMMSS.json`The benchmark automatically generates an interactive HTML chart showing performance trends:

2. Updates `results/LATEST.json` symlink

3. Generates `results/benchmark_chart.html` with interactive visualizations```bash

# Chart is automatically generated after each run

### Manual Chart Generation./run_benchmark.sh



```bash# Open the chart in your browser

./generate_gbench_chart.shxdg-open results/benchmark_chart.html

```# or

firefox results/benchmark_chart.html

This creates an HTML chart showing:```

- Keys/second performance trends over time

- Execution time comparisonsThe chart includes:

- Peak performance statistics

- **Line graphs** comparing performance across commits

### Viewing Charts- **Interactive tooltips** with detailed metrics

- **Statistics cards** showing min/max/average performance

```bash- **Multiple test comparison** on the same graph

# Linux

xdg-open results/benchmark_chart.htmlThe chart combines data from:



# Or open in browser1. `LATEST.md` - Most recent benchmark

firefox results/benchmark_chart.html2. All timestamped `benchmark_*.md` files in results/

```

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

## Configuration Options

Benchmark results are timestamped and ignored by git by default to prevent repository bloat. However, you can track important results:

### Environment Variables

### Method 1: Track Latest Result (Recommended)

```bash

# Specify build directoryThe `LATEST.md` and `benchmark_chart.html` files are automatically updated and tracked in git:

BUILD_DIR=bin/build/debug ./run_benchmark.sh

```bash

# Set minimum time per benchmark# After running benchmark

BENCHMARK_MIN_TIME=5s ./run_benchmark.sh./run_benchmark.sh



# Filter benchmarks# View the chart

BENCHMARK_FILTER=BM_GPUStep ./run_benchmark.shxdg-open results/benchmark_chart.html



# Number of repetitions# Commit the latest result

BENCHMARK_REPETITIONS=5 ./run_benchmark.shcd ..

```git add benchmark/results/LATEST.md benchmark/results/benchmark_chart.html

git commit -m "Update benchmark results - $(date +%Y-%m-%d)"

### Google Benchmark Options```



When running the binary directly, you can use standard Google Benchmark options:### Method 2: Track Specific Timestamped File



```bashTo track a specific timestamped file:

--benchmark_min_time=<seconds>    # Minimum time per benchmark

--benchmark_repetitions=<n>       # Repeat each benchmark n times```bash

--benchmark_format=<json|console> # Output format# Force add a specific timestamped file

--benchmark_out=<filename>        # Output filegit add -f results/benchmark_20251106_120000.md

--benchmark_filter=<regex>        # Filter benchmarks by namegit commit -m "Add specific benchmark: GTX 1660 Ti baseline"

--benchmark_list_tests            # List all benchmarks```

--benchmark_counters_tabular=true # Display counters in table format

```## Manual Docker Usage



## Interpreting Results### Build the Image



### Keys/Second Performance```bash

docker build -t bitcrack-benchmark:latest -f benchmark/Dockerfile .

- **< 5 GKeys/s**: Poor performance, check GPU utilization```

- **5-10 GKeys/s**: Acceptable, may need tuning

- **10-15 GKeys/s**: Good performance (typical for GTX 1660 Ti)### Run Benchmark Manually

- **15-20 GKeys/s**: Excellent performance

- **> 20 GKeys/s**: Outstanding (high-end GPU or optimal config)```bash

docker run --rm \

### GPU Configuration Impact  --gpus device=0 \

  --cpus=2 \

The `BM_GPUConfig/*` benchmarks show how different settings affect performance:  --memory=4g \

  bitcrack-benchmark:latest \

- **More blocks** (32 → 64): Usually increases throughput but may hit memory limits  /app/build/bin/cuBitCrack --keyspace 1:10000000 -c 1FshYsUh3mqgsG29XpZ23eLjWV8Ur3VwH

- **More threads** (256 → 512): May improve or degrade depending on GPU```

- **More points** (32 → 64): Increases work per thread, may improve efficiency

### Interactive Shell

## Troubleshooting

```bash

### Benchmark Binary Not Founddocker run -it \

  --gpus device=0 \

```bash  --cpus=2 \

# Build the benchmark first  --memory=4g \

cmake --build bin/build/release --target BitCrackBenchmark  bitcrack-benchmark:latest \

```  /bin/bash

```

### GPU Not Detected

## Adding Custom Benchmark Tests

```bash

# Check NVIDIA driverEdit `run_benchmark.sh` and add entries to the `BENCHMARK_TESTS` array:

nvidia-smi

```bash

# Verify CUDA is availabledeclare -a BENCHMARK_TESTS=(

nvcc --version    "test_name:keyspace_start:keyspace_end:target_address"

```    "custom_test:1000:2000:1YourBitcoinAddressHere"

)

### Low Performance```



1. Check GPU isn't throttling:## Troubleshooting

   ```bash

   nvidia-smi dmon -i 0 -s pucvmet### GPU Not Found

   ```

```bash

2. Verify you're using the release build:# Check if NVIDIA runtime is available

   ```bashdocker run --rm --gpus all nvidia/cuda:12.0.0-base-ubuntu22.04 nvidia-smi

   ./run_benchmark.sh --build-dir bin/build/release

   ```# List available GPUs

nvidia-smi -L

3. Try different GPU configurations:```

   ```bash

   ./run_benchmark.sh --filter BM_GPUConfig### Docker Build Fails

   ```

```bash

### Chart Generation Fails# Check Docker daemon is running

sudo systemctl status docker

Ensure Python 3 and jq are installed:

```bash# Clean up old builds

sudo apt-get install python3 jqdocker system prune -a

``````



## Continuous Integration### Permission Denied



To track performance over time:```bash

# Make script executable

```bashchmod +x run_benchmark.sh

# Run daily benchmarks

0 0 * * * cd /path/to/BitCrack/benchmark && ./run_benchmark.sh# Add user to docker group

sudo usermod -aG docker $USER

# Generate charts weekly# Log out and back in for group changes to take effect

0 0 * * 0 cd /path/to/BitCrack/benchmark && ./generate_gbench_chart.sh```

```

## Performance Tips

## Files

1. **GPU Selection**: Use `GPU_DEVICE` to select the appropriate GPU if you have multiple

- `benchmark_main.cpp` - Benchmark source code2. **Resource Allocation**: Start conservative and increase limits based on your system

- `CMakeLists.txt` - CMake build configuration3. **Cooling**: Ensure adequate cooling for sustained benchmark runs

- `run_benchmark.sh` - Wrapper script for running benchmarks4. **Monitoring**: Use `nvidia-smi -l 1` in another terminal to monitor GPU usage

- `generate_gbench_chart.sh` - Chart generation script

- `BENCHMARK_GUIDE.md` - Comprehensive documentation## CI/CD Integration

- `results/` - Benchmark results and charts

  - `LATEST.json` - Symlink to most recent resultsThis benchmark system is designed for **local execution only** since GitHub Actions doesn't provide GPU runners. The results can be committed to the repository for tracking performance over time.

  - `benchmark_chart.html` - Interactive performance chart

  - `benchmark_YYYYMMDD_HHMMSS.json` - Individual benchmark results## Example Workflow



## Further Reading```bash

# 1. Run benchmark

- [BENCHMARK_GUIDE.md](BENCHMARK_GUIDE.md) - Comprehensive guide./run_benchmark.sh

- [Google Benchmark Documentation](https://github.com/google/benchmark)

- [CUDA Best Practices](https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/)# 2. Review results

cat results/benchmark_*.md | tail -50

# 3. Commit results (optional)
git add results/
git commit -m "Add benchmark results for $(date +%Y-%m-%d)"
```

## Notes

- GitHub Actions CI does **not** run GPU benchmarks (no GPU available)
- All GPU benchmarks must be run locally or on systems with CUDA hardware
- Results are stored locally and can be version controlled if desired
- Resource limits help ensure consistent and reproducible benchmarks
