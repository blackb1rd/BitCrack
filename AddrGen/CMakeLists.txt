add_executable(addrgen
    addr.cpp
)

target_link_libraries(addrgen PRIVATE
    addressutil
    secp256k1
    cryptoutil
    util
    cmdparse
)
