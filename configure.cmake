if(NOT CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
    return()
endif()

function(add_port_install)
    set_target_properties(libmariadb PROPERTIES PREFIX "" OUTPUT_NAME libmariadb DEBUG_POSTFIX "")
    set(headers
        mariadb_com.h mysql.h mariadb_stmt.h ma_pvio.h ma_tls.h ma_list.h errmsg.h
        mariadb_dyncol.h mariadb_ctype.h mariadb_rpl.h mysqld_error.h)
    list(TRANSFORM headers PREPEND "${CMAKE_SOURCE_DIR}/include/")
    set(header_dir "${PORT_SDK_DIR}/include/mariadb")
    set(pdb_commands)
    if(CMAKE_BUILD_TYPE STREQUAL "Debug")
        target_link_options(libmariadb PRIVATE /DEBUG)
        list(APPEND pdb_commands COMMAND "${CMAKE_COMMAND}" -E copy_if_different
            "$<TARGET_PDB_FILE:libmariadb>" "${PORT_SDK_DIR}/bin/")
    endif()
    add_custom_target(port_install
        COMMAND "${CMAKE_COMMAND}" -E make_directory
            "${header_dir}/mysql" "${PORT_SDK_DIR}/bin" "${PORT_SDK_DIR}/lib"
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different
            "$<TARGET_FILE:libmariadb>" "${PORT_SDK_DIR}/bin/libmariadb.dll"
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different
            "$<TARGET_LINKER_FILE:libmariadb>" "${PORT_SDK_DIR}/lib/libmariadb.lib"
        ${pdb_commands}
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different ${headers}
            "${CMAKE_BINARY_DIR}/include/mariadb_version.h"
            "${header_dir}/"
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different
            "${CMAKE_SOURCE_DIR}/include/mysql/client_plugin.h"
            "${CMAKE_SOURCE_DIR}/include/mysql/plugin_auth.h"
            "${header_dir}/mysql/"
        COMMAND "${CMAKE_COMMAND}" -E make_directory "${header_dir}/mariadb"
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different
            "${CMAKE_SOURCE_DIR}/include/mariadb/ma_io.h" "${header_dir}/mariadb/"
        DEPENDS libmariadb VERBATIM)
endfunction()
cmake_language(DEFER CALL add_port_install)