#
# @file     generic.cmake
# @brief    Generic CMakeFile for AVRprojects in VSCode
#           Needs to be imported into the root of the individual
#           sub projects during execution
# @author   Nico Verduin
# version   2.0  original redesign 2025 allowing multiple AVR architectures
# @date     20-10-2026
#

# check if we are using a specific AVR controller. 
# This would be in the CMakeLists.txt if the specific project

# prepare settings for all AVR projects
# default CPU to build for
if (NOT DEFINED TARGET_CPU)
    message(STATUS "No TARGET_CPU defined, using default atxmega256a3u")
    # default CPU
    set(TARGET_CPU atxmega256a3u)
    # default COM PORT
    set (COMPORT usb)
    # default programmer
    set(PROGRAMMER avrispmkII)
  
endif()

add_compile_definitions(F_CPU=3333333UL)

message(STATUS "TARGET_CPU defined as : " ${TARGET_CPU})
message(STATUS "COMPORT defined as    : " ${COMPORT})
message(STATUS "PROGRAMMER defined as : " ${PROGRAMMER})    

# Make sure parameters are lower case
string(TOLOWER ${TARGET_CPU} TARGET_CPU)
if(DEFINED COMPORT)
    string(TOLOWER "${COMPORT}" COMPORT)
endif()


# If we use standard installation no change in this file is needed
if(${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Windows")
    # windows avr-gcc compiler
    # Get the abdolute path to these folders usin CMAKE
    get_filename_component(TOOLCHAIN_PATH  "${TOP_ROOT_PATH}/avr-gcc/bin" ABSOLUTE)
    message(STATUS "Toolchain path: " ${TOOLCHAIN_PATH})   
    get_filename_component(AVRDUDE_PATH    "${TOP_ROOT_PATH}/avrdude" ABSOLUTE)
    message(STATUS "AVRDUDE path: " ${AVRDUDE_PATH})

endif()

# do we need file extensions?
if(${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Darwin" OR ${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Linux")
    # OSX no file extension
    set(FILE_EXTENSION "")
else()
    # Windows with file extension
    set(FILE_EXTENSION ".exe")
endif()

# our compilers
set (CMAKE_C_COMPILER   ${TOOLCHAIN_PATH}/avr-gcc${FILE_EXTENSION} )
set (CMAKE_CXX_COMPILER ${TOOLCHAIN_PATH}/avr-g++${FILE_EXTENSION})
set (AVR_SIZE           ${TOOLCHAIN_PATH}/avr-size${FILE_EXTENSION} )
set (AVR_OBJCOPY        ${TOOLCHAIN_PATH}/avr-objcopy${FILE_EXTENSION} )
set (AVR_OBJDUMP        ${TOOLCHAIN_PATH}/avr-objdump${FILE_EXTENSION} )
set (AVR_READELF        ${TOOLCHAIN_PATH}/avr-readelf${FILE_EXTENSION} )
set (AVR_DUDE           ${AVRDUDE_PATH}/avrdude${FILE_EXTENSION}) 
message(STATUS AVRDUDE : ${AVR_DUDE} )

# set path for the compiler
set(AVR_PATH "${TOOLCHAIN_PATH}/..")

#default no libraries are added to the project
set(LIBRARIES "")   

# no need to check compilers
set(CMAKE_C_COMPILER_WORKS 1)
set(CMAKE_CXX_COMPILER_WORKS 1)

# Make sure compile_commands.json is generated
# (which is used by clangd for autocompletion and such)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# function to get all the subdirectories from the given search_dir
# that contain types of files as defined in type
# type = "D"  : directories only
# rest is all source files with path + filename
# see also https://stackoverflow.com/questions/17653738/recursive-cmake-search-for-header-and-source-files

FUNCTION(subdirlist search_dir return_list type)
  # get all files in all subdirs from search_dir and put these into new_list
  # filter on C source and header files (*.C, *.H files)
  #           C++ source and header files (*.CPP, *.HPP files)
  #           Assembly source and header files (*.S, *.INC files)
  # removes any duplicates
  #

  # search in the given directory andput all found files in new_list
  FILE(GLOB_RECURSE  new_list  ${search_dir}/*.c ${search_dir}/*.h ${search_dir}/*.cpp ${search_dir}/*.hpp ${search_dir}/*.s ${search_dir}/*.inc)

  # create an empty list
  SET(temp_list "")

  # get the full path and put into file_path
  FOREACH(file_path ${new_list})

      # check if we want the directories only
      if (${type} STREQUAL "D")
          # only directories that contain source files
          get_filename_component(path_file ${file_path} PATH)
      else()
          # full path + filename
          set(path_file ${file_path})
      endif()
     
      # extend our temp_list with the new path or path+filename
      SET(temp_list ${temp_list} ${path_file})
  ENDFOREACH()

  # remove any duplicate foldernames
  LIST(REMOVE_DUPLICATES temp_list)

  #return a cleaned list of our searched directories
  set(${return_list} ${temp_list} PARENT_SCOPE)

ENDFUNCTION()

# set our generic compiler and link options. These should work for 
# all ATMEL controllers. Additional options can be set in the local
# sub project CMakeLists.txt file
add_compile_options("-Os")
add_compile_options(-fdata-sections)
add_compile_options(-ffunction-sections)
add_compile_options("-fpack-struct")
add_compile_options("-fshort-enums")
add_compile_options("-Wall")
add_compile_options("-funsigned-char")
add_compile_options("-funsigned-bitfields")
add_compile_options("-c")
add_compile_options("-D__DELAY_BACKWARD_COMPATIBLE__")
add_link_options(-Wl,--gc-sections)
add_link_options(-lm)

# These next 2 options are  only needed for the atxmega256a3u if you are
# printing floats with printf. Is different kind of ATMEL controllers (i.e.
# Atmega328p) you do not need these options. So the preference is to add these  
# in the local CMakeLists.txt file of the sub project

# add_link_options(-Wl,-u,vfprintf)
# add_link_options(-lprintf_flt)

# give the current project the root folder name
cmake_path(GET CMAKE_CURRENT_SOURCE_DIR FILENAME PROJECT_NAME)
string(REPLACE " " "_" ProjectId ${PROJECT_NAME})
project(${PROJECT_NAME} NONE)

# Make sure parameters are lower case (for consistency)
string(TOLOWER ${TARGET_CPU} TARGET_CPU)
if(DEFINED COMPORT)
    string(TOLOWER "${COMPORT}" COMPORT)
endif()

# Koppel automatisch de gedownloade ATtiny_DFP pack voor modernAVR chips (zoals attiny814)
if(TARGET_CPU MATCHES "^attiny" AND EXISTS "${TOP_ROOT_PATH}/ATtiny_DFP")
    include_directories("${TOP_ROOT_PATH}/ATtiny_DFP/include")
    add_compile_options(-B "${TOP_ROOT_PATH}/ATtiny_DFP/gcc/dev/${TARGET_CPU}")
    add_link_options(-B "${TOP_ROOT_PATH}/ATtiny_DFP/gcc/dev/${TARGET_CPU}")
endif()

# set the correct controller (the local CMakeLists.txt file could set TARGET_CPU)
add_compile_options("-mmcu=${TARGET_CPU}")
add_link_options(-mmcu=${TARGET_CPU})

# if the student wants to use printf with float support and forgets to modify
# the local CMakeLists.txt file, we add it here for the atxmega256a3u
# as it is the only controller that supports this (at the time of writing)
if (TARGET_CPU EQUAL atxmega256a3u)
    add_link_options(-Wl,-u,vfprintf)
    add_link_options(-lprintf_flt)
endif()

# Save the current compiler settings as we will reset the project
# causing these settings to be lost. Then the generic GCC compiler (in system path) will be called
# causing compile errors
set(SAVE_C_COMPILER ${CMAKE_C_COMPILER})
set(SAVE_CXX_COMPILER ${CMAKE_CXX_COMPILER})

# Now the project is reset to the currnt sub project
project(${PROJECT_NAME} C CXX NONE)
message(STATUS "Projectname = " ${PROJECT_NAME})

# output a map file from the link process
add_link_options("-Wl,--Map=${PROJECT_BINARY_DIR}/${PROJECT_NAME}.map")

# add projectsearch directories for the compiler
set (subdirs "")
include_directories(${PROJECT_SOURCE_DIR})

if (MESSAGING)
    message(STATUS "Adding project source dir subdirectories: "  ${PROJECT_SOURCE_DIR}  )
endif()

SUBDIRLIST(${PROJECT_SOURCE_DIR} subdirs "D" )
FOREACH(subdir ${subdirs})

if (MESSAGING)
    message(STATUS "Adding subdir: " ${subdir})
endif()

    include_directories(${subdir})
ENDFOREACH()

# append project source folder
set(subdirs "")
#
# Get all required libraries for their sources and includes
#
FOREACH (lib ${LIBRARY})
    message(STATUS "Adding library: " ${lib})   

    if (MESSAGING)
        message(STATUS "  Searching in: " ${TOP_ROOT_PATH}/libraries/${lib})
    endif() 
    # find all source folders from the library root on downwards
    
    set(subdirs "")
    SUBDIRLIST( ${TOP_ROOT_PATH}/libraries/${lib} subdirs "D")
    FOREACH(subdir ${subdirs})

      if (MESSAGING)
        message(STATUS "  Adding subdir: " ${subdir})
      endif()

      # add the subfolders for the compiler
      include_directories(${subdir})
      # add all sources files in files to be compiled
      list(APPEND PROJECT_SOURCES "${subdir}/*.c" "${subdir}/*.h")
    ENDFOREACH()
ENDFOREACH()

# get all the sources. including those from sub directories
list(LENGTH PROJECT_SOURCES length_of_sources)
if(${length_of_sources} GREATER 0)

  #  Get all source files from the includedlibraries
  file(GLOB_RECURSE PROJECT_SRC CONFIGURE_DEPENDS ${PROJECT_SOURCES} "${PROJECT_SOURCE_DIR}/*.c" "${PROJECT_SOURCE_DIR}/*.cpp" "${PROJECT_SOURCE_DIR}/*.h" "${PROJECT_SOURCE_DIR}/*.hpp" "${PROJECT_SOURCE_DIR}/*.s" "${PROJECT_SOURCE_DIR}/*.inc")
endif()

# Get all the sources from our actual project included
set(subdirs "")
SUBDIRLIST( ${PROJECT_SOURCE_DIR} subdirs "S")
FOREACH(subdir ${subdirs})

  if (MESSAGING)
    message(STATUS "  Adding sourcefile: " ${subdir})
  endif()

  # add the subfolders for the compiler
  #include_directories(${subdir})
  # add all sources files in files to be compiled
  list(APPEND PROJECT_SRC ${subdir})
ENDFOREACH()

# Set to 1 in local CmakeLists.txt and will generate lots of output
if (VERBOSE)
    # print the memory used in the elf file. A bit useless as it contains
    # lots of info not flashed to the chip
    add_link_options(-Wl,--print-memory-usage)

    # outputs all the parts of .data and .text (mostly defined as .rodata)
    # that are remove due to --gc-sections option
    add_link_options(-Wl,--print-gc-sections)

    # show in detail every compile step
    add_compile_options("-v")

    # set verbose on during flash
    set(FLASH_VERBOSE_FLAG "-v")
endif()

# make sure we use the correct compilers. So restore our compiler settings
set (CMAKE_C_COMPILER ${SAVE_C_COMPILER})
set (CMAKE_CXX_COMPILER ${SAVE_CXX_COMPILER})

# create our elf file
add_executable(${PROJECT_NAME}.elf
        ${PROJECT_SRC}
)

# post build process
# Clean up unused and info code and removing DEBUG info etc
add_custom_command(
    TARGET ${PROJECT_NAME}.elf
    POST_BUILD
    # add some output formats
    COMMAND ${AVR_OBJDUMP} -h -S ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf  > ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.lss
    # add memory dump of data section at the end of .lss file
    COMMAND ${AVR_READELF} -x .data ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf  >>  ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.lss
    # remove all unneccesary labels etc
    COMMAND ${AVR_OBJCOPY} --strip-all ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf
    # create an intel .hex file
    COMMAND ${AVR_OBJCOPY} -j .text -j .data  -O ihex ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.hex
    # memory dump after stripping als excessive info
    COMMAND ${AVR_OBJDUMP} -h -S ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf  > ${PROJECT_BINARY_DIR}/${PROJECT_NAME}_after_strip.lss
    # add memory dump of data section at the end of .lss file
    COMMAND ${AVR_READELF} -x .data ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf  >>  ${PROJECT_BINARY_DIR}/${PROJECT_NAME}_after_strip.lss
    # and show the size of our program. Change the -A to -B to get a one line size format
    # has no impact on execution
    COMMAND ${AVR_SIZE} -A ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf
)

# For Windows avrdude needs a COMport. On a Mac it does not
if (${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Darwin" OR ${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Linux")
    # for OSx and linux dor nothing

    # avrdude PORT_COMMAND
    if (${TARGET_CPU} STREQUAL "atmega328p")
        # i.e. for the UNO we need a comport on OSx
        set(PORT_COMMAND "-P${COMPORT}")
    else()
        # for the xmega and attiny1627 we leave it out
        set(PORT_COMMAND "")
    endif()

    # the actual Avrdude command
    add_custom_target(FLASH_${PROJECT_NAME}
            ${AVR_DUDE} -e -p ${TARGET_CPU}  -c ${PROGRAMMER} ${PORT_COMMAND} -b115200  ${FLASH_VERBOSE_FLAG} -U flash:w:${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf:a
            DEPENDS ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf
    )
else()
    # for Windows (much easier)
    # avrdude command
    add_custom_target(FLASH_${PROJECT_NAME}
        ${AVR_DUDE}  -e -p ${TARGET_CPU} -P ${COMPORT} -c ${PROGRAMMER} -b115200  ${FLASH_VERBOSE_FLAG} -U flash:w:${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf:a
        DEPENDS ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf
    )
endif()
