# Unified Embedded & Desktop CMake Development Environment

A modular, zero-configuration CMake build system and automated Windows installer for **AVR microcontrollers** and **Windows Desktop/Console applications** (C, C++, wxWidgets, and Dear ImGui) in **Visual Studio Code**.

## Features

* **Multi-Target Architecture:** Seamlessly switch between 8-bit AVR microcontrollers (`avr-gcc` + `avrdude`) and 64-bit Windows applications (`MinGW-w64`) within a single VS Code workspace.
* **Out-of-Tree Project Support:** Keep your personal or student projects cleanly separated from the core build engine. Update toolchains or CMake scripts at any time without touching your source code.
* **One-Click Automated Installer & Updater:** Download `DevEnv_Installer.exe` from the Releases page to automatically fetch the latest **MinGW-w64**, **AVR-GCC**, **avrdude**, **Microchip ATtiny Device Family Packs**, and the latest CMake engine files.
* **Integrated VS Code Status Bar Controls:** Create new projects (**`+ New Project`**) or update your environment (**`↻ Update Env`**) directly from the bottom status bar in Visual Studio Code.

---

## Directory Structure

After running `DevEnv_Installer.exe`, your installation folder will have the following clean layout:

```text
<Install_Root>/
├── .vscode/                  # Auto-generated CMake Kits, Tasks & VS Code settings
├── ATtiny_DFP/               # Latest Microchip ATtiny Device Family Pack
├── avr-gcc/                  # AVR 8-bit GNU Toolchain
├── avrdude/                  # Latest avrdude flashing utility
├── cmakefiles/               # Generic CMake templates & projects_active.cmake
├── libraries/                # Shared libraries (e.g., Dear ImGui)
├── mingw64/                  # Latest 64-bit MinGW-w64 GCC/G++ compiler
├── CMakeLists.txt            # Root CMake entry point
├── DevEnv_Installer.exe      # Automated toolchain & engine installer/updater
└── Create_Project.exe        # External project scaffolding tool
```

---

## Quick Start Guide

### 1. Prerequisites
* **Windows 10 / 11 (64-bit)**
* **Visual Studio Code** with the following extensions installed (VS Code will automatically prompt you to install them when opening the workspace):
  * **C/C++** (`ms-vscode.cpptools`)
  * **CMake Tools** (`ms-vscode.cmake-tools`)
  * **Tasks** (`actboy168.tasks`) — *enables the one-click status bar buttons*
* *(Optional)* **wxWidgets 3.2+** installed in `C:\Program Files (x86)\wxWidgets` if you plan to build wxWidgets GUI applications.

### 2. Install the Environment
1. Create an empty installation directory on your drive (e.g., `C:\DevEnv\`).
2. Go to the **[Releases](https://github.com)** page of this repository and download **`DevEnv_Installer.exe`**.
3. Place `DevEnv_Installer.exe` inside `C:\DevEnv\` and double-click it.
4. Choose **`[1] Fresh Install`** to automatically download and configure all compilers, tools, CMake engine files, `Create_Project.exe`, and VS Code settings.

### 3. Create Your First Project
1. Open the installation folder (`C:\DevEnv`) in **Visual Studio Code**.
2. Click **`+ New Project`** in the bottom blue status bar (or double-click `Create_Project.exe` in the root folder).
3. Follow the interactive prompts to choose your project type and external folder location:
   1. **Console Application (C)**
   2. **AVR Microcontroller (C)**
   3. **wxWidgets Desktop GUI (C++)**
   4. **Dear ImGui OpenGL App (C++)**
4. The generator automatically creates your project folder (`src/`, `include/`, `CMakeLists.txt`) outside the engine root and registers it in `cmakefiles/projects_active.cmake`.

### 4. Build & Flash in VS Code
1. In the bottom status bar of VS Code, click the active **CMake Kit** and select either:
   * **`Windows Desktop & Console (MinGW64)`** for Windows apps.
   * **`AVR Microcontrollers (avr-gcc)`** for AVR firmware.
2. Click the **Build Target** selector in the status bar and pick your project (or `FLASH_<ProjectName>` to upload firmware via `avrdude`).
3. Click **Build** (`F7`).

---

## Updating Toolchains & CMake Files

To update `MinGW-w64`, `avrdude`, `ATtiny_DFP`, and the central CMake engine files to the latest versions:
1. Click **`↻ Update Env`** in the bottom status bar of VS Code (or run `DevEnv_Installer.exe` manually).
2. Select **`[2] Update`**.
3. Your active project list (`cmakefiles/projects_active.cmake`) and external project folders will remain completely untouched.

---

## License

This project is open-source and licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
