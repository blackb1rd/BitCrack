add_executable(cudaInfo
    main.cpp
)

target_include_directories(cudaInfo PRIVATE ${CMAKE_CUDA_TOOLKIT_INCLUDE_DIRECTORIES})

target_link_libraries(cudaInfo PRIVATE
    cudautil
    CUDA::cudart
)
