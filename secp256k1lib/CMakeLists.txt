add_library(secp256k1 STATIC
    secp256k1.cpp
)

target_link_libraries(secp256k1 PRIVATE cryptoutil)
