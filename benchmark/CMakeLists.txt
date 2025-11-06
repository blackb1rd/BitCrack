cmake_minimum_required(VERSION 3.18)

# Find Google Benchmark
find_package(benchmark CONFIG REQUIRED)

# Find CUDA
find_package(CUDAToolkit REQUIRED)

# Create benchmark executable
add_executable(BitCrackBenchmark
    benchmark_main.cpp
)

# Link libraries
target_link_libraries(BitCrackBenchmark
    PRIVATE
    benchmark::benchmark
    benchmark::benchmark_main
    CUDA::cudart
    keyfinder
    addressutil
    CudaKeySearchDevice
)

# Set C++ standard
set_target_properties(BitCrackBenchmark PROPERTIES
    CXX_STANDARD 17
    CXX_STANDARD_REQUIRED ON
)

# Include directories
target_include_directories(BitCrackBenchmark
    PRIVATE
    ${CMAKE_SOURCE_DIR}
)

# Install
install(TARGETS BitCrackBenchmark
    RUNTIME DESTINATION bin
)
