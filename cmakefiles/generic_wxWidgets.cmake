#
# @file     generic_wxWidgets.cmake
# @brief    Generic wxWidgets CMake (Static Portable Build with Configurable DPI Manifest)
# @author   Nico Verduin
# @version  3.5
# @date     2026-12-22
#

set(CMAKE_C_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/gcc.exe)
set(CMAKE_CXX_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/g++.exe)
set(CMAKE_RC_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/windres.exe)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Get the project's root folder name
cmake_path(GET CMAKE_CURRENT_SOURCE_DIR FILENAME PROJECT_NAME)
string(REPLACE " " "_" ProjectId ${PROJECT_NAME})

project(${PROJECT_NAME} C CXX RC)

# Force MinGW windres syntax (overrides default MSVC rc flags under Generic system)
set(CMAKE_RC_COMPILE_OBJECT "<CMAKE_RC_COMPILER> -O coff <DEFINES> <INCLUDES> <FLAGS> -i <SOURCE> -o <OBJECT>")

# Default DPI awareness mode (2 = Per-Monitor crisp DPI, 0 = legacy OS scaling)
# Can be overridden in the local project's CMakeLists.txt before include(...)
if(NOT DEFINED WX_DPI_MODE)
    set(WX_DPI_MODE 2)
endif()

# Search for all project header directories
set(temp_list "")
set(dir_list "")
file(GLOB_RECURSE temp_list "${CMAKE_CURRENT_SOURCE_DIR}/*.h" "${CMAKE_CURRENT_SOURCE_DIR}/*.hpp" "${CMAKE_CURRENT_SOURCE_DIR}/*.inc")

foreach(file_path ${temp_list})
    get_filename_component(dir_path ${file_path} PATH)
    set(dir_list ${dir_list} ${dir_path})
endforeach()

if(dir_list)
    list(REMOVE_DUPLICATES dir_list)
    foreach(subdir ${dir_list})
        include_directories(${subdir})
    endforeach()
endif()

# Point to the locally compiled static wxWidgets directory
set(WX_DIR "${TOP_ROOT_PATH}/wxWidgets")

if(NOT EXISTS "${WX_DIR}/include")
    message(FATAL_ERROR "wxWidgets not found in ${WX_DIR}. Run DevEnv_Installer.exe to install wxWidgets.")
endif()

# Find the static monolithic wxWidgets library directory and setup.h directory
file(GLOB WX_LIB_DIR "${WX_DIR}/lib/gcc_*")
file(GLOB WX_SETUP_DIR "${WX_DIR}/lib/gcc_*/mswu*")
file(GLOB WX_ALL_LIBS "${WX_DIR}/lib/gcc_*/*.a")

if(NOT WX_ALL_LIBS)
    message(FATAL_ERROR "Could not find any .a libraries in ${WX_LIB_DIR}")
endif()

# Find all project source files
file(GLOB_RECURSE PROJECT_SRC CONFIGURE_DEPENDS 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.c" 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.cpp" 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.asm"
)

# Generate standard wxWidgets Windows resource file (Common Controls v6 & DPI manifest)
set(WX_RC_FILE "${CMAKE_CURRENT_BINARY_DIR}/wx_manifest.rc")
file(WRITE "${WX_RC_FILE}" "#include \"wx/msw/wx.rc\"\n")

set(WIN32 ON)
add_executable(${PROJECT_NAME} WIN32 ${PROJECT_SRC} ${WX_RC_FILE})

target_include_directories(${PROJECT_NAME} PRIVATE 
    "${WX_DIR}/include"
    ${WX_SETUP_DIR}
)

# Pass WX_DPI_MODE to both windres (via target_compile_definitions) and the C++ compiler
target_compile_definitions(${PROJECT_NAME} PRIVATE __WXMSW__ _UNICODE UNICODE wxUSE_DPI_AWARE_MANIFEST=${WX_DPI_MODE})
target_compile_options(${PROJECT_NAME} PRIVATE -Wall)

target_link_libraries(${PROJECT_NAME} PRIVATE
    -Wl,--start-group
    ${WX_ALL_LIBS}
    -Wl,--end-group
    kernel32 user32 gdi32 gdiplus msimg32 comdlg32 winspool winmm shell32
    shlwapi comctl32 ole32 oleaut32 uuid rpcrt4 advapi32
    version ws2_32 wininet oleacc uxtheme
)

target_link_options(${PROJECT_NAME} PRIVATE -static-libgcc -static-libstdc++ -mwindows)

set_target_properties(${PROJECT_NAME} PROPERTIES
                      RUNTIME_OUTPUT_DIRECTORY "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      RUNTIME_OUTPUT_DIRECTORY_DEBUG "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      RUNTIME_OUTPUT_DIRECTORY_RELEASE "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      SUFFIX ".exe"
)
