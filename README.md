# BitCrack

A tool for brute-forcing Bitcoin private keys. The main purpose of this project is to contribute to the effort of solving the [Bitcoin puzzle transaction](https://blockchain.info/tx/08389f34c98c606322740c0be6a7125d9860bb8d5cb182c02f98461e5fa6cd15): A transaction with 32 addresses that become increasingly difficult to crack.

**Note:** This version supports **CUDA only** and runs on **Linux only**. OpenCL and Windows support have been removed.

## Build Status

![Build](../../actions/workflows/build.yml/badge.svg)
![Test](../../actions/workflows/test.yml/badge.svg)

## Using BitCrack

### Usage

Use `cuBitCrack` for CUDA devices on Linux.

```
cuBitCrack [OPTIONS] [TARGETS]

Where [TARGETS] are one or more Bitcoin address

Options:

-i, --in FILE
    Read addresses from FILE, one address per line. If FILE is "-" then stdin is read

-o, --out FILE
    Append private keys to FILE, one per line

-d, --device N
    Use device with ID equal to N

-b, --blocks BLOCKS
    The number of CUDA blocks

-t, --threads THREADS
    Threads per block

-p, --points NUMBER
    Each thread will process NUMBER keys at a time

--keyspace KEYSPACE
    Specify the range of keys to search, where KEYSPACE is in the format,

	START:END start at key START, end at key END
	START:+COUNT start at key START and end at key START + COUNT
    :END start at key 1 and end at key END
	:+COUNT start at key 1 and end at key 1 + COUNT

-c, --compressed
    Search for compressed keys (default). Can be used with -u to also search uncompressed keys

-u, --uncompressed
    Search for uncompressed keys, can be used with -c to search compressed keys

--compression MODE
    Specify the compression mode, where MODE is 'compressed' or 'uncompressed' or 'both'

--list-devices
    List available devices

--stride NUMBER
    Increment by NUMBER

--share M/N
    Divide the keyspace into N equal sized shares, process the Mth share

--continue FILE
    Save/load progress from FILE
```

### Examples

The simplest usage, the keyspace will begin at 0, and the CUDA parameters will be chosen automatically
```
cuBitCrack 1FshYsUh3mqgsG29XpZ23eLjWV8Ur3VwH
```

Multiple keys can be searched at once with minimal impact to performance. Provide the keys on the command line, or in a file with one address per line
```
cuBitCrack 1FshYsUh3mqgsG29XpZ23eLjWV8Ur3VwH 15JhYXn6Mx3oF4Y7PcTAv2wVVAuCFFQNiP 19EEC52krRUK1RkUAEZmQdjTyHT7Gp1TYT
```

To start the search at a specific private key, use the `--keyspace` option:

```
cuBitCrack --keyspace 766519C977831678F0000000000 1FshYsUh3mqgsG29XpZ23eLjWV8Ur3VwH
```

The `--keyspace` option can also be used to search a specific range:

```
cuBitCrack --keyspace 80000000:ffffffff 1FshYsUh3mqgsG29XpZ23eLjWV8Ur3VwH
```

To periodically save progress, the `--continue` option can be used. This is useful for recovering
after an unexpected interruption:

```
cuBitCrack --keyspace 80000000:ffffffff 1FshYsUh3mqgsG29XpZ23eLjWV8Ur3VwH
...
GeForce GT 640   224/1024MB | 1 target 10.33 MKey/s (1,244,659,712 total) [00:01:58]
^C
cuBitCrack --keyspace 80000000:ffffffff 1FshYsUh3mqgsG29XpZ23eLjWV8Ur3VwH
...
GeForce GT 640   224/1024MB | 1 target 10.33 MKey/s (1,357,905,920 total) [00:02:12]
```


Use the `-b,` `-t` and `-p` options to specify the number of blocks, threads per block, and keys per thread.
```
cuBitCrack -b 32 -t 256 -p 16 1FshYsUh3mqgsG29XpZ23eLjWV8Ur3VwH
```

## Choosing the right parameters for your device

GPUs have many cores. Work for the cores is divided into blocks. Each block contains threads.

There are 3 parameters that affect performance: blocks, threads per block, and keys per thread.


`blocks:` Should be a multiple of the number of compute units on the device. The default is 32.

`threads:` The number of threads in a block. This must be a multiple of 32. The default is 256.

`Keys per thread:` The number of keys each thread will process. The performance (keys per second)
increases asymptotically with this value. The default is 256. Increasing this value will cause the
kernel to run longer, but more keys will be processed.


## Build Requirements

- Linux operating system
- CMake 3.18 or higher
- CUDA Toolkit 10.1 or higher
- C++ compiler with C++11 support (e.g., g++)

## Building on Linux

### Using CMake (Recommended)

1. Clone the repository:
```bash
git clone https://github.com/blackb1rd/BitCrack.git
cd BitCrack
```

2. Create a build directory and configure:
```bash
mkdir build
cd build
cmake .. -DCMAKE_BUILD_TYPE=Release
```

3. Build:
```bash
cmake --build . -j$(nproc)
```

4. The binaries will be in `build/bin/`:
   - `cuBitCrack` - Main Bitcoin address cracker
   - `cudaInfo` - Display CUDA device information
   - `addrgen` - Bitcoin address generator

### Using Make (Legacy)

```bash
make
```

The binaries will be in the `bin/` directory.

## Benchmarking

BitCrack includes a Docker-based benchmarking system for testing performance with controlled resource limits. Results are automatically visualized with interactive HTML charts.

### Quick Start

```bash
cd benchmark
./run_benchmark.sh
```

This will:
1. Build a CUDA-enabled Docker image
2. Run GPU benchmarks with resource limits
3. Generate JSON, Markdown, and HTML chart results
4. Save to `benchmark/results/`

### View Results

```bash
# Open interactive chart in browser
xdg-open results/benchmark_chart.html

# View markdown report
cat results/LATEST.md
```

### Custom Resource Limits

```bash
CPU_LIMIT=4 MEMORY_LIMIT=8g GPU_DEVICE=0 ./run_benchmark.sh
```

### Track Performance Over Time

```bash
# Track latest results and chart
git add results/LATEST.md results/benchmark_chart.html
git commit -m "Benchmark: $(date +%Y-%m-%d) - GTX 1660 Ti"

# Or track specific timestamped file
git add -f results/benchmark_20251106_120000.md
git commit -m "Baseline benchmark"
```

The HTML chart automatically includes:
- Line graphs comparing performance across commits
- Interactive tooltips with detailed metrics
- Statistics showing min/max/average performance

### Prerequisites

- Docker with NVIDIA GPU support (nvidia-docker2 or nvidia-container-toolkit)
- CUDA-capable GPU

For detailed instructions, see [benchmark/README.md](benchmark/README.md).

### Note on CI/CD

GitHub Actions CI **does not** run GPU benchmarks because GitHub-hosted runners do not have GPU hardware. All benchmarks must be run locally on systems with CUDA GPUs.

## GitHub Actions CI/CD

This project includes automated workflows:

- **Build**: Automatically builds the project on every push and pull request
- **Test**: Runs tests to ensure functionality

To view the status of these workflows, check the Actions tab in the GitHub repository.

## Supporting this project

If you find this project useful and would like to support it, consider making a donation. Your support is greatly appreciated!

**BTC**: `1LqJ9cHPKxPXDRia4tteTJdLXnisnfHsof`

**LTC**: `LfwqkJY7YDYQWqgR26cg2T1F38YyojD67J`

**ETH**: `0xd28082CD48E1B279425346E8f6C651C45A9023c5`

## Contact

Send any questions or comments to bitcrack.project@gmail.com
