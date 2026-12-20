# Links external libraries to a target based on the #include lines of the top-level sources.
# To support a new library, add one line to the table in auto_link_dependencies().

# If any scanned include matches HEADER_REGEX, find PACKAGE and link LIBS to TARGET.
# LIBS is an imported target, or the name of a variable set by find_package().
function(_auto_dep HEADER_REGEX PACKAGE LIBS BREW APT)
    set(matches ${INCLUDES})
    list(FILTER matches INCLUDE REGEX "${HEADER_REGEX}")
    if(NOT matches)
        return()
    endif()

    find_package(${PACKAGE} QUIET)
    if(NOT ${PACKAGE}_FOUND)
        list(GET matches 0 header)
        if(APPLE)
            set(hint "brew install ${BREW}")
        else()
            set(hint "sudo apt install ${APT}")
        endif()
        message(FATAL_ERROR "<${header}> needs ${PACKAGE}: ${hint}")
    endif()

    if(TARGET ${LIBS})
        target_link_libraries(${TARGET} PRIVATE ${LIBS})
    else()
        target_link_libraries(${TARGET} PRIVATE ${${LIBS}})
        target_include_directories(${TARGET} SYSTEM PRIVATE ${${PACKAGE}_INCLUDE_DIRS})
    endif()
    message(STATUS "Auto-linked: ${PACKAGE}")
endfunction()

function(auto_link_dependencies TARGET)
    file(GLOB files CONFIGURE_DEPENDS
        ${CMAKE_CURRENT_SOURCE_DIR}/*.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/*.h
        ${CMAKE_CURRENT_SOURCE_DIR}/*.hpp)
    # Reconfigure when a source changes, since it may have new includes
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${files})

    set(INCLUDES)
    foreach(file ${files})
        file(STRINGS ${file} lines REGEX "^[ \t]*#[ \t]*include[ \t]*[<\"]")
        foreach(line ${lines})
            string(REGEX REPLACE "^[^<\"]*[<\"]([^>\"]+).*" "\\1" header "${line}")
            list(APPEND INCLUDES ${header})
        endforeach()
    endforeach()

    # Qt (used by PCL through VTK) links Apple's AGL framework, which recent macOS SDKs removed.
    # Qt skips its own lookup when this is set, so point it at a framework that exists.
    if(APPLE)
        set(WrapOpenGL_AGL "-framework OpenGL" CACHE STRING "Replacement for the removed AGL")
    endif()

    #         header regex                 package        target or variable            brew          apt
    _auto_dep("^(unsupported/)?Eigen/"     Eigen3         Eigen3::Eigen                 eigen         libeigen3-dev)
    _auto_dep("^fmt/"                      fmt            fmt::fmt                      fmt           libfmt-dev)
    _auto_dep("^spdlog/"                   spdlog         spdlog::spdlog                spdlog        libspdlog-dev)
    _auto_dep("^nlohmann/"                 nlohmann_json  nlohmann_json::nlohmann_json  nlohmann-json nlohmann-json3-dev)
    _auto_dep("^boost/"                    Boost          Boost::boost                  boost         libboost-dev)
    _auto_dep("^(oneapi/)?tbb/"            TBB            TBB::tbb                      tbb           libtbb-dev)
    _auto_dep("^ceres/"                    Ceres          Ceres::ceres                  ceres-solver  libceres-dev)
    _auto_dep("^opencv2/"                  OpenCV         OpenCV_LIBS                   opencv        libopencv-dev)
    _auto_dep("^pcl/"                      PCL            PCL_LIBRARIES                 pcl           libpcl-dev)
    _auto_dep("^thread$"                   Threads        Threads::Threads              gcc           build-essential)
endfunction()
