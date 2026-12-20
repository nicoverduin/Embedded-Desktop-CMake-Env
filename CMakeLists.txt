#
# @file     CMakeLists.txt
# @brief    Root CMakeFile for all vscode (sub)projects in this main Folder
# @author   Nico Verduin
# @date     16-9-2025
# This is the startup CMakeLists.txt file
#
cmake_minimum_required(VERSION 3.5...3.31)

# get the Top root path
get_filename_component(TOP_ROOT_PATH  "./" ABSOLUTE )
message(STATUS "Top root path: " ${TOP_ROOT_PATH})    

# set the GCC and G++ compilers
#set(CMAKE_C_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/gcc.exe)
#set(CMAKE_CXX_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/g++.exe)

# just set a bunch of dummy parameters
set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_C_COMPILER_WORKS 1)
set(CMAKE_CXX_COMPILER_WORKS 1)

#______________________________________________________________________________
# delete the build folder. This fix removes the need
# to rebuild the build folder if the target 
# list is empty. By pressing the build button, the build folder
# will be rebuilt. Could be a reason to keep projects_active.cmake limited
# Now you can open any cmakelists.txt in the folder in VSCode, save it and
# the project target list will be rebuilt

message(STATUS "Removing " ${CMAKE_CURRENT_BINARY_DIR})
file(REMOVE_RECURSE ${CMAKE_CURRENT_BINARY_DIR})

#______________________________________________________________________________

# give the project the root folder name. We need a project name to continue
# processing but it will change for each selected sub project
cmake_path(GET CMAKE_CURRENT_SOURCE_DIR FILENAME PROJECT_NAME)
string(REPLACE " " "_" ProjectId ${PROJECT_NAME})
project(${PROJECT_NAME} NONE)

# add our (sub) projects
include ("cmakefiles/projects_active.cmake")
