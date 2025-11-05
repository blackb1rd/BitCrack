add_executable(cuBitCrack
    main.cpp
    ConfigFile.cpp
    DeviceManager.cpp
)

target_compile_definitions(cuBitCrack PRIVATE BUILD_CUDA)
target_include_directories(cuBitCrack PRIVATE ${CMAKE_CUDA_TOOLKIT_INCLUDE_DIRECTORIES})

target_link_libraries(cuBitCrack PRIVATE
    keyfinder
    addressutil
    secp256k1
    cryptoutil
    cudautil
    logger
    util
    CudaKeySearchDevice
    cmdparse
    CUDA::cudart
    CUDA::cudadevrt
)
