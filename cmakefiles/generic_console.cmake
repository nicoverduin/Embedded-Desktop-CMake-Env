
# @file     generic.cmake
# @brief    Generic console Cmake
# @author   Nico Verduin
# version   2.0 Updated
# @date     20-10-2026
#

# Forceer de MinGW compiler voor console apps (overschrijft eventuele eerdere AVR compilers)
set(CMAKE_C_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/gcc.exe)
set(CMAKE_CXX_COMPILER ${TOP_ROOT_PATH}/mingw64/bin/g++.exe)

message(STATUS "CMAKE_C_COMPILER is set to ${CMAKE_C_COMPILER}")
message(STATUS "CMAKE_CXX_COMPILER is set to ${CMAKE_CXX_COMPILER}")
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
# create an empty list
SET(temp_list "")

# search for all .h, .hpp and .inc files within this project
# and put result in temporary list
FILE(GLOB_RECURSE  temp_list  ${CMAKE_CURRENT_SOURCE_DIR}/*.h ${CMAKE_CURRENT_SOURCE_DIR}/*.hpp ${CMAKE_CURRENT_SOURCE_DIR}/*.inc)

# strip the filename and type and add it to the temp list
FOREACH(file_path ${temp_list})

    # strip the file name
    GET_FILENAME_COMPONENT(dir_path ${file_path} PATH)

    # extend our pathname list
    SET(dir_list ${dir_list} ${dir_path})

ENDFOREACH()

#remove any duplicate foldernames (which is bound to happen)
LIST(REMOVE_DUPLICATES dir_list)

# add the left over subfolder names for the compiler
FOREACH(subdir ${dir_list})
    include_directories(${subdir})
    message(STATUS "Subdirectory for compiler search : " ${subdir})
ENDFOREACH()

message(STATUS "CMAKE_BUILD_TYPE is " ${CMAKE_BUILD_TYPE})

if (CMAKE_BUILD_TYPE STREQUAL "Release")
  message(STATUS "*** Setup RELEASE VERSION *** for " ${PROJECT_NAME})
else()
  message(STATUS "*** Setup DEBUG VERSION *** for " ${PROJECT_NAME})
endif()

find_library(OTHER_DLL NAMES thirdparty PATHS ${CMAKE_SOURCE_DIR})

# now get all of the sources within this project including their absolute directories
file(GLOB_RECURSE PROJECT_SRC CONFIGURE_DEPENDS 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.c" 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.cpp" 
    "${CMAKE_CURRENT_SOURCE_DIR}/*.asm"
)


# force the linker to build a console application 
if(WIN32)
    set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} -mconsole")
endif()

# Define the build target for the executable
add_executable(${PROJECT_NAME} ${PROJECT_SRC})
# Enable warnings from the compiler
target_compile_options(${PROJECT_NAME} PRIVATE -Wall)

# uncomment the lines below if you want to store the executable elsewhere
# save the executable in the root of your project.So no more in the build folder
set_target_properties(${PROJECT_NAME} PROPERTIES
                      RUNTIME_OUTPUT_DIRECTORY "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      RUNTIME_OUTPUT_DIRECTORY_DEBUG "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      RUNTIME_OUTPUT_DIRECTORY_RELEASE "$<1:${CMAKE_CURRENT_SOURCE_DIR}>"
                      SUFFIX ".exe"
)
