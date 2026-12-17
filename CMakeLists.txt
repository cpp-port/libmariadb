cmake_minimum_required(VERSION 3.24)
project(libmariadb_external LANGUAGES C)
include(ExternalProject)

if(NOT WIN32 OR NOT MSVC OR CMAKE_CONFIGURATION_TYPES OR __REACTOS__)
    message(FATAL_ERROR "Use a native Windows MSVC environment with single-config Ninja")
endif()
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Build configuration" FORCE)
endif()
if(NOT CMAKE_BUILD_TYPE MATCHES "^(Debug|Release)$")
    message(FATAL_ERROR "Select Debug or Release")
endif()

set(version 3.4.12)
set(hash_3.4.12 212f15c99175e4b167c765576bec69f893809099957f78fca29b4f1b921c09d7)
set(LIBMARIADB_ARCHIVE "https://archive.mariadb.org/connector-c-3.4.12/mariadb-connector-c-3.4.12-src.tar.gz"
    CACHE STRING "Official release archive URL or local copy")
set(LIBMARIADB_INSTALL_DIR "${CMAKE_CURRENT_BINARY_DIR}/install" CACHE PATH "Private SDK")
set(sdk "${LIBMARIADB_INSTALL_DIR}")
get_filename_component(workspace_os "${CMAKE_CURRENT_SOURCE_DIR}/../../../../operating_system" ABSOLUTE)
set(EXTERNAL_BUILD_ROOT "${workspace_os}/external_build" CACHE PATH "Shared download directory")
set(EXTERNAL_BUILD_HEADER_STORAGE_ROOT "${workspace_os}/storage-windows" CACHE PATH "Storage root")

if(CMAKE_C_COMPILER_ARCHITECTURE_ID STREQUAL "ARM64")
    set(arch arm64)
elseif(CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(arch x64)
else()
    set(arch Win32)
endif()
set(storage "${EXTERNAL_BUILD_HEADER_STORAGE_ROOT}/${arch}/${CMAKE_BUILD_TYPE}")
set(upstream_options
    -DWITH_SSL=SCHANNEL -DWITH_TOOLS=OFF -DWITH_UNIT_TESTS=OFF -DWITH_CURL=OFF
    -DCLIENT_PLUGIN_AUTH_GSSAPI_CLIENT=STATIC -DCLIENT_PLUGIN_CACHING_SHA2_PASSWORD=STATIC
    -DCLIENT_PLUGIN_SHA256_PASSWORD=STATIC -DCLIENT_PLUGIN_CLIENT_ED25519=STATIC
    -DCLIENT_PLUGIN_PARSEC=STATIC -DCLIENT_PLUGIN_DIALOG=STATIC
    -DCLIENT_PLUGIN_MYSQL_CLEAR_PASSWORD=STATIC -DCLIENT_PLUGIN_PVIO_SHMEM=STATIC)

set(dll "${sdk}/bin/libmariadb.dll")
set(implib "${sdk}/lib/libmariadb.lib")
file(MAKE_DIRECTORY "${sdk}/include/mariadb")
add_library(libmariadb SHARED IMPORTED GLOBAL)
set_target_properties(libmariadb PROPERTIES IMPORTED_LOCATION "${dll}"
    IMPORTED_IMPLIB "${implib}" INTERFACE_INCLUDE_DIRECTORIES "${sdk}/include;${sdk}/include/mariadb")
add_library(MariaDB::Client ALIAS libmariadb)

set(archive "${LIBMARIADB_ARCHIVE}")
if(NOT archive MATCHES "^[a-zA-Z]+://")
    cmake_path(CONVERT "${archive}" TO_CMAKE_PATH_LIST archive NORMALIZE)
endif()

# Some Windows CMake distributions have no default PEM trust store.
if(NOT DEFINED CMAKE_TLS_CAINFO)
    if(DEFINED ENV{CMAKE_TLS_CAINFO})
        set(CMAKE_TLS_CAINFO "$ENV{CMAKE_TLS_CAINFO}")
    else()
        find_package(Git QUIET)
        if(Git_FOUND)
            get_filename_component(git_program_dir "${GIT_EXECUTABLE}" DIRECTORY)
            find_file(git_ca_bundle NAMES ca-bundle.crt
                HINTS "${git_program_dir}/../usr/ssl/certs"
                      "${git_program_dir}/../etc/ssl/certs"
                NO_DEFAULT_PATH NO_CACHE)
            if(git_ca_bundle)
                set(CMAKE_TLS_CAINFO "${git_ca_bundle}")
            endif()
        endif()
    endif()
endif()

ExternalProject_Add(libmariadb_build
    URL "${archive}" TLS_VERIFY TRUE URL_HASH "SHA256=${hash_${version}}"
    DOWNLOAD_DIR "${EXTERNAL_BUILD_ROOT}/.downloads/libmariadb"
    DOWNLOAD_EXTRACT_TIMESTAMP TRUE
    PREFIX "${CMAKE_CURRENT_BINARY_DIR}/upstream"
    CMAKE_ARGS
        "-DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}"
        "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
        "-DCMAKE_MAKE_PROGRAM=${CMAKE_MAKE_PROGRAM}"
        "-DCMAKE_PROJECT_INCLUDE=${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake"
        "-DPORT_SDK_DIR=${sdk}"
        ${upstream_options}
    BUILD_COMMAND "${CMAKE_COMMAND}" --build <BINARY_DIR> --target libmariadb
    INSTALL_COMMAND "${CMAKE_COMMAND}" --build <BINARY_DIR> --target port_install
    INSTALL_BYPRODUCTS "${dll}" "${implib}"
    LOG_DOWNLOAD ON LOG_CONFIGURE ON LOG_BUILD ON LOG_INSTALL ON LOG_OUTPUT_ON_FAILURE ON)
ExternalProject_Add_StepDependencies(libmariadb_build configure
    "${CMAKE_CURRENT_SOURCE_DIR}/configure.cmake")
ExternalProject_Add_Step(libmariadb_build stage_outputs
    COMMAND "${CMAKE_COMMAND}" "-DSDK_DIR=${sdk}" "-DSTORAGE_PROFILE_DIR=${storage}"
        "-DPORT_CONFIGURATION=${CMAKE_BUILD_TYPE}" -P "${CMAKE_CURRENT_SOURCE_DIR}/stage-outputs.cmake"
    DEPENDEES install ALWAYS TRUE)
add_dependencies(libmariadb libmariadb_build)