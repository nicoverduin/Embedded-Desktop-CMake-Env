#!/usr/bin/env python3
"""
@file       create_project.py
@brief      Project generator for the Unified Embedded & Desktop CMake Environment
@author     Nico Verduin
@version    1.2
@date       2026-12-21
@license    MIT
"""

import os
import sys
import json
import pathlib

# ==============================================================================
# CONFIGURATION
# ==============================================================================
if getattr(sys, 'frozen', False):
    ENGINE_ROOT = pathlib.Path(sys.executable).resolve().parent
else:
    ENGINE_ROOT = pathlib.Path(__file__).resolve().parent

DEFAULT_PROJECTS_DIR = ENGINE_ROOT.parent / "Projects"
ACTIVE_PROJECTS_FILE = ENGINE_ROOT / "cmakefiles" / "projects_active.cmake"
CONFIG_FILE          = ENGINE_ROOT / ".create_project_config.json"

PROJECT_TYPES = {
    "1": {
        "name": "Console Application (C)",
        "cmake_file": "generic_console.cmake",
        "platform": "CONSOLE",
        "ext": "c",
        "template": """#include <stdio.h>

int main(void) {{
    printf("Hello, World from {project_name}!\\n");
    return 0;
}}
"""
    },
    "2": {
        "name": "AVR Microcontroller (C)",
        "cmake_file": "generic_avr.cmake",
        "platform": "AVR",
        "ext": "c",
        "template": """#include <avr/io.h>
#include <util/delay.h>

int main(void) {{
    // Setup code here
    while (1) {{
        // Main loop
    }}
    return 0;
}}
"""
    },
    "3": {
        "name": "wxWidgets Desktop GUI (C++)",
        "cmake_file": "generic_wxWidgets.cmake",
        "platform": "CONSOLE",
        "ext": "cpp",
        "template": """#include <wx/wxprec.h>
#ifndef WX_PRECOMP
    #include <wx/wx.h>
#endif

class MyApp : public wxApp {{
public:
    virtual bool OnInit();
}};

class MyFrame : public wxFrame {{
public:
    MyFrame() : wxFrame(nullptr, wxID_ANY, "{project_name}", wxDefaultPosition, wxSize(600, 400)) {{}}
}};

wxIMPLEMENT_APP(MyApp);

bool MyApp::OnInit() {{
    MyFrame *frame = new MyFrame();
    frame->Show(true);
    return true;
}}
"""
    },
    "4": {
        "name": "Dear ImGui OpenGL App (C++)",
        "cmake_file": "generic_imgui.cmake",
        "platform": "CONSOLE",
        "ext": "cpp",
        "template": """// Starter template for Dear ImGui with OpenGL3 + Win32 backend
#include "imgui.h"
#include "imgui_impl_win32.h"
#include "imgui_impl_opengl3.h"
#include <windows.h>

int WINAPI WinMain(HINSTANCE hInstance, HINSTANCE hPrevInstance, LPSTR lpCmdLine, int nCmdShow) {{
    // Initialize your Win32 window, OpenGL context, and ImGui loop here
    return 0;
}}
"""
    }
}

CMAKE_TEMPLATE = """#
# @file     CMakeLists.txt
# @brief    Project configuration for {project_name}
#

{avr_settings}# Uncomment the line below for verbose compiler output
# add_compile_options(-v)

# Do not change this last line below
include(${{TOP_ROOT_PATH}}/cmakefiles/{cmake_file})
"""
# ==============================================================================
# HELPER FUNCTIONS
# ==============================================================================
def get_last_projects_dir() -> pathlib.Path:
    """Loads the last used parent projects directory, or returns the default."""
    if CONFIG_FILE.exists():
        try:
            data = json.loads(CONFIG_FILE.read_text(encoding="utf-8"))
            saved_path = pathlib.Path(data.get("last_projects_dir", ""))
            if saved_path.exists():
                return saved_path
        except Exception:
            pass
    return DEFAULT_PROJECTS_DIR

def save_last_projects_dir(path: pathlib.Path):
    """Saves the chosen parent projects directory for all future runs."""
    try:
        CONFIG_FILE.write_text(json.dumps({"last_projects_dir": str(path)}, indent=2), encoding="utf-8")
    except Exception:
        pass

def sanitize_project_name(name: str) -> str:
    """Replaces spaces and invalid characters with underscores."""
    return "".join(c if c.isalnum() or c in ("_", "-") else "_" for c in name.strip())

def register_in_active_cmake(project_path: pathlib.Path, platform: str):
    """Adds add_external_project() to the right platform block in projects_active.cmake."""
    ACTIVE_PROJECTS_FILE.parent.mkdir(parents=True, exist_ok=True)
    posix_path = project_path.as_posix()
    entry_line = f'    add_external_project("{posix_path}")\n'

    # Create default projects_active.cmake if it doesn't exist yet
    if not ACTIVE_PROJECTS_FILE.exists():
        initial_content = (
            "# Active projects configuration\n"
            "macro(add_external_project PROJECT_PATH)\n"
            "    get_filename_component(PROJECT_NAME \"${PROJECT_PATH}\" NAME)\n"
            "    add_subdirectory(\"${PROJECT_PATH}\" \"${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}\")\n"
            "endmacro()\n\n"
            "if(ACTIEF_PLATFORM STREQUAL \"AVR\")\n"
            "else()\n"
            "endif()\n"
        )
        ACTIVE_PROJECTS_FILE.write_text(initial_content, encoding="utf-8")

    content = ACTIVE_PROJECTS_FILE.read_text(encoding="utf-8")

    if posix_path in content:
        print(f"[INFO] Project is already registered in {ACTIVE_PROJECTS_FILE.name}")
        return

    lines = content.splitlines(keepends=True)
    new_lines = []
    inserted = False

    if platform == "AVR":
        for line in lines:
            new_lines.append(line)
            if 'if(ACTIEF_PLATFORM STREQUAL "AVR")' in line and not inserted:
                new_lines.append(entry_line)
                inserted = True
    else:
        for line in lines:
            new_lines.append(line)
            if line.strip().startswith("else()") and not inserted:
                new_lines.append(entry_line)
                inserted = True

    if not inserted:
        new_lines.append(f'\nadd_external_project("{posix_path}")\n')

    ACTIVE_PROJECTS_FILE.write_text("".join(new_lines), encoding="utf-8")
    print(f"[OK] Registered in {ACTIVE_PROJECTS_FILE}")

# ==============================================================================
# MAIN ROUTINE
# ==============================================================================
def main():
    print("=================================================================")
    print("  External CMake Project Generator")
    print("=================================================================")
    print("Select project type:")
    for key, info in PROJECT_TYPES.items():
        print(f"  [{key}] {info['name']}")
    print("  [Q] Quit")

    choice = input("\nChoice (1-4/Q): ").strip().upper()
    if choice == "Q" or choice not in PROJECT_TYPES:
        print("Aborted.")
        return

    selected = PROJECT_TYPES[choice]

    raw_name = input("Enter project name (e.g. Blinky_AVR or SensorApp): ").strip()
    if not raw_name:
        print("[ERROR] Project name cannot be empty.")
        return

    project_name = sanitize_project_name(raw_name)

    default_dir = get_last_projects_dir()
    base_dir_input = input(f"Target parent directory [{default_dir}]: ").strip()
    base_dir = pathlib.Path(base_dir_input).resolve() if base_dir_input else default_dir

    project_dir = base_dir / project_name
    if project_dir.exists():
        print(f"[ERROR] Directory already exists: {project_dir}")
        return

    # Create directories
    src_dir = project_dir / "src"
    inc_dir = project_dir / "include"
    src_dir.mkdir(parents=True, exist_ok=True)
    inc_dir.mkdir(parents=True, exist_ok=True)

    # Remember this parent directory for all future projects
    save_last_projects_dir(base_dir)

    # Write CMakeLists.txt
    avr_settings = ""
    if selected["platform"] == "AVR":
        avr_settings = (
            '# Microcontroller & programmer settings\n'
            'set(TARGET_CPU "attiny814")\n'
            'set(COMPORT    "com3")\n'
            'set(PROGRAMMER "serialupdi")\n\n'
            'set(F_CPU      "3333333UL")\n\n'
        )

    cmake_content = CMAKE_TEMPLATE.format(
        project_name=project_name,
        avr_settings=avr_settings,
        cmake_file=selected["cmake_file"]
    )
    (project_dir / "CMakeLists.txt").write_text(cmake_content, encoding="utf-8")

    # Write starter source file
    main_file = src_dir / f"main.{selected['ext']}"
    main_content = selected["template"].format(project_name=project_name)
    main_file.write_text(main_content, encoding="utf-8")

    # Register in projects_active.cmake
    register_in_active_cmake(project_dir, selected["platform"])

    print("\n=================================================================")
    print(f"  Project '{project_name}' created successfully!")
    print(f"  Location : {project_dir}")
    print(f"  Platform : {selected['platform']}")
    print("=================================================================")
    input("\nPress Enter to exit...")

if __name__ == "__main__":
    main()
