#
# @file     projects_active.cmake
# @brief    Contains all active external subprojects for AVR and Desktop/Console
# @author   Nico Verduin
# @version  2.0
# @date     19-12-2026
#

# Macro to add an external project with its own isolated binary build directory
macro(add_external_project PROJECT_PATH)
    # Extract the folder name from the path (e.g., "Blinky_AVR")
    get_filename_component(PROJECT_NAME "${PROJECT_PATH}" NAME)
    
    # Add the subdirectory with its own build directory inside _build
    add_subdirectory("${PROJECT_PATH}" "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}")
endmacro()

# Active projects are loaded based on the selected VS Code CMake Kit
if(ACTIEF_PLATFORM STREQUAL "AVR")
    add_external_project("F:/Projects/Blinky_AVR")
    # AVR microcontroller projects (added automatically by create_project.py)
    add_external_project("F:/Projects/blinky_avr")
else()
    # Windows Console, wxWidgets, and Dear ImGui projects (added automatically by create_project.py)

endif()
