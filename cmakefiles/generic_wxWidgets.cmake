#
# @file     generic_wxWidgets.cmake
# @brief    Generic wxWidgets CMake (Static Portable Build)
# @author   Nico Verduin
# @version  3.0
# @date     2026-12-21
#

set(CMAKE_C_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/gcc.exe)
set(CMAKE_CXX_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/g++.exe)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Get the project's root folder name
cmake_path(GET CMAKE_CURRENT_SOURCE_DIR FILENAME PROJECT_NAME)
string(REPLACE " " "_" ProjectId ${PROJECT_NAME})

project(${PROJECT_NAME} C CXX)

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

# Find the static monolithic wxWidgets library and setup.h directory
file(GLOB WX_LIB_DIR "${WX_DIR}/lib/gcc_*")
file(GLOB WX_SETUP_DIR "${WX_DIR}/lib/gcc_*/mswu*")
find_library(WXWIDGETS_LIB NAMES wxmsw32u wxmsw33u PATHS ${WX_LIB_DIR} NO_DEFAULT_PATH)

# Find all project source files
file(GLOB_RECURSE PROJECT_SRC CONFIGURE_DEPENDS 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.c" 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.cpp" 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.asm"
)

set(WIN32 ON)
add_executable(${PROJECT_NAME} WIN32 ${PROJECT_SRC})

target_include_directories(${PROJECT_NAME} PRIVATE 
    "${WX_DIR}/include"
    ${WX_SETUP_DIR}
)

# Required Windows system libraries & static runtime flags for static wxWidgets
target_compile_definitions(${PROJECT_NAME} PRIVATE __WXMSW__ _UNICODE UNICODE)
target_compile_options(${PROJECT_NAME} PRIVATE -Wall)

target_link_libraries(${PROJECT_NAME} PRIVATE
    ${WXWIDGETS_LIB}
    wxpng wxjpeg wxtiff wxzlib wxregexu wxexpat
    kernel32 user32 gdi32 comdlg32 winspool winmm shell32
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
