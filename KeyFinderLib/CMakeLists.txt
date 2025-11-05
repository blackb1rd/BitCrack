add_library(keyfinder STATIC
    KeyFinder.cpp
)

target_include_directories(keyfinder PUBLIC ${CMAKE_CUDA_TOOLKIT_INCLUDE_DIRECTORIES})
target_link_libraries(keyfinder PRIVATE util secp256k1 cryptoutil addressutil logger)
