add_library(addressutil STATIC
    Base58.cpp
    hash.cpp
)

target_link_libraries(addressutil PRIVATE util secp256k1 cryptoutil)
