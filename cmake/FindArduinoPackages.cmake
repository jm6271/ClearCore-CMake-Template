include_guard(GLOBAL)

if(NOT DEFINED ARDUINO_PACKAGES_ROOT)
    if(WIN32 AND DEFINED ENV{LOCALAPPDATA})
        set(
            ARDUINO_PACKAGES_ROOT
            "$ENV{LOCALAPPDATA}/Arduino15/packages"
            CACHE PATH
            "Arduino package installation directory"
        )
    else()
        message(
            FATAL_ERROR
            "ARDUINO_PACKAGES_ROOT was not set. "
            "Set it to the Arduino15/packages directory."
        )
    endif()
endif()

cmake_path(
    NORMAL_PATH ARDUINO_PACKAGES_ROOT
    OUTPUT_VARIABLE ARDUINO_PACKAGES_ROOT
)

function(find_latest_version_directory output_variable parent_directory)
    if(NOT IS_DIRECTORY "${parent_directory}")
        message(
            FATAL_ERROR
            "Package directory does not exist: ${parent_directory}"
        )
    endif()

    file(
        GLOB version_directories
        LIST_DIRECTORIES true
        "${parent_directory}/*"
    )

    set(valid_version_directories)

    foreach(directory IN LISTS version_directories)
        if(IS_DIRECTORY "${directory}")
            get_filename_component(version "${directory}" NAME)

            # Prevent unrelated files/directories from being selected.
            if(version MATCHES "^[0-9]+(\\.[0-9]+)*$")
                list(APPEND valid_version_directories "${directory}")
            endif()
        endif()
    endforeach()

    if(NOT valid_version_directories)
        message(
            FATAL_ERROR
            "No version directories were found under: ${parent_directory}"
        )
    endif()

    list(
        SORT valid_version_directories
        COMPARE NATURAL
        ORDER DESCENDING
    )

    list(GET valid_version_directories 0 latest_directory)

    set(${output_variable} "${latest_directory}" PARENT_SCOPE)
endfunction()

find_latest_version_directory(
    CLEARCORE_PACKAGE_ROOT
    "${ARDUINO_PACKAGES_ROOT}/ClearCore/hardware/sam"
)

find_latest_version_directory(
    CMSIS_ROOT
    "${ARDUINO_PACKAGES_ROOT}/arduino/tools/CMSIS"
)

if(CLEARCORE_VERSION)
    set(
        CLEARCORE_PACKAGE_ROOT
        "${ARDUINO_PACKAGES_ROOT}/ClearCore/hardware/sam/${CLEARCORE_VERSION}"
    )
else()
    find_latest_version_directory(
        CLEARCORE_PACKAGE_ROOT
        "${ARDUINO_PACKAGES_ROOT}/ClearCore/hardware/sam"
    )
endif()

if(CMSIS_VERSION)
    set(
        CMSIS_ROOT
        "${ARDUINO_PACKAGES_ROOT}/arduino/tools/CMSIS/${CMSIS_VERSION}"
    )
else()
    find_latest_version_directory(
        CMSIS_ROOT
        "${ARDUINO_PACKAGES_ROOT}/arduino/tools/CMSIS"
    )
endif()

set(
    UF2_BUILDER
    "${CLEARCORE_PACKAGE_ROOT}/Teknic/Tools/uf2-builder/Release/uf2-builder.exe"
)

if(NOT EXISTS "${UF2_BUILDER}")
    message(
        FATAL_ERROR
        "The ClearCore UF2 builder was not found at: ${UF2_BUILDER}"
    )
endif()

set(
    CLEARCORE_PACKAGE_ROOT
    "${CLEARCORE_PACKAGE_ROOT}"
    CACHE PATH
    "ClearCore Arduino package directory"
    FORCE
)

set(
    CMSIS_ROOT
    "${CMSIS_ROOT}"
    CACHE PATH
    "CMSIS package directory"
    FORCE
)

set(
    UF2_BUILDER
    "${UF2_BUILDER}"
    CACHE FILEPATH
    "ClearCore UF2 builder executable"
    FORCE
)

message(STATUS "Arduino packages: ${ARDUINO_PACKAGES_ROOT}")
message(STATUS "ClearCore package: ${CLEARCORE_PACKAGE_ROOT}")
message(STATUS "CMSIS package: ${CMSIS_ROOT}")
message(STATUS "UF2 builder: ${UF2_BUILDER}")
