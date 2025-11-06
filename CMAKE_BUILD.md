# CMake Build Instructions

## Prerequisites

- CMake 3.18 or higher
- CUDA Toolkit 10.0 or higher
- C++11 compatible compiler
- NVIDIA GPU with compute capability 5.0 or higher

## Building with CMake Presets

This project now supports CMake presets for easier configuration and building.

### List Available Presets

```bash
cmake --list-presets
```

### Configure Presets

#### Standard Build Types

- **debug**: Debug build with symbols and no optimization
- **release**: Optimized release build (recommended)
- **relwithdebinfo**: Optimized build with debug symbols

#### CUDA Compute Capability Specific

- **cuda-compute-50**: Build for Maxwell and newer (CC 5.0+)
- **cuda-compute-60**: Build for Pascal and newer (CC 6.0+)
- **cuda-compute-70**: Build for Volta and newer (CC 7.0+)
- **cuda-compute-80**: Build for Ampere and newer (CC 8.0+)

### Quick Start

#### 1. Configure the Project

```bash
# Using release preset (default CUDA architectures)
cmake --preset release

# Or using a specific CUDA compute capability
cmake --preset cuda-compute-70
```

#### 2. Build the Project

```bash
# Using the build preset
cmake --build --preset release

# Or directly build from the build directory
cmake --build build/release -j$(nproc)
```

#### 3. Run the Executables

The built executables will be in `build/<preset-name>/bin/`:

```bash
# Run cuBitCrack
./build/release/bin/cuBitCrack --help

# Run addrgen
./build/release/bin/addrgen --help

# Check CUDA device info
./build/release/bin/cudaInfo
```

## Manual Build (Without Presets)

```bash
# Create build directory
mkdir -p build && cd build

# Configure
cmake .. -DCMAKE_BUILD_TYPE=Release

# Build
cmake --build . -j$(nproc)

# Executables will be in build/bin/
```

## Specifying Custom CUDA Architectures

You can override the CUDA architectures during configuration:

```bash
cmake --preset release -DCMAKE_CUDA_ARCHITECTURES="75;86"
```

## Clean Build

```bash
# Remove build directory
rm -rf build

# Reconfigure
cmake --preset release
```

## Troubleshooting

### CUDA Not Found

Ensure CUDA Toolkit is installed and `nvcc` is in your PATH:

```bash
nvcc --version
```

### Compute Capability Issues

Check your GPU's compute capability:

```bash
nvidia-smi --query-gpu=compute_cap --format=csv
```

Then use the appropriate preset or set `CMAKE_CUDA_ARCHITECTURES` accordingly.

## Build Output

The build produces three executables:

- **cuBitCrack**: Main Bitcoin address cracker using CUDA
- **addrgen**: Bitcoin address generator utility
- **cudaInfo**: CUDA device information utility

## Running Tests

The project includes CTest-based functional tests to verify the correctness of cuBitCrack.

### Run All Tests

```bash
# From build directory
cd build/release
ctest --output-on-failure --verbose

# Or from project root
ctest --test-dir build/release --output-on-failure
```

### List Available Tests

```bash
cd build/release
ctest --show-only
```

### Run Specific Tests

```bash
cd build/release
ctest -R cuBitCrack_keyspace_test --verbose
```

### Test Details

The `cuBitCrack_keyspace_test` verifies that cuBitCrack can correctly find a known private key:

- **Keyspace**: `00000000000000001:3ffffffffffffffff`
- **Target Address**: `19ZewH8Kk1PDbSNdJ97FP4EiCjTRaZMZQA`
- **Expected Private Key**: `0000000000000000000000000000000000000000000000000000000000000007`
- **Timeout**: 300 seconds

This test ensures that the cryptographic computations and key search functionality are working correctly.
