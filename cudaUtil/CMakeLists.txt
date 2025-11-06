add_library(cudautil STATIC
    cudaUtil.cpp
)

target_include_directories(cudautil PUBLIC ${CMAKE_CUDA_TOOLKIT_INCLUDE_DIRECTORIES})
target_link_libraries(cudautil PUBLIC CUDA::cudart)
