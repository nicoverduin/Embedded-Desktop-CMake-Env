# Embedded-Desktop-CMake-Env

A modular, centralized **CMake development environment** on Windows 10/11 for **Visual Studio Code**. This project enables you to develop, build, and flash both **Windows Desktop/Console applications** and **AVR microcontroller firmware** from a single, unified setup.

---

## ✨ Key Features

* **One Unified Environment:** Develop for Windows (MinGW64) and AVR microcontrollers within the exact same VS Code workspace.
* **Out-of-Tree Project Architecture:** Keep your project source files clean and decoupled from toolchains and CMake configurations via `cmakefiles/projects_active.cmake`.
* **Modern AVR Toolchain:** Uses **ZakKemble's** modern `avr-gcc` build (featuring built-in support for modern devices without needing separate `ATtiny_DFP` packs) alongside `avrdude`.
* **Desktop GUI & Graphics:** Out-of-the-box support for Windows Console, **Dear ImGui** (pre-bundled in `libraries/imgui`), and an optional, automated static build of **wxWidgets** directly from source.
* **Seamless VS Code Integration:** Pre-configured workspace settings, recommended extensions, auto-generated `.vscode/cmake-kits.json`, and convenient status bar shortcuts (`+ New Project` and `↻ Update Env`).

---

## 🏗️ Architecture & Folder Structure

The environment uses an *out-of-tree* design. Central toolchains, libraries, and CMake modules reside in the root directory, while your actual projects live outside the tree (in a separate directory of your choice) and are registered centrally.

```text
Embedded-Desktop-CMake-Env/
├── .vscode/
│   ├── cmake-kits.json          # Auto-generated CMake Kits
│   ├── extensions.json          # Recommended VS Code extensions
│   ├── settings.json            # Workspace & CMake configuration settings
│   └── tasks.json               # Status bar tasks (+ New Project, ↻ Update Env)
├── _build/                      # CMake build output directory
├── avr-gcc/                     # ZakKemble modern AVR-GCC toolchain
├── avrdude/                     # AVR programming utility
├── cmakefiles/
│   ├── generic_AVR.cmake        # Generic CMake template for AVR targets
│   ├── generic_console.cmake    # Generic CMake template for Windows Console apps
│   ├── generic_imGui.cmake      # Generic CMake template for Dear ImGui apps
│   ├── generic_wxWidgets.cmake  # Generic CMake template for wxWidgets apps
│   └── projects_active.cmake    # Registry of active out-of-tree project paths
├── libraries/
│   └── imgui/                   # Bundled Dear ImGui library
├── mingw64/                     # MinGW64 Windows compiler toolchain
├── Releases/
│   ├── env_installer.py         # Python source for DevEnv_Installer.exe
│   └── create_project.py        # Python source for Create_Project.exe
├── wxWidgets/                   # (Optional) Statically compiled wxWidgets library
├── CMakeLists.txt               # Root CMake entry point
├── Create_Project.exe           # Standalone project generator executable
└── DevEnv_Installer.exe         # Standalone environment installer executable
```

---

## 🚀 Installation & Setup

1. **Clone or download** this repository to a fixed location on your system (e.g., `C:\Dev\Embedded-Desktop-CMake-Env`).
2. Run **`DevEnv_Installer.exe`** from the root directory (or execute `python Releases/env_installer.py`).
3. Follow the installer prompts:
   * Downloads and configures **MinGW64**, **CMake**, **Ninja**, **ZakKemble avr-gcc**, and **avrdude** into the root directory.
   * **Optional:** Check the option to automatically download and statically build **wxWidgets** from source into `<root>/wxWidgets`.
   * Generates `.vscode/cmake-kits.json` and configures the VS Code status bar tasks.
4. Open the root folder in **Visual Studio Code** and click **Install All** when prompted to install the workspace's recommended extensions (defined in `.vscode/extensions.json`).

---

## 🛠️ Usage

### Creating a New Project
You can spin up a new project in two ways:
* Click **`+ New Project`** on the bottom VS Code status bar.
* Or manually launch **`Create_Project.exe`** from the root directory (or run `python Releases/create_project.py`).

Select your desired project template (**Windows Console**, **wxWidgets**, **Dear ImGui**, or **AVR Microcontroller**) and choose any target directory outside the root tree. The project will be scaffolded with the matching `generic_*.cmake` rules and automatically registered in `cmakefiles/projects_active.cmake`.

### Updating the Environment
Added a project manually or changed directory paths?
* Click **`↻ Update Env`** on the bottom VS Code status bar to immediately refresh your CMake configuration and kits.

### Building & Flashing in VS Code
1. Select the appropriate **CMake Kit** from the bottom status bar (e.g., *MinGW64* for desktop or *AVR-GCC* for microcontrollers).
2. Choose your **Build Target** (your project name, or a flash target like `flash_<project_name>` for AVR).
3. Press **F7** (or click **Build**) to compile or flash directly to your microcontroller via `avrdude`.

---

## 📋 Requirements

* **Operating System:** Windows 10 or Windows 11 (64-bit)
* **Editor:** Visual Studio Code (recommended extensions are handled via `.vscode/extensions.json`)
* **Optional (to run the `.py` source scripts directly):** Python 3.10+

---

## 📄 License

This project is open-source. See the `LICENSE` file in the repository for more details.
