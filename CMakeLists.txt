cmake_minimum_required(VERSION 3.25)

project(@PROJECT_NAME@ LANGUAGES C CXX ASM)

include(cmake/FindArduinoPackages.cmake)

if(NOT DEFINED CLEARCORE_PACKAGE_ROOT)
    message(FATAL_ERROR
        "Set CLEARCORE_PACKAGE_ROOT to the installed ClearCore package directory.")
endif()

cmake_path(
    CONVERT ${CLEARCORE_PACKAGE_ROOT}
    TO_CMAKE_PATH_LIST NORMALIZED_CLEARCORE_PACKAGE_ROOT
    NORMALIZE
)

if(NOT DEFINED CMSIS_ROOT)
    message(FATAL_ERROR
        "Set CMSIS_ROOT to a CMSIS directory containing CMSIS/Core/Include.")
endif()

cmake_path(
    CONVERT ${CMSIS_ROOT}
    TO_CMAKE_PATH_LIST NORMALIZED_CMSIS_ROOT
    NORMALIZE
)

set(CMSIS_CORE_INCLUDE_DIR
    "${NORMALIZED_CMSIS_ROOT}/CMSIS/Include")

set(CMSIS_DSP_LIBRARY
    "${NORMALIZED_CMSIS_ROOT}/CMSIS/Lib/GCC/libarm_cortexM4lf_math.a")

if(NOT EXISTS "${CMSIS_DSP_LIBRARY}")
    message(FATAL_ERROR
        "CMSIS DSP library not found:\n"
        "  ${CMSIS_DSP_LIBRARY}")
endif()

if (NOT DEFINED UF2_BUILDER)
    message(FATAL_ERROR
        "Set UF2_BUILDER to the location of the uf2-builder.exe executable.")
endif()

cmake_path(
    CONVERT ${UF2_BUILDER}
    TO_CMAKE_PATH_LIST NORMALIZED_UF2_BUILDER
    NORMALIZE
)

set(CLEARCORE_CORE_DIR
    "${NORMALIZED_CLEARCORE_PACKAGE_ROOT}/cores/arduino")

set(CLEARCORE_VARIANT_DIR
    "${NORMALIZED_CLEARCORE_PACKAGE_ROOT}/variants/clearcore")

set(CLEARCORE_VENDOR_DIR
    "${NORMALIZED_CLEARCORE_PACKAGE_ROOT}/Teknic")

set(CLEARCORE_LIBRARY_DIR
    "${CLEARCORE_VENDOR_DIR}/libClearCore")

set(LWIP_DIR
    "${CLEARCORE_VENDOR_DIR}/LwIP")

set(LINKER_SCRIPT
    "${CLEARCORE_VARIANT_DIR}/linker_scripts/gcc/flash_with_bootloader.ld")

set(LIBCLEARCORE
    "${CLEARCORE_LIBRARY_DIR}/Release/libClearCore.a")

set(LIBLWIP
    "${LWIP_DIR}/Release/libLwIP.a")

if(NOT EXISTS "${LINKER_SCRIPT}")
    message(FATAL_ERROR "ClearCore linker script not found: ${LINKER_SCRIPT}")
endif()

if(NOT EXISTS "${LIBCLEARCORE}")
    message(FATAL_ERROR "libClearCore not found: ${LIBCLEARCORE}")
endif()

if(NOT EXISTS "${LIBLWIP}")
    message(FATAL_ERROR "libLwIP not found: ${LIBLWIP}")
endif()

file(GLOB_RECURSE ARDUINO_CORE_C_SOURCES CONFIGURE_DEPENDS
    "${CLEARCORE_CORE_DIR}/*.c")

file(GLOB_RECURSE ARDUINO_CORE_CPP_SOURCES CONFIGURE_DEPENDS
    "${CLEARCORE_CORE_DIR}/*.cpp")

file(GLOB_RECURSE ARDUINO_CORE_ASM_SOURCES CONFIGURE_DEPENDS
    "${CLEARCORE_CORE_DIR}/*.S"
    "${CLEARCORE_CORE_DIR}/*.s")

set(ARDUINO_CORE_SOURCES
    ${ARDUINO_CORE_C_SOURCES}
    ${ARDUINO_CORE_CPP_SOURCES}
    ${ARDUINO_CORE_ASM_SOURCES})

add_library(clearcore_arduino_core STATIC
    ${ARDUINO_CORE_SOURCES}
    "${CLEARCORE_VARIANT_DIR}/variant.cpp")

target_include_directories(clearcore_arduino_core PUBLIC
    "${CLEARCORE_CORE_DIR}"
    "${CLEARCORE_CORE_DIR}/api"
    "${CLEARCORE_VARIANT_DIR}"

    "${CMSIS_CORE_INCLUDE_DIR}"
    "${CLEARCORE_VARIANT_DIR}/Third Party/SAME53/CMSIS/Device/Include"

    "${CLEARCORE_LIBRARY_DIR}/inc"
    "${LWIP_DIR}/LwIP/src/include"
    "${LWIP_DIR}/LwIP/port/include")

set(CPU_OPTIONS
    -mthumb
    -mcpu=cortex-m4
    -mfloat-abi=hard
    -mfpu=fpv4-sp-d16)

set(COMMON_DEFINITIONS
    F_CPU=120000000L
    __FPU_PRESENT=1
    __ARM_FEATURE_DSP=1

    __CLEARCORE__
    __SAME53N19A__
    ARM_MATH_CM4

    USBCON
    USB_CONFIG_POWER=0

    ARDUINO=10819
    ARDUINO_ARM_CLEARCORE
    ARDUINO_ARCH_SAMD

    USB_VID=0x2890
    USB_PID=0x0022

    DEBUG
    CPPUTEST_USE_MEM_LEAK_DETECTION=0)

target_compile_definitions(clearcore_arduino_core PUBLIC
    ${COMMON_DEFINITIONS})

target_compile_options(clearcore_arduino_core PRIVATE
    ${CPU_OPTIONS}
    -ffunction-sections
    -fdata-sections
    -Wall
    -Wextra

    $<$<COMPILE_LANGUAGE:CXX>:
        -fno-threadsafe-statics
        -fno-rtti
        -fno-exceptions
    >
)

# Add source files here
add_executable(@PROJECT_NAME@
    src/main.cpp)

target_link_libraries(@PROJECT_NAME@ PRIVATE
    "-Wl,--start-group"

    clearcore_arduino_core
    "${LIBCLEARCORE}"
    "${LIBLWIP}"
    "${CMSIS_DSP_LIBRARY}"

    m
    c
    gcc

    "-Wl,--end-group"
)

target_compile_definitions(@PROJECT_NAME@ PRIVATE
    ${COMMON_DEFINITIONS})

target_compile_options(@PROJECT_NAME@ PRIVATE
    ${CPU_OPTIONS}
    -ffunction-sections
    -fdata-sections
    -Wall
    -Wextra
    -O2
    -g3

    $<$<COMPILE_LANGUAGE:CXX>:
        -fno-threadsafe-statics
        -fno-rtti
        -fno-exceptions
    >
)

target_link_options(@PROJECT_NAME@ PRIVATE
    ${CPU_OPTIONS}

    "-T${LINKER_SCRIPT}"

    --specs=rdimon.specs

    -Wl,--gc-sections
    -Wl,--cref
    -Wl,--check-sections
    -Wl,--unresolved-symbols=report-all
    -Wl,--warn-common
    -Wl,--warn-section-align
    "-Wl,-Map=${CMAKE_CURRENT_BINARY_DIR}/@PROJECT_NAME@.map")

set_target_properties(@PROJECT_NAME@ PROPERTIES
    OUTPUT_NAME "@PROJECT_NAME@"
    SUFFIX ".elf")

set(FIRMWARE_BIN
    "${CMAKE_CURRENT_BINARY_DIR}/@PROJECT_NAME@.bin")

set (FIRMWARE_UF2
    "${CMAKE_CURRENT_BINARY_DIR}/@PROJECT_NAME@.uf2")

add_custom_command(
    TARGET @PROJECT_NAME@
    POST_BUILD
    COMMAND ${CMAKE_OBJCOPY}
        -O binary
        $<TARGET_FILE:@PROJECT_NAME@>
        "${CMAKE_CURRENT_BINARY_DIR}/@PROJECT_NAME@.bin"

    COMMAND "${NORMALIZED_UF2_BUILDER}"
        "${FIRMWARE_BIN}"
        "${FIRMWARE_UF2}"

    COMMAND ${CMAKE_SIZE}
        -A
        $<TARGET_FILE:@PROJECT_NAME@>

    BYPRODUCTS
        "${FIRMWARE_BIN}"
        "${FIRMWARE_UF2}"

    COMMENT "Generating ClearCore bin and UF2 firmware"
    VERBATIM
)
