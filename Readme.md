# Unified Embedded & Desktop CMake Development Environment

A modular, zero-configuration CMake build system and automated Windows installer for **AVR microcontrollers** and **Windows Desktop/Console applications** (C, C++, wxWidgets, and Dear ImGui) in **Visual Studio Code**.

## Features

* **Multi-Target Architecture:** Seamlessly switch between 8-bit AVR microcontrollers (`avr-gcc` + `avrdude`) and 64-bit Windows applications (`MinGW-w64`) within a single VS Code workspace.
* **Out-of-Tree Project Support:** Keep your personal or student projects cleanly separated from the core build engine. Update toolchains or CMake scripts at any time without touching your source code.
* **One-Click Automated Installer & Updater:** Download `DevEnv_Installer.exe` from the Releases page to automatically fetch the latest **MinGW-w64**, **AVR-GCC**, **avrdude**, **Microchip ATtiny Device Family Packs**, and the latest CMake engine files.
* **Built-in Project Generator:** Scaffold new Console, AVR, wxWidgets, or Dear ImGui projects in seconds using `Create_Project.exe`.

---

## Directory Structure

After running `DevEnv_Installer.exe`, your installation folder will have the following clean layout:

```text
<Install_Root>/
├── .vscode/                  # Auto-generated CMake Kits & VS Code settings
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
* **Visual Studio Code** with the **C/C++** (`ms-vscode.cpptools`) and **CMake Tools** (`ms-vscode.cmake-tools`) extensions installed.
* *(Optional)* **wxWidgets 3.2+** installed in `C:\Program Files (x86)\wxWidgets` if you plan to build wxWidgets GUI applications.

### 2. Install the Environment
1. Create an empty installation directory on your drive (e.g., `C:\DevEnv\`).
2. Go to the **[Releases](https://github.com)** page of this repository and download **`DevEnv_Installer.exe`** and **`Create_Project.exe`** into `C:\DevEnv\`.
3. Double-click **`DevEnv_Installer.exe`**.
4. Choose **`[1] Fresh Install`** to automatically download and configure all compilers, tools, CMake engine files, and VS Code CMake Kits.

### 3. Create Your First Project
1. Double-click **`Create_Project.exe`** inside `C:\DevEnv\`.
2. Follow the interactive prompts to choose your project type and external folder location:
   1. **Console Application (C)**
   2. **AVR Microcontroller (C)**
   3. **wxWidgets Desktop GUI (C++)**
   4. **Dear ImGui OpenGL App (C++)**
3. The generator automatically creates your project folder (`src/`, `include/`, `CMakeLists.txt`) outside the engine root and registers it in `cmakefiles/projects_active.cmake`.

### 4. Build & Flash in VS Code
1. Open the installation root folder (`C:\DevEnv`) in **VS Code**.
2. In the bottom status bar, click the active **CMake Kit** and select either:
   * **`Windows Desktop & Console (MinGW64)`** for Windows apps.
   * **`AVR Microcontrollers (avr-gcc)`** for AVR firmware.
3. Click the **Build Target** selector in the status bar and pick your project (or `FLASH_<ProjectName>` to upload firmware via `avrdude`).
4. Click **Build** (`F7`).

---

## Updating Toolchains & CMake Files

To update `MinGW-w64`, `avrdude`, `ATtiny_DFP`, and the central CMake engine files to the latest versions:
1. Run **`DevEnv_Installer.exe`** inside your installation directory.
2. Select **`[2] Update`**.
3. Your active project list (`cmakefiles/projects_active.cmake`) and external project folders will remain completely untouched.

---

## License

This project is open-source and licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
