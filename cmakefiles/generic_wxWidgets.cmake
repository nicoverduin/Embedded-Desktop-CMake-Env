#
# @file     generic_wxWidgets.cmake
# @brief    Generic wxWidgets Cmake
# @author   Nico Verduin
# version   2.1 updated
# @date     17-12-2026
#

set(CMAKE_C_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/gcc.exe)
set(CMAKE_CXX_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/g++.exe)

# Make sure compile_commands.json is generated
# (which is used by clangd for autocompletion and such)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(SAVE_SOURCE_DIR ${CMAKE_CURRENT_SOURCE_DIR})

# get the project's root folder name
cmake_path(GET CMAKE_CURRENT_SOURCE_DIR FILENAME PROJECT_NAME)

# and convert it for a valid project name
string(REPLACE " " "_" ProjectId ${PROJECT_NAME})

# set the project type (ie CXX and C)
project(${PROJECT_NAME} C CXX)

# search for all involved subdirectories within this project
SET(temp_list "")
SET(dir_list "")

# search for all .h, .hpp and .inc files within this project
FILE(GLOB_RECURSE temp_list ${CMAKE_CURRENT_SOURCE_DIR}/*.h ${CMAKE_CURRENT_SOURCE_DIR}/*.hpp ${CMAKE_CURRENT_SOURCE_DIR}/*.inc)

# strip the filename and type and add it to the temp list
FOREACH(file_path ${temp_list})
    GET_FILENAME_COMPONENT(dir_path ${file_path} PATH)
    SET(dir_list ${dir_list} ${dir_path})
ENDFOREACH()

# remove any duplicate foldernames
if(dir_list)
    LIST(REMOVE_DUPLICATES dir_list)
    FOREACH(subdir ${dir_list})
        include_directories(${subdir})
        message(STATUS "Subdirectory for compiler search : " ${subdir})
    ENDFOREACH()
endif()

# library build settings. Both should be ON for a monolithic library
set(wxBUILD_SHARED ON)
set(wxBUILD_MONOLITHIC ON)

message(STATUS "CMAKE_BUILD_TYPE is " ${CMAKE_BUILD_TYPE})

# Set wxWidgets root path with forward slashes
set(WX_DIR "C:/Program Files (x86)/wxWidgets")

if (CMAKE_BUILD_TYPE STREQUAL "Release")
  message(STATUS "*** Setup RELEASE VERSION *** for " ${PROJECT_NAME})
  find_library(WXWIDGETS_DLL NAMES wxmsw32u libwxmsw32u.a PATHS "${WX_DIR}/lib/gcc_x64_dll" NO_DEFAULT_PATH)
else()
  message(STATUS "*** Setup DEBUG VERSION *** for " ${PROJECT_NAME})
  find_library(WXWIDGETS_DLL NAMES wxmsw32u libwxmsw32u.a PATHS "${WX_DIR}/lib/gcc_x64_dll" NO_DEFAULT_PATH)
endif()

# Find all source files within this project
file(GLOB_RECURSE PROJECT_SRC CONFIGURE_DEPENDS 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.c" 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.cpp" 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.asm"
)

# Force WIN32 target
set(WIN32 ON)

# Define the build target for the executable
add_executable(${PROJECT_NAME} WIN32 ${PROJECT_SRC})

# Link wxWidgets include directories directly to this target
target_include_directories(${PROJECT_NAME} PRIVATE 
    "${WX_DIR}/include"
    "${WX_DIR}/lib/gcc_x64_dll/mswu"
)

# Enable warnings from the compiler
target_compile_options(${PROJECT_NAME} PRIVATE -Wall)

# Link executable to the wxWidgets target
target_link_libraries(${PROJECT_NAME} ${WXWIDGETS_DLL})

# Save the executable in the root of your project with .exe suffix
set_target_properties(${PROJECT_NAME} PROPERTIES
                      RUNTIME_OUTPUT_DIRECTORY "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      RUNTIME_OUTPUT_DIRECTORY_DEBUG "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      RUNTIME_OUTPUT_DIRECTORY_RELEASE "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      SUFFIX ".exe"
)
