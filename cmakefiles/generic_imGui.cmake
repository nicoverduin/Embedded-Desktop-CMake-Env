#
# @file     generic_imgui.cmake
# @brief    Generic imGUI Cmake with opengl implemented
# @author   Nico Verduin
# version   2.0  updated for external projects
# @date     17-12-2026
#

# Forceer de MinGW compiler voor Windows ImGui apps
set(CMAKE_C_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/gcc.exe)
set(CMAKE_CXX_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/g++.exe)

# Make sure compile_commands.json is generated
# (which is used by clangd for autocompletion and such)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(ROOT_DIR ${TOP_ROOT_PATH})
message(STATUS "ROOT_DIR : " ${ROOT_DIR})

# get the project's root folder name
cmake_path(GET CMAKE_CURRENT_SOURCE_DIR FILENAME PROJECT_NAME)
# and convert it for a valid project name
string(REPLACE " " "_" ProjectId ${PROJECT_NAME})

# set the project type (ie CXX and C)
project(${PROJECT_NAME} C CXX)

# search for all involved subdirectories within this project
# create an empty list
SET(PROJECT_DIRECTORIES "")

# search for all .h and .hpp files within this project
# and put result in PROJECT_DIRECTORIES
# we use opengl3 as render library
FILE(GLOB PROJECT_DIRECTORIES ${ROOT_DIR}/libraries/imgui/imgui*.h
                              ${ROOT_DIR}/libraries/imgui/backends/imgui_impl_opengl3.h
                              ${ROOT_DIR}/libraries/imgui/backends/imgui_impl_win32.h
)
message(STATUS "imgui ROOT_DIR " ${ROOT_DIR})

# extend the list with our specific project includes                   
set(temp_list "")
FILE(GLOB_RECURSE temp_list ${CMAKE_CURRENT_SOURCE_DIR}/*.h
                            ${CMAKE_CURRENT_SOURCE_DIR}/*.hpp
)

message(STATUS "imgui CMAKE Current source dir : " ${CMAKE_CURRENT_SOURCE_DIR})

foreach(temp ${temp_list})
  set(PROJECT_DIRECTORIES ${PROJECT_DIRECTORIES} ${temp})
endforeach(temp ${templist})

# strip the filename and type 
set(dir_list "")
FOREACH(file ${PROJECT_DIRECTORIES})
    # strip the file name
    GET_FILENAME_COMPONENT(dir_path ${file} PATH)
    # extend our pathname list
    SET(dir_list ${dir_list} ${dir_path})
ENDFOREACH()

# remove any duplicate foldernames (which is bound to happen)
LIST(REMOVE_DUPLICATES dir_list)

# add the left over subfolder names for the compiler
FOREACH(subdir ${dir_list})
    include_directories(${subdir})
    message(STATUS "Subdirectory for compiler search : " ${subdir})
ENDFOREACH()

# get the sources
message(STATUS "Get the source files")
SET(PROJECT_SOURCES "")

# First get the source files that are always needed
FILE(GLOB PROJECT_SOURCES ${ROOT_DIR}/libraries/imgui/imgui*.cpp
                          ${ROOT_DIR}/libraries/imgui/backends/imgui_impl_opengl3.cpp
                          ${ROOT_DIR}/libraries/imgui/backends/imgui_impl_win32.cpp
)

# Then get all the source files of our project including subdirectories                     
SET(temp_list "")
FILE(GLOB_RECURSE temp_list   ${CMAKE_CURRENT_SOURCE_DIR}/*.c 
                              ${CMAKE_CURRENT_SOURCE_DIR}/*.cpp )

# and merge everything together
foreach(temp ${temp_list})
    set(PROJECT_SOURCES ${PROJECT_SOURCES} ${temp})
endforeach()

# list all sources to compile
FOREACH(file_path ${PROJECT_SOURCES})
    message(STATUS "File to compile : " ${file_path})   
ENDFOREACH()

# add the specific libraries for opengl
link_libraries(opengl32 gdi32 dwmapi)

# some compiler and linker options
add_link_options(-static-libgcc)
add_link_options(-static-libstdc++)
add_compile_options(-DUNICODE -D_UNICODE)
add_link_options(--static -mwindows)

# Force WIN32 target under Generic system name
set(WIN32 ON)

# Define the build target for the executable
add_executable(${PROJECT_NAME} WIN32 ${PROJECT_SOURCES})

# Enable warnings from the compiler
target_compile_options(${PROJECT_NAME} PRIVATE -Wall)

# Save the executable in the root of your project with .exe suffix
set_target_properties(${PROJECT_NAME} PROPERTIES
                      RUNTIME_OUTPUT_DIRECTORY "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      RUNTIME_OUTPUT_DIRECTORY_DEBUG "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      RUNTIME_OUTPUT_DIRECTORY_RELEASE "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      SUFFIX ".exe"
)
