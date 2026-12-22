#!/usr/bin/env python3
"""
@file       env_installer.py
@brief      Installer & updater for the Embedded & Desktop CMake Development Environment
@author     Nico Verduin
@version    2.3
@date       2026-12-22
@license    MIT
"""

import os
import sys
import stat
import json
import shutil
import pathlib
import logging
import subprocess
import urllib.request
import ssl
import re

# ==============================================================================
# CONFIGURATION
# ==============================================================================
HTTPS = "https://"

HOST_7ZIP      = ".".join(["www", "7-zip", "org"])
HOST_GITHUB    = ".".join(["github", "com"])
HOST_GH_API    = ".".join(["api", "github", "com"])
HOST_MCHP_WW1  = ".".join(["ww1", "microchip", "com"])
HOST_MCHP_PACK = ".".join(["packs", "download", "microchip", "com"])

ENGINE_REPO_URL = HTTPS + "/".join([HOST_GITHUB, "nicoverduin", "Embedded-Desktop-CMake-Env.git"])

FALLBACK_URLS = {
    "7ZIP":      HTTPS + "/".join([HOST_7ZIP, "a", "7z2606-x64.exe"]),
    "GIT":       HTTPS + "/".join([HOST_GITHUB, "git-for-windows", "git", "releases", "download", "v2.52.0.windows.1", "Git-2.52.0-64-bit.exe"]),
    "CMAKE":     HTTPS + "/".join([HOST_GITHUB, "Kitware", "CMake", "releases", "download", "v4.2.1", "cmake-4.2.1-windows-x86_64.msi"]),
    "AVR_GCC":   HTTPS + "/".join([HOST_MCHP_WW1, "downloads", "aemDocuments", "documents", "DEV", "ProductDocuments", "SoftwareTools", "avr8-gnu-toolchain-3.7.0.1796-win32.any.x86_64.zip"]),
    "AVRDUDE":   HTTPS + "/".join([HOST_GITHUB, "avrdudes", "avrdude", "releases", "download", "v8.1", "avrdude-v8.1-windows-x64.zip"]),
    "MINGW64":   HTTPS + "/".join([HOST_GITHUB, "niXman", "mingw-builds-binaries", "releases", "download", "14.2.0-rt_v12-rev2", "x86_64-14.2.0-release-win32-seh-msvcrt-rt_v12-rev2.7z"]),
    "ATTINY":    HTTPS + "/".join([HOST_MCHP_PACK, "Microchip.ATtiny_DFP.3.1.260.atpack"]),
    "WXWIDGETS": HTTPS + "/".join([HOST_GITHUB, "wxWidgets", "wxWidgets", "releases", "download", "v3.2.6", "wxWidgets-3.2.6.7z"])
}

KNOWN_PATHS = {
    "7ZIP":  [r"C:\Program Files\7-Zip\7z.exe", r"C:\Program Files (x86)\7-Zip\7z.exe"],
    "GIT":   [r"C:\Program Files\Git\cmd\git.exe", r"C:\Program Files (x86)\Git\cmd\git.exe"],
    "CMAKE": [r"C:\Program Files\CMake\bin\cmake.exe", r"C:\Program Files (x86)\CMake\bin\cmake.exe"]
}

# ==============================================================================
# LOGGING & ENVIRONMENT SETUP
# ==============================================================================
if getattr(sys, 'frozen', False):
    ROOT_DIR = pathlib.Path(sys.executable).resolve().parent
else:
    ROOT_DIR = pathlib.Path(__file__).resolve().parent

VERSIONS_FILE = ROOT_DIR / ".installed_versions.json"

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s [%(levelname)s] %(message)s',
    datefmt='%Y-%m-%d %H:%M:%S',
    handlers=[
        logging.FileHandler(ROOT_DIR / "Install.log", mode='w', encoding='utf-8'),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)
ssl._create_default_https_context = ssl._create_unverified_context

# ==============================================================================
# HELPER FUNCTIONS FOR FILES, VERSIONS & DOWNLOADS
# ==============================================================================
def remove_readonly(func, path, excinfo):
    """Clears the read-only attribute and retries deletion on Windows."""
    os.chmod(path, stat.S_IWRITE)
    func(path)

def get_installed_versions() -> dict:
    """Reads the local .installed_versions.json tracking file."""
    if VERSIONS_FILE.exists():
        try:
            return json.loads(VERSIONS_FILE.read_text(encoding='utf-8'))
        except Exception:
            pass
    return {}

def save_installed_version(target_folder_name: str, archive_name: str):
    """Saves the installed archive filename for future update checks."""
    versions = get_installed_versions()
    versions[target_folder_name] = archive_name
    VERSIONS_FILE.write_text(json.dumps(versions, indent=2), encoding='utf-8')
def get_latest_github_asset(repo: str, regex_pattern: str, fallback_key: str) -> str:
    """Queries the GitHub Releases API to find the latest asset URL matching regex_pattern."""
    api_url = HTTPS + "/".join([HOST_GH_API, "repos", repo, "releases", "latest"])
    try:
        req = urllib.request.Request(api_url, headers={'User-Agent': 'DevEnv-Installer/2.3'})
        with urllib.request.urlopen(req, timeout=10) as response:
            data = json.loads(response.read().decode('utf-8'))
            for asset in data.get("assets", []):
                name = asset.get("name", "")
                if re.search(regex_pattern, name, re.IGNORECASE):
                    logger.info(f"Found latest GitHub release for {repo}: {name}")
                    return asset["browser_download_url"]
    except Exception as e:
        logger.warning(f"GitHub API lookup failed for {repo} ({e}); using fallback URL.")
    return FALLBACK_URLS[fallback_key]

def get_latest_attiny_pack() -> str:
    """Scrapes the Microchip packs repository index for the latest ATtiny_DFP .atpack using curl."""
    index_url = HTTPS + HOST_MCHP_PACK + "/"
    try:
        curl_exe = shutil.which("curl.exe") or r"C:\Windows\System32\curl.exe"
        res = subprocess.run(
            [curl_exe, "-fsSL", "-A", "Mozilla/5.0", index_url],
            capture_output=True, text=True, timeout=15
        )
        if res.returncode == 0:
            matches = re.findall(r'Microchip\.ATtiny_DFP\.(\d+\.\d+\.\d+)\.atpack', res.stdout)
            if matches:
                latest_ver = sorted(set(matches), key=lambda s: list(map(int, s.split('.'))))[-1]
                filename = f"Microchip.ATtiny_DFP.{latest_ver}.atpack"
                logger.info(f"Found latest Microchip ATtiny DFP: {filename}")
                return index_url + filename
    except Exception as e:
        logger.warning(f"Microchip pack lookup failed ({e}); using fallback URL.")
    return FALLBACK_URLS["ATTINY"]

def download_file(url: str, dest_path: pathlib.Path) -> bool:
    """Downloads a file from url to dest_path, falling back to Windows curl.exe if needed."""
    logger.info(f"Downloading: {url}")
    headers = {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
        'Accept': '*/*'
    }
    try:
        req = urllib.request.Request(url, headers=headers)
        with urllib.request.urlopen(req, timeout=60) as response, open(dest_path, 'wb') as out_file:
            shutil.copyfileobj(response, out_file)
    except Exception as e:
        logger.warning(f"urllib download failed ({e}); retrying with Windows curl.exe...")
        curl_exe = shutil.which("curl.exe") or r"C:\Windows\System32\curl.exe"
        res = subprocess.run([curl_exe, "-fSL", "--retry", "3", "-A", headers['User-Agent'], url, "-o", str(dest_path)])
        if res.returncode != 0 or not dest_path.exists():
            logger.error(f"Download failed for {url}")
            return False

    size_mb = dest_path.stat().st_size / (1024 * 1024)
    if size_mb < 0.05:
        logger.error(f"Downloaded file {dest_path.name} is too small ({size_mb:.2f} MB), likely an error page.")
        dest_path.unlink(missing_ok=True)
        return False

    logger.info(f"Saved: {dest_path.name} ({size_mb:.1f} MB)")
    return True

def find_executable(exe_name: str, key: str) -> str:
    """Locates an executable in system PATH first, then checks known default directories."""
    found = shutil.which(exe_name)
    if found:
        return found
    for path in KNOWN_PATHS.get(key, []):
        if os.path.exists(path):
            return path
    return ""

# ==============================================================================
# STEP 1: PREREQUISITES (7-ZIP, GIT, CMAKE)
# ==============================================================================
def ensure_prerequisites() -> str:
    """Ensures 7-Zip, Git, and CMake are installed on the host machine."""
    logger.info("=== STEP 1: Checking prerequisites (7-Zip, Git, CMake) ===")

    z7_path = find_executable("7z.exe", "7ZIP")
    if not z7_path:
        logger.info("7-Zip not found. Downloading and installing silently...")
        installer = ROOT_DIR / "7z_installer.exe"
        if download_file(FALLBACK_URLS["7ZIP"], installer):
            subprocess.run([str(installer), "/S", r"/D=C:\Program Files\7-Zip"], check=True)
            installer.unlink(missing_ok=True)
            z7_path = find_executable("7z.exe", "7ZIP")

    git_path = find_executable("git.exe", "GIT")
    if not git_path:
        logger.info("Git not found. Downloading and installing silently...")
        git_url = get_latest_github_asset("git-for-windows/git", r"Git-.*-64-bit\.exe$", "GIT")
        installer = ROOT_DIR / "git_installer.exe"
        if download_file(git_url, installer):
            subprocess.run([str(installer), "/VERYSILENT", "/NORESTART"], check=True)
            installer.unlink(missing_ok=True)
            git_path = find_executable("git.exe", "GIT")

    cmake_path = find_executable("cmake.exe", "CMAKE")
    if not cmake_path:
        logger.info("CMake not found. Downloading and installing silently...")
        cmake_url = get_latest_github_asset("Kitware/CMake", r"cmake-.*-windows-x86_64\.msi$", "CMAKE")
        installer = ROOT_DIR / "cmake_installer.msi"
        if download_file(cmake_url, installer):
            subprocess.run(
                ["msiexec", "/i", str(installer), "ADD_CMAKE_TO_PATH=System", "/qn", "/norestart"],
                check=True
            )
            installer.unlink(missing_ok=True)
            cmake_path = find_executable("cmake.exe", "CMAKE")

    if not all([z7_path, git_path, cmake_path]):
        logger.error("One or more prerequisites failed to install. Aborting.")
        sys.exit(1)

    logger.info(f"7-Zip : {z7_path}")
    logger.info(f"Git   : {git_path}")
    logger.info(f"CMake : {cmake_path}")
    return z7_path
# ==============================================================================
# STEP 2: TOOLCHAINS, TOOLS & DEVICE PACKS
# ==============================================================================
def install_toolchain(z7_path: str, url: str, target_folder_name: str, force_update: bool):
    """
    Downloads an archive and extracts it into a generic folder name (without version numbers).
    Skips re-downloading in update mode if the latest archive version is already installed.
    """
    target_dir = ROOT_DIR / target_folder_name
    archive_name = url.split("/")[-1]
    if archive_name.endswith(".atpack"):
        archive_name += ".zip"

    installed_versions = get_installed_versions()
    current_version = installed_versions.get(target_folder_name, "")

    if target_dir.exists():
        if not force_update:
            logger.info(f"Directory '{target_folder_name}' already exists. Skipping (select Update to overwrite).")
            if not current_version:
                save_installed_version(target_folder_name, archive_name)
            return

        if current_version == archive_name:
            logger.info(f"'{target_folder_name}' is already at the latest version ({archive_name}). Skipping.")
            return

        logger.info(f"New version found for '{target_folder_name}' ({archive_name}). Removing old directory...")
        try:
            shutil.rmtree(target_dir, onerror=remove_readonly)
        except PermissionError:
            logger.error(f"Cannot remove '{target_folder_name}' because a file is locked (e.g. by VS Code IntelliSense).")
            logger.error("Close VS Code and run DevEnv_Installer.exe directly from Windows Explorer to update toolchains.")
            input("\nPress Enter to exit...")
            sys.exit(1)

    archive_path = ROOT_DIR / archive_name
    if not download_file(url, archive_path):
        return

    temp_extract_dir = ROOT_DIR / f"_temp_{target_folder_name}"
    if temp_extract_dir.exists():
        shutil.rmtree(temp_extract_dir, onerror=remove_readonly)

    logger.info(f"Extracting {archive_name} into '{target_folder_name}'...")
    z7_cmd = [z7_path, "x", str(archive_path), f"-o{temp_extract_dir}", "-y"]
    if target_folder_name == "ATtiny_DFP":
        z7_cmd.insert(2, "-tzip")

    result = subprocess.run(z7_cmd, capture_output=True, text=True)
    if result.returncode != 0:
        logger.error(f"7-Zip failed to extract {archive_name}: {result.stderr or result.stdout}")
        archive_path.unlink(missing_ok=True)
        return

    # Hoist contents if the archive contains a single top-level directory
    extracted_items = list(temp_extract_dir.iterdir())
    if len(extracted_items) == 1 and extracted_items[0].is_dir():
        shutil.move(str(extracted_items[0]), str(target_dir))
    else:
        shutil.move(str(temp_extract_dir), str(target_dir))

    if temp_extract_dir.exists():
        shutil.rmtree(temp_extract_dir, onerror=remove_readonly)

    archive_path.unlink(missing_ok=True)
    save_installed_version(target_folder_name, archive_name)
    logger.info(f"Successfully installed '{target_folder_name}' ({archive_name}).")
# ==============================================================================
# STEP 2B: OPTIONAL WXWIDGETS BUILD FROM SOURCE (STATIC RELEASE)
# ==============================================================================
def install_wxwidgets_from_source(z7_path: str, cmake_path: str, force_update: bool):
    """Downloads the latest wxWidgets source release from GitHub and builds it statically."""
    target_dir = ROOT_DIR / "wxWidgets"
    gcc_path = ROOT_DIR / "mingw64" / "bin" / "gcc.exe"
    gxx_path = ROOT_DIR / "mingw64" / "bin" / "g++.exe"

    wx_url = get_latest_github_asset(
        "wxWidgets/wxWidgets",
        r"wxWidgets-3\.\d+\.\d+\.(7z|zip)$",
        "WXWIDGETS"
    )
    archive_name = wx_url.split("/")[-1]
    installed_versions = get_installed_versions()
    current_version = installed_versions.get("wxWidgets", "")

    if target_dir.exists():
        if not force_update:
            logger.info("Directory 'wxWidgets' already exists. Skipping (select Update to rebuild).")
            if not current_version:
                save_installed_version("wxWidgets", archive_name)
            return
        if current_version == archive_name:
            logger.info(f"'wxWidgets' is already at the latest version ({archive_name}). Skipping.")
            return
        logger.info(f"New version found for 'wxWidgets' ({archive_name}). Removing old directory...")
        shutil.rmtree(target_dir, onerror=remove_readonly)

    archive_path = ROOT_DIR / archive_name
    if not download_file(wx_url, archive_path):
        return

    temp_src_dir = ROOT_DIR / "_temp_wx_src"
    temp_build_dir = ROOT_DIR / "_temp_wx_build"
    for d in (temp_src_dir, temp_build_dir):
        if d.exists():
            shutil.rmtree(d, onerror=remove_readonly)

    logger.info(f"Extracting {archive_name} (this may take a moment)...")
    subprocess.run(
        [z7_path, "x", str(archive_path), f"-o{temp_src_dir}", "-y"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.STDOUT,
        check=True
    )

    extracted_items = list(temp_src_dir.iterdir())
    src_root = extracted_items[0] if (len(extracted_items) == 1 and extracted_items[0].is_dir()) else temp_src_dir

    build_env = os.environ.copy()
    build_env["PATH"] = str(ROOT_DIR / "mingw64" / "bin") + os.pathsep + build_env.get("PATH", "")

    logger.info("Configuring wxWidgets with CMake (Static Monolithic Release)...")
    cmake_config_cmd = [
        cmake_path,
        "-S", str(src_root),
        "-B", str(temp_build_dir),
        "-G", "MinGW Makefiles",
        f"-DCMAKE_C_COMPILER={gcc_path.as_posix()}",
        f"-DCMAKE_CXX_COMPILER={gxx_path.as_posix()}",
        f"-DCMAKE_INSTALL_PREFIX={target_dir.as_posix()}",
        "-DCMAKE_BUILD_TYPE=Release",
        "-DwxBUILD_SHARED=OFF",
        "-DwxBUILD_MONOLITHIC=ON",
        "-DwxBUILD_TESTS=OFF",
        "-DwxBUILD_SAMPLES=OFF",
        "-DwxBUILD_DEMOS=OFF"
    ]
    subprocess.run(cmake_config_cmd, env=build_env, check=True)

    cpu_count = str(os.cpu_count() or 4)
    logger.info(f"Compiling & installing wxWidgets using {cpu_count} threads (takes ~3-5 minutes)...")
    subprocess.run(
        [cmake_path, "--build", str(temp_build_dir), "--target", "install", "-j", cpu_count],
        env=build_env,
        check=True
    )

    logger.info("Cleaning up temporary wxWidgets build files...")
    shutil.rmtree(temp_src_dir, onerror=remove_readonly)
    shutil.rmtree(temp_build_dir, onerror=remove_readonly)
    archive_path.unlink(missing_ok=True)

    save_installed_version("wxWidgets", archive_name)
    logger.info("Successfully built and installed 'wxWidgets'!")

# ==============================================================================
# STEP 3: CENTRAL CMAKE ENGINE & VS CODE CONFIGURATION
# ==============================================================================
def setup_engine_and_vscode(z7_path: str, force_update: bool):
    """Downloads/updates the CMake engine repository via ZIP and configures VS Code."""
    logger.info("=== STEP 3: Configuring CMake Engine & VS Code ===")

    # 1. Preserve user's active projects list if it already exists
    active_projects_file = ROOT_DIR / "cmakefiles" / "projects_active.cmake"
    backup_active = None
    if active_projects_file.exists():
        backup_active = active_projects_file.read_text(encoding='utf-8')

    # 2. Download & extract latest CMake engine files from GitHub main branch ZIP
    cmake_dir = ROOT_DIR / "cmakefiles"
    if not cmake_dir.exists() or force_update:
        zip_url = ENGINE_REPO_URL.removesuffix(".git") + "/archive/refs/heads/main.zip"
        zip_path = ROOT_DIR / "_engine_update.zip"
        temp_repo_dir = ROOT_DIR / "_temp_engine"

        if download_file(zip_url, zip_path):
            if temp_repo_dir.exists():
                shutil.rmtree(temp_repo_dir, onerror=remove_readonly)

            logger.info("Extracting latest CMake engine files...")
            subprocess.run(
                [z7_path, "x", str(zip_path), f"-o{temp_repo_dir}", "-y"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.STDOUT,
                check=True
            )

            extracted_roots = list(temp_repo_dir.iterdir())
            source_root = extracted_roots[0] if (len(extracted_roots) == 1 and extracted_roots[0].is_dir()) else temp_repo_dir

            # Copy updated engine folders & files into ROOT_DIR (skipping .git, Releases, and running installer)
            skip_items = {".git", ".github", "Releases", "DevEnv_Installer.exe", "push_update.bat", "build-exes.bat", "pushupdate.bat"}
            for item in source_root.iterdir():
                if item.name in skip_items:
                    continue
                dest = ROOT_DIR / item.name
                if dest.exists():
                    if dest.is_dir():
                        shutil.rmtree(dest, onerror=remove_readonly)
                    else:
                        dest.unlink()
                shutil.move(str(item), str(dest))

            shutil.rmtree(temp_repo_dir, onerror=remove_readonly)
            zip_path.unlink(missing_ok=True)
            logger.info("Successfully updated CMake engine files from GitHub.")
    else:
        logger.info("CMake engine files already present. Skipping (select Update to refresh).")

    # 3. Restore projects_active.cmake so user projects remain intact
    if backup_active is not None:
        active_projects_file.parent.mkdir(parents=True, exist_ok=True)
        active_projects_file.write_text(backup_active, encoding='utf-8')
        logger.info("Restored user's existing 'projects_active.cmake'.")

    # 4. Generate workspace-local .vscode/cmake-kits.json
    vscode_dir = ROOT_DIR / ".vscode"
    vscode_dir.mkdir(exist_ok=True)

    kits_data = [
        {
            "name": "Windows Desktop & Console (MinGW64)",
            "compilers": {
                "C": "${workspaceFolder}/mingw64/bin/gcc.exe",
                "CXX": "${workspaceFolder}/mingw64/bin/g++.exe"
            },
            "cmakeSettings": {
                "ACTIEF_PLATFORM": "CONSOLE"
            },
            "isTrusted": True,
            "preferredGenerator": {
                "name": "MinGW Makefiles"
            }
        },
        {
            "name": "AVR Microcontrollers (avr-gcc)",
            "compilers": {
                "C": "${workspaceFolder}/avr-gcc/bin/avr-gcc.exe",
                "CXX": "${workspaceFolder}/avr-gcc/bin/avr-g++.exe"
            },
            "environmentVariables": {
                "PATH": "${workspaceFolder}\\mingw64\\bin;${workspaceFolder}\\avr-gcc\\bin;${env:PATH}"
            },
            "cmakeSettings": {
                "ACTIEF_PLATFORM": "AVR"
            },
            "isTrusted": True,
            "preferredGenerator": {
                "name": "MinGW Makefiles"
            }
        }
    ]

    kits_file = vscode_dir / "cmake-kits.json"
    kits_file.write_text(json.dumps(kits_data, indent=2), encoding='utf-8')
    logger.info(f"Generated VS Code CMake Kits: {kits_file}")

    # 5. Update .vscode/settings.json (Command Prompt + Status Bar Task buttons)
    settings_file = vscode_dir / "settings.json"
    settings_data = {}
    if settings_file.exists():
        try:
            settings_data = json.loads(settings_file.read_text(encoding='utf-8'))
        except Exception:
            pass

    settings_data["terminal.integrated.defaultProfile.windows"] = "Command Prompt"
    settings_data["cmake.buildDirectory"] = "${workspaceFolder}/_build"
    settings_data["tasks.statusbar.default.hide"] = False
    settings_file.write_text(json.dumps(settings_data, indent=2), encoding='utf-8')
    logger.info(f"Updated VS Code settings: {settings_file}")

    # 6. Generate .vscode/tasks.json with Status Bar buttons
    tasks_data = {
        "version": "2.0.0",
        "tasks": [
            {
                "label": "Create New Project",
                "type": "shell",
                "command": "${workspaceFolder}/Create_Project.exe",
                "options": {
                    "cwd": "${workspaceFolder}"
                },
                "presentation": {
                    "echo": True,
                    "reveal": "always",
                    "focus": True,
                    "panel": "new"
                },
                "optionsStatusBar": {
                    "label": "$(add) New Project",
                    "tooltip": "Create a new external C/C++/AVR project"
                },
                "problemMatcher": []
            },
            {
                "label": "Update DevEnv",
                "type": "shell",
                "command": "${workspaceFolder}/DevEnv_Installer.exe",
                "options": {
                    "cwd": "${workspaceFolder}"
                },
                "presentation": {
                    "echo": True,
                    "reveal": "always",
                    "focus": True,
                    "panel": "new"
                },
                "optionsStatusBar": {
                    "label": "$(sync) Update Env",
                    "tooltip": "Update compilers, packs, and CMake engine files"
                },
                "problemMatcher": []
            }
        ]
    }
    tasks_file = vscode_dir / "tasks.json"
    tasks_file.write_text(json.dumps(tasks_data, indent=2), encoding='utf-8')
    logger.info(f"Generated VS Code Status Bar Tasks: {tasks_file}")

    # 7. Recommend required & helpful extensions in .vscode/extensions.json
    extensions_data = {
        "recommendations": [
            "ms-vscode.cpptools",
            "ms-vscode.cmake-tools",
            "actboy168.tasks"
        ]
    }
    extensions_file = vscode_dir / "extensions.json"
    extensions_file.write_text(json.dumps(extensions_data, indent=2), encoding='utf-8')
    logger.info(f"Generated VS Code extension recommendations: {extensions_file}")

# ==============================================================================
# MAIN ENTRY POINT
# ==============================================================================
def main():
    print("=================================================================")
    print("  Development Environment Installer & Updater (Windows x64)      ")
    print(f"  Target Directory: {ROOT_DIR}")
    print("=================================================================")
    print("Select an option:")
    print("  [1] Fresh Install (skips toolchains that are already installed)")
    print("  [2] Update        (updates toolchains & CMake engine files)")
    print("  [Q] Quit")

    choice = input("\nEnter choice (1/2/Q): ").strip().upper()
    if choice == 'Q' or choice not in ('1', '2'):
        print("Installation aborted.")
        return

    force_update = (choice == '2')

    # Ask upfront whether wxWidgets should be installed/checked
    install_wx = False
    if (ROOT_DIR / "wxWidgets").exists():
        install_wx = force_update
    else:
        wx_choice = input("Do you also want to download and compile wxWidgets (~3-5 min)? [y/N]: ").strip().upper()
        install_wx = (wx_choice == 'Y')

    # Step 1: Check/install 7-Zip, Git, and CMake
    z7_path = ensure_prerequisites()

    # Step 2: Download & extract toolchains into generic directories
    logger.info("=== STEP 2: Installing Compilers, avrdude & Device Packs ===")

    mingw_url = get_latest_github_asset(
        "niXman/mingw-builds-binaries",
        r"x86_64-.*-release-win32-seh-msvcrt-.*\.7z$",
        "MINGW64"
    )
    install_toolchain(z7_path, mingw_url, "mingw64", force_update)

    install_toolchain(z7_path, FALLBACK_URLS["AVR_GCC"], "avr-gcc", force_update)

    avrdude_url = get_latest_github_asset(
        "avrdudes/avrdude",
        r"avrdude-v.*-windows-x64\.zip$",
        "AVRDUDE"
    )
    install_toolchain(z7_path, avrdude_url, "avrdude", force_update)

    attiny_url = get_latest_attiny_pack()
    install_toolchain(z7_path, attiny_url, "ATtiny_DFP", force_update)

    # Step 2B: Optional wxWidgets build
    if install_wx:
        install_wxwidgets_from_source(z7_path, find_executable("cmake.exe", "CMAKE"), force_update)

    # Step 3: Configure CMake engine & VS Code
    setup_engine_and_vscode(z7_path, force_update)

    logger.info("=================================================================")
    logger.info("  INSTALLATION & CONFIGURATION COMPLETED SUCCESSFULLY!")
    logger.info("=================================================================")
    input("\nPress Enter to exit...")

if __name__ == "__main__":
    main()
