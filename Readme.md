# Unified Embedded & Desktop CMake Development Environment

A modular, zero-configuration CMake build system and automated Windows installer for **AVR microcontrollers** and **Windows Desktop/Console applications** (C, C++, wxWidgets, and Dear ImGui) in **Visual Studio Code**.

## Features

* **Multi-Target Architecture:** Seamlessly switch between 8-bit AVR microcontrollers (`avr-gcc` + `avrdude`) and 64-bit Windows applications (`MinGW-w64`) within a single VS Code workspace.
* **Out-of-Tree Project Support:** Keep your personal or student projects cleanly separated from the core build engine. Update the toolchains or CMake scripts at any time without touching your source code.
* **Automated Toolchain Installer & Updater:** Includes a Python installer (`env_installer.py`) that automatically fetches the latest releases of **MinGW-w64**, **AVR-GCC**, **avrdude**, and **Microchip ATtiny Device Family Packs** into standardized directories.
* **Built-in Project Generator:** Scaffold new Console, AVR, wxWidgets, or Dear ImGui projects in seconds using `create_project.py`.

---

## Directory Structure

After running the installer, your root installation folder will have the following clean layout:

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
├── env_installer.py          # Automated toolchain installer & updater
└── create_project.py         # External project scaffolding tool
```

---

## Quick Start Guide

### 1. Prerequisites
* **Windows 10 / 11 (64-bit)**
* **Visual Studio Code** with the **C/C++** (`ms-vscode.cpptools`) and **CMake Tools** (`ms-vscode.cmake-tools`) extensions installed.
* **Python 3.10+** *(not required if using the pre-built `DevEnv_Installer.exe` from the Releases page)*.
* *(Optional)* **wxWidgets 3.2+** installed in `C:\Program Files (x86)\wxWidgets` if you plan to build wxWidgets GUI applications.

### 2. Install the Environment
1. Clone this repository into your desired installation directory (e.g., `C:\DevEnv\`):
   ```cmd
   git clone https://github.com/nicoverduin/Embedded-Desktop-CMake-Env.git C:\DevEnv
   cd C:\DevEnv
   ```
2. Run the installer script (or the standalone `.exe`):
   ```cmd
   python env_installer.py
   ```
3. Choose **`[1] Fresh Install`** to download and configure all compilers, tools, and VS Code CMake Kits.

### 3. Create Your First Project
Run the project generator to create a new project outside the engine folder and automatically register it in `cmakefiles/projects_active.cmake`:
```cmd
python create_project.py
```
Follow the interactive prompts to choose between:
1. **Console Application (C)**
2. **AVR Microcontroller (C)**
3. **wxWidgets Desktop GUI (C++)**
4. **Dear ImGui OpenGL App (C++)**

### 4. Build & Flash in VS Code
1. Open the installation root folder (`C:\DevEnv`) in **VS Code**.
2. In the bottom status bar, click the active **CMake Kit** and select either:
   * **`Windows Desktop & Console (MinGW64)`** for Windows apps.
   * **`AVR Microcontrollers (avr-gcc)`** for AVR firmware.
3. Click the **Build Target** selector in the status bar and pick your project (or `FLASH_<ProjectName>` to upload firmware via `avrdude`).
4. Click **Build** (`F7`).

---

## Updating Toolchains

To update `MinGW-w64`, `avrdude`, or `ATtiny_DFP` to the latest upstream releases:
1. Run `python env_installer.py` (or the standalone installer).
2. Select **`[2] Update`**.
3. Your active project list (`cmakefiles/projects_active.cmake`) and external project folders will remain untouched.

---

## License

This project is open-source and licensed under the **MIT License**.
