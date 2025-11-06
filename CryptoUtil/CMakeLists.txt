add_library(cryptoutil STATIC
    Rng.cpp
    checksum.cpp
    hash.cpp
    ripemd160.cpp
    sha256.cpp
)

target_link_libraries(cryptoutil PRIVATE util)
