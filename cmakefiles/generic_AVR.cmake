#
# @file     generic_avr.cmake
# @brief    Generic CMakeFile for AVR projects in VSCode
#           Needs to be imported into the root of the individual
#           sub projects during execution
# @author   Nico Verduin (gecorrigeerd voor multi-project isolatie)
# version   2.1
#

# Controleer of er een specifieke AVR controller is ingesteld
if (NOT DEFINED TARGET_CPU)
    message(STATUS "No TARGET_CPU defined, using default atxmega256a3u")
    set(TARGET_CPU atxmega256a3u)
    set(COMPORT usb)
    set(PROGRAMMER avrispmkII)
endif()

if(NOT DEFINED F_CPU)
    set(F_CPU "3333333UL")
endif()

# Zorg dat parameters kleine letters zijn
string(TOLOWER "${TARGET_CPU}" TARGET_CPU)
if(DEFINED COMPORT)
    string(TOLOWER "${COMPORT}" COMPORT)
endif()

# Print overzicht in de CMake output
message(STATUS "--------------------------------------------------")
message(STATUS "TARGET_CPU defined as : ${TARGET_CPU}")
message(STATUS "COMPORT defined as    : ${COMPORT}")
message(STATUS "PROGRAMMER defined as : ${PROGRAMMER}")
message(STATUS "F_CPU defined as      : ${F_CPU}")
message(STATUS "--------------------------------------------------")

# Toolchain paden voor Windows
if(${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Windows")
    get_filename_component(TOOLCHAIN_PATH "${TOP_ROOT_PATH}/avr-gcc/bin" ABSOLUTE)
    message(STATUS "Toolchain path: ${TOOLCHAIN_PATH}")
    get_filename_component(AVRDUDE_PATH   "${TOP_ROOT_PATH}/avrdude" ABSOLUTE)
    message(STATUS "AVRDUDE path  : ${AVRDUDE_PATH}")
endif()

# Bestandsextensies per OS
if(${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Darwin" OR ${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Linux")
    set(FILE_EXTENSION "")
else()
    set(FILE_EXTENSION ".exe")
endif()

# Compilers en AVR tools
set(CMAKE_C_COMPILER   "${TOOLCHAIN_PATH}/avr-gcc${FILE_EXTENSION}")
set(CMAKE_CXX_COMPILER "${TOOLCHAIN_PATH}/avr-g++${FILE_EXTENSION}")
set(AVR_SIZE           "${TOOLCHAIN_PATH}/avr-size${FILE_EXTENSION}")
set(AVR_OBJCOPY        "${TOOLCHAIN_PATH}/avr-objcopy${FILE_EXTENSION}")
set(AVR_OBJDUMP        "${TOOLCHAIN_PATH}/avr-objdump${FILE_EXTENSION}")
set(AVR_READELF        "${TOOLCHAIN_PATH}/avr-readelf${FILE_EXTENSION}")
set(AVR_DUDE           "${AVRDUDE_PATH}/avrdude${FILE_EXTENSION}")
message(STATUS "AVRDUDE : ${AVR_DUDE}")

set(AVR_PATH "${TOOLCHAIN_PATH}/..")
set(LIBRARIES "")

# Sla compiler checks over (cross-compiling)
set(CMAKE_C_COMPILER_WORKS 1)
set(CMAKE_CXX_COMPILER_WORKS 1)

# Genereer compile_commands.json voor VSCode IntelliSense / clangd
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Functie om subdirectories en bronbestanden te zoeken
FUNCTION(subdirlist search_dir return_list type)
    FILE(GLOB_RECURSE new_list
        ${search_dir}/*.c ${search_dir}/*.h
        ${search_dir}/*.cpp ${search_dir}/*.hpp
        ${search_dir}/*.s ${search_dir}/*.inc
    )

    SET(temp_list "")
    FOREACH(file_path ${new_list})
        if (${type} STREQUAL "D")
            get_filename_component(path_file ${file_path} PATH)
        else()
            set(path_file ${file_path})
        endif()
        SET(temp_list ${temp_list} ${path_file})
    ENDFOREACH()

    LIST(REMOVE_DUPLICATES temp_list)
    set(${return_list} ${temp_list} PARENT_SCOPE)
ENDFUNCTION()

# Geef het project de naam van de huidige submap
cmake_path(GET CMAKE_CURRENT_SOURCE_DIR FILENAME PROJECT_NAME)
string(REPLACE " " "_" ProjectId ${PROJECT_NAME})

set(SAVE_C_COMPILER   ${CMAKE_C_COMPILER})
set(SAVE_CXX_COMPILER ${CMAKE_CXX_COMPILER})

project(${PROJECT_NAME} C CXX)
message(STATUS "Projectname = ${PROJECT_NAME}")

set(CMAKE_C_COMPILER   ${SAVE_C_COMPILER})
set(CMAKE_CXX_COMPILER ${SAVE_CXX_COMPILER})

# Verzamel include-directories van het huidige project
include_directories(${PROJECT_SOURCE_DIR})

set(subdirs "")
SUBDIRLIST(${PROJECT_SOURCE_DIR} subdirs "D")
FOREACH(subdir ${subdirs})
    if (MESSAGING)
        message(STATUS "Adding subdir: ${subdir}")
    endif()
    include_directories(${subdir})
ENDFOREACH()

# Verzamel bronbestanden en headers uit eventuele externe libraries
set(PROJECT_SOURCES "")
FOREACH (lib ${LIBRARY})
    message(STATUS "Adding library: ${lib}")
    set(subdirs "")
    SUBDIRLIST(${TOP_ROOT_PATH}/libraries/${lib} subdirs "D")
    FOREACH(subdir ${subdirs})
        if (MESSAGING)
            message(STATUS "  Adding lib subdir: ${subdir}")
        endif()
        include_directories(${subdir})
        list(APPEND PROJECT_SOURCES "${subdir}/*.c" "${subdir}/*.h" "${subdir}/*.cpp" "${subdir}/*.hpp")
    ENDFOREACH()
ENDFOREACH()

set(PROJECT_SRC "")
list(LENGTH PROJECT_SOURCES length_of_sources)
if(${length_of_sources} GREATER 0)
    file(GLOB_RECURSE PROJECT_SRC CONFIGURE_DEPENDS ${PROJECT_SOURCES})
endif()

# Verzamel alle bronbestanden uit het huidige project zelf
set(subdirs "")
SUBDIRLIST(${PROJECT_SOURCE_DIR} subdirs "S")
FOREACH(subdir ${subdirs})
    if (MESSAGING)
        message(STATUS "  Adding sourcefile: ${subdir}")
    endif()
    list(APPEND PROJECT_SRC ${subdir})
ENDFOREACH()

# Maak het ELF-target aan
add_executable(${PROJECT_NAME}.elf ${PROJECT_SRC})

# --- TARGET-SPECIFIEKE COMPILER & LINKER OPTIES (Geïsoleerd per project!) ---
target_compile_definitions(${PROJECT_NAME}.elf PRIVATE
    F_CPU=${F_CPU}
    __DELAY_BACKWARD_COMPATIBLE__
)

target_compile_options(${PROJECT_NAME}.elf PRIVATE
    -mmcu=${TARGET_CPU}
    -Os
    -fdata-sections
    -ffunction-sections
    -fpack-struct
    -fshort-enums
    -Wall
    -funsigned-char
    -funsigned-bitfields
)

target_link_options(${PROJECT_NAME}.elf PRIVATE
    -mmcu=${TARGET_CPU}
    -Wl,--gc-sections
    -Wl,--Map=${PROJECT_BINARY_DIR}/${PROJECT_NAME}.map
    -lm
)

# Float printf ondersteuning alleen voor atxmega256a3u
if (TARGET_CPU STREQUAL "atxmega256a3u")
    target_link_options(${PROJECT_NAME}.elf PRIVATE
        -Wl,-u,vfprintf
        -lprintf_flt
    )
endif()

# Extra debug output indien VERBOSE is ingesteld
if (VERBOSE)
    target_link_options(${PROJECT_NAME}.elf PRIVATE
        -Wl,--print-memory-usage
        -Wl,--print-gc-sections
    )
    target_compile_options(${PROJECT_NAME}.elf PRIVATE -v)
    set(FLASH_VERBOSE_FLAG "-v")
endif()

# Post-build stappen (.lss, .hex en geheugengebruik)
add_custom_command(
    TARGET ${PROJECT_NAME}.elf
    POST_BUILD
    COMMAND ${AVR_OBJDUMP} -h -S ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf > ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.lss
    COMMAND ${AVR_READELF} -x .data ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf >> ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.lss
    COMMAND ${AVR_OBJCOPY} --strip-all ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf
    COMMAND ${AVR_OBJCOPY} -j .text -j .data -O ihex ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.hex
    COMMAND ${AVR_OBJDUMP} -h -S ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf > ${PROJECT_BINARY_DIR}/${PROJECT_NAME}_after_strip.lss
    COMMAND ${AVR_READELF} -x .data ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf >> ${PROJECT_BINARY_DIR}/${PROJECT_NAME}_after_strip.lss
    COMMAND ${AVR_SIZE} -A ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf
)

# Flash target via avrdude
if (${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Darwin" OR ${CMAKE_HOST_SYSTEM_NAME} STREQUAL "Linux")
    if (${TARGET_CPU} STREQUAL "atmega328p")
        set(PORT_COMMAND "-P${COMPORT}")
    else()
        set(PORT_COMMAND "")
    endif()

    add_custom_target(FLASH_${PROJECT_NAME}
        ${AVR_DUDE} -e -p ${TARGET_CPU} -c ${PROGRAMMER} ${PORT_COMMAND} -b115200 ${FLASH_VERBOSE_FLAG} -U flash:w:${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf:a
        DEPENDS ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf
    )
else()
    add_custom_target(FLASH_${PROJECT_NAME}
        ${AVR_DUDE} -e -p ${TARGET_CPU} -P ${COMPORT} -c ${PROGRAMMER} -b115200 ${FLASH_VERBOSE_FLAG} -U flash:w:${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf:a
        DEPENDS ${PROJECT_BINARY_DIR}/${PROJECT_NAME}.elf
    )
endif()
