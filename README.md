## :large_orange_diamond: **This is a fork**
Fork of https://gitlab.com/Mr_Goldberg/goldberg_emulator

### Feel free to make a PR.

---

:red_circle:

**This fork is not a takeover, not a resurrection of the original project, and not a replacement.**
**This is just a fork, don't take it seriously.**
**You are highly encouraged to fork/clone it and do whatever you want with it.**

:red_circle:

---

## **Compatibility**
This fork is incompatible with the original repo, lots of things has changed and might be even broken.
If something doesn't work, feel free to create a pull request with the appropriate fix, otherwise ignore this fork and use the original emu.

---

## **Credits**
Thanks to everyone contributing to this project in any way possible, we try to keep the [CHANGELOG.md](./CHANGELOG.md) updated with all the changes and their authors.

This project depends on many third-party libraries and tools, credits to them for their amazing work, you can find their listing here in [CREDITS.md](./CREDITS.md).

---

# How to use the emu
* **Always generate the interfaces file using the `generate_interfaces` tool.**
* **If things don't work, try the `ColdClientLoader` setup.**

You can find helper guides, scripts, and tools here:

**(These guides, scripts, and tools are maintained by their authors.)**

* **[gbe_fork_tools](https://github.com/Detanup01/gbe_fork_tools)**
* **[gen.emu.sharp](https://github.com/otavepto/gen.emu.sharp)**
* **[gse_fork_tools](https://github.com/alex47exe/gse_fork_tools)**
* **[Semuexec](https://gitlab.com/detiam/Semuexec)**
* **[Steam Emu Utility](https://github.com/turusudiro/SteamEmuUtility)**
* **[How to use Goldberg Emulator](https://rentry.co/goldberg_emulator)**
* **[GSE-Generator](https://github.com/brunolee-GIT/GSE-Generator)**
* **If you created a generator tool create a Feature PR**

You can also find instructions here in [README.release.md](./post_build/README.release.md)

---
---

<br/>

# **Compiling**
## One time setup
### **Cloning the repo**

 Clone the repo and its submodules **recursively**
 ```shell
 git clone --recurse-submodules -j8 https://github.com/Detanup01/gbe_fork.git
 ```
 The switch `-j8` is optional, it allows Git to fetch up to 8 submodules

 It is adviseable to always checkout submodules every now and then, to make sure they're up to date
 ```shell
 git submodule update --init --recursive --remote
 ```

### For Windows:
* You need Windows 10 or 8.1 + WDK
* Using Visual Studio, install `Visual Studio 2022 Community`: https://visualstudio.microsoft.com/vs/community/
   * Select the Workload `Desktop development with C++`
   * In the `Individual componenets` scroll to the buttom and select the **latest** version of `Windows XX SDK (XX.X...)`
      For example `Windows 11 SDK (10.0.22621.0)`
* Using `MSYS2` **this is currently experimental and will not work due to ABI differences**: https://www.msys2.org/
  <details>
    <summary>steps</summary>

    * To build 64-bit binaries use either the [environment](https://www.msys2.org/docs/environments/) `UCRT64` or `MINGW64` then install the GCC toolchain
      `UCRT64`
      ```shell
      pacman -S mingw-w64-ucrt-x86_64-gcc
      ```
      `MINGW64`
      ```shell
      pacman -S mingw-w64-i686-gcc
      ```
    * To build 32-bit binaries use the environment `MINGW32` then install the GCC toolchain
      ```shell
      pacman -S mingw-w64-i686-gcc
      ```

  </details>
* Python 3.10 or above: https://www.python.org/downloads/windows/
   After installation, make sure it works
   ```batch
   python --version
   ```
* *(Optional)* Install a GUI for Git like [GitHub Desktop](https://desktop.github.com/), or [Sourcetree](https://www.sourcetreeapp.com/)

### For Linux:

* Ubuntu 22.04 LTS: https://ubuntu.com/download/desktop
* Ubuntu required packages:
  ```shell
  sudo apt update -y
  sudo apt install -y coreutils # echo, printf, etc...
  sudo apt install -y build-essential
  sudo apt install -y gcc-multilib # needed for 32-bit builds
  sudo apt install -y g++-multilib
  sudo apt install -y libglx-dev # needed for overlay build (header files   such as GL/glx.h)
  sudo apt install -y libgl-dev # needed for overlay build (header files   such as GL/gl.h)
  ```
  *(Optional)* Additional packages
  ```shell
  sudo apt install -y clang # clang compiler
  sudo apt install -y binutils # contains the tool 'readelf' mainly, and   other usefull binary stuff
  ```
* Python 3.10 or above
   ```shell
   sudo apt update -y
   sudo apt install -y software-properties-common
   sudo add-apt-repository ppa:deadsnakes/ppa -y
   sudo apt update -y
   sudo apt install -y "python3.12"
   sudo apt install -y "python3.12-dev"
   sudo apt install -y "python3.12-venv"
   sudo apt install -y python3-dev

   # make sure it works
   python3.12 --version
   ```

### **Building with CMake**

The project uses CMake for all first-party build steps. The old premake/gmake
workflow has been removed.

You need:
* CMake 3.24 or newer
* A C/C++17 compiler (MSVC 2022, GCC, or Clang)
* Ninja (recommended on Linux) or a platform generator such as Visual Studio

The included presets build the bundled dependencies as part of the normal
build. They are extracted into `build/deps/<os>` and installed into
`build/deps/<os>/<dependency>/install<arch>`.

<br/>

#### On Linux:

```shell
./build_linux.sh
```

This configures and builds the `linux-x64-release` preset. Other presets are
available:

```shell
./build_linux.sh --preset linux-x64-debug
./build_linux.sh --preset linux-x86-release
./build_linux.sh --preset linux-arm64-release
./build_linux.sh --list
```

You can also use CMake directly:

```shell
cmake --preset linux-x64-release
cmake --build --preset linux-x64-release --target gbe_deps --parallel
cmake --build --preset linux-x64-release --parallel
```

Build one target only:

```shell
cmake --build --preset linux-x64-release --target gbe_deps
cmake --build --preset linux-x64-release --target api_regular
```

The dependency target must be built before a target that links dependency
archives. This is done automatically by `build_linux.sh`.

Rebuild dependencies without rebuilding the emulator:

```shell
cmake --build --preset linux-x64-release --target gbe_deps
```

If the dependencies already exist and you do not want CMake to manage them, pass
`--no-deps` to `build_linux.sh` or configure with `-DGBE_BUILD_DEPS=OFF`.

Build artifacts are written to `build/linux/<debug|release>/...`, for example:

```text
build/linux/release/regular/x64/libsteam_api.so
build/linux/release/experimental/x64/libsteam_api.so
build/linux/release/regular/x64/steamclient.so
build/linux/release/tools/generate_interfaces/generate_interfaces_x64
```

#### On Windows:

Open CMD in the repo folder and run:

```batch
build_win.bat
```

This builds `windows-x64-release` with Visual Studio 2022. Other presets:

```batch
build_win.bat --preset windows-x64-debug
build_win.bat --preset windows-x86-release
build_win.bat --preset windows-arm64-release
build_win.bat --list
```

Or use CMake directly:

```batch
cmake --preset windows-x64-release
cmake --build --preset windows-x64-release --target gbe_deps --parallel
cmake --build --preset windows-x64-release --parallel
```

Build artifacts are written to `build/win/<debug|release>/...`, matching the
layout used by the packaging scripts.

#### Cross-compiling Windows from Linux

The MinGW presets build a Windows target from a Linux host:

```shell
cmake --preset linux-to-windows-x64
cmake --build --preset linux-to-windows-x64 --target gbe_deps --parallel
cmake --build --preset linux-to-windows-x64 --parallel
```

or use the wrapper:

```shell
./build_linux.sh --preset linux-to-windows-x64
```

Requirements:

* `mingw-w64` for the target architecture
* A host `protoc` from the Linux dependency tree
* The host dependencies built first:

```shell
cmake --preset linux-x64-release -DGBE_BUILD_DEPS=ON
cmake --build --preset linux-x64-release --target gbe_deps --parallel
```

The cross presets use separate dependency and output trees:

```text
build/deps/win-mingw-x64/
build/win-mingw/x64/
```

They currently build `api_regular` only and disable voice, gamepad, overlay, and
SDL. Use the individual options below if you want to experiment with more
components. The cross toolchain files are in `cmake/toolchains/`.

#### Build options

Useful CMake options:

* `GBE_BUILD_DEPS=ON|OFF`: build the bundled third-party dependencies
* `GBE_BUILD_EXPERIMENTAL=ON|OFF`: build `api_experimental` and `steamclient_experimental`
* `GBE_BUILD_TESTS=ON|OFF`: build test programs
* `GBE_BUILD_TOOLS=ON|OFF`: build helper tools
* `GBE_WITH_SDL=ON|OFF`: link the bundled SDL3 dependency
* `GBE_WITH_VOICE=ON|OFF`: build voice chat and its Opus/PortAudio dependencies
* `GBE_WITH_GAMEPAD=ON|OFF`: build the Linux gamepad backend and controller support
* `GBE_WITH_OVERLAY=ON|OFF`: build overlay sources, the overlay renderer, and overlay dependencies
* `GBE_LIBUNWIND=ON|OFF`: build and link the bundled libunwind dependency (requires Meson on Linux)
* `GBE_BUILD_TARGET_PROTOC=ON|OFF`: build `protoc` for the target (disable when cross-compiling with a host protoc)
* `GBE_WIN_RESOURCES=ON|OFF`: embed Windows resource files
* `GBE_WIN_DOS_STUB=ON|OFF`: patch Windows executables with the DOS stub helper
* `GBE_WIN_SIGN=ON|OFF`: run the Windows signing helper after the build
* `GBE_RUN_TESTS_ON_BUILD=ON|OFF`: run test executables after building them
* `GBE_BUILD_STRING=<text>`: value embedded as `EMU_BUILD_STRING`
* `GBE_PROTOC_EXECUTABLE=<path>`: host protobuf compiler when using prebuilt dependencies
* `GBE_HOST_DEPS_ROOT=<path>`: host dependency/tool tree used by cross builds
* `GBE_DEPS_TOOLCHAIN_FILE=<path>`: toolchain file for dependency sub-builds
* `GBE_MESON_CROSS_FILE=<path>`: Meson cross file for Meson-based dependencies

Protobuf sources are generated automatically into the CMake build tree; there
is no separate `--genproto` step.

---

## **Using Github CI as a builder**

This is really slow and mainly intended for the CI Workflow scripts, but you can use it as another outlet if you can't build locally.
**You have to fork the repo first**.

### Initial setup
In your fork, open the `Settings` tab from the top, then:
* From the left side panel select `Actions` -> `General`
* In the section `Actions permissions` select `Allow all actions and reusable workflows`
* Scroll down, and in the section `Workflow permissions` select `Read and write permissions`
* *(Optional)* In the section `Artifact and log retention`, you can specify the amount of days to keep the build artifacts/archives.
  It is recommended to set a reasonable number like 3-4 days, otherwise you may consume your packages storage if you use Github as a builder frequently, more details here: https://docs.github.com/en/get-started/learning-about-github/githubs-plans

### Manual trigger
1. Go to the `Actions` tab in your fork
2. Select the emu dependencies Workflow (ex: `Emu third-party dependencies (Windows) `) and run it on the **main** branch (ex: `dev`).
   Dependencies not created on the main branch won't be recognized by other branches or subsequent runs
3. Select one of the Workflow scripts from the left side panel, for example `Build all emu variants (Windows)`
3. On the top-right, select `Run workflow` -> select the desired branch (for example `dev`) -> press the button `Run workflow`
4. When it's done, many packages (called build artifacts) will be created for that workflow.
   Make sure to select the workflow again to view its history, then select the last run at the very top to view its artifacts

<br/>

Important note:
---

When you build the dependencies workflows, they will be cached to decrease the build times of the next triggers and avoid unnecessary/wasteful build process.
This will cause a problem if at any time the third-party dependencies were updated, in that case you need to manually delete the cache, in your fork:
1. Go to the `Actions` tab at the top
2. Select `Caches` from the left side panel
3. Delete the corresponding cache

<br/>

---

## ***(Optional)* Packaging**
This step is intended for Github CI/Workflow, but you can create a package locally.

### On Windows:
Open CMD in the repos's directory, then run this script
```batch
package_win.bat <build_folder>
```
`build_folder` is any folder inside `build\win`, for example: `release` or `debug`
The above example will create a `.7z` archive inside `build\package\win\`

### On Linux:
Open bash terminal in the repos's directory, then run this script
```shell
package_linux.sh <build_folder>
```
`build_folder` is any folder inside `build/linux`, for example: `release` or `debug`
The above example will create a compressed `.tar` archive inside `build/package/linux/`
