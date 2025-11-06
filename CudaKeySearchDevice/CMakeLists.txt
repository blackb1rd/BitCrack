add_library(CudaKeySearchDevice STATIC
    CudaKeySearchDevice.cpp
    CudaKeySearchDevice.cu
    cudabridge.cu
    CudaAtomicList.cu
    CudaDeviceKeys.cu
    CudaHashLookup.cu
)

# Set CUDA properties
set_target_properties(CudaKeySearchDevice PROPERTIES
    CUDA_SEPARABLE_COMPILATION ON
    CUDA_RESOLVE_DEVICE_SYMBOLS ON
)

target_include_directories(CudaKeySearchDevice PUBLIC
    ${CMAKE_CUDA_TOOLKIT_INCLUDE_DIRECTORIES}
    ${CMAKE_SOURCE_DIR}/cudaMath
)

target_link_libraries(CudaKeySearchDevice PUBLIC
    keyfinder
    cudautil
    logger
    CUDA::cudart
)

# Link cudadevrt if available (needed for separate compilation)
if(TARGET CUDA::cudadevrt)
    target_link_libraries(CudaKeySearchDevice PUBLIC CUDA::cudadevrt)
endif()
