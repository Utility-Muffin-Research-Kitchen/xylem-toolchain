set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)

set(cross_triple $ENV{CROSS_TRIPLE})
set(sys_root $ENV{SYSROOT})

set(CMAKE_C_COMPILER $ENV{CC})
set(CMAKE_CXX_COMPILER $ENV{CXX})
set(CMAKE_SYSROOT ${sys_root})

# The sysroot only, as Buildroot's own toolchain file has it. With the SDK's
# root in front, find_package picked the build machine's libraries: on an x86
# host the link fails, on an ARM one it quietly uses the wrong copy.
list(APPEND CMAKE_FIND_ROOT_PATH ${sys_root})
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

