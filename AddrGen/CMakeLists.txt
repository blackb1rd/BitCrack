add_executable(addrgen
    main.cpp
)

target_link_libraries(addrgen PRIVATE
    addressutil
    secp256k1
    cryptoutil
    util
    cmdparse
)
