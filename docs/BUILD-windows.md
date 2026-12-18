# Building LAS Recomp AVX1 on Windows x64

This is the only supported source-build target of this fork. Use **Windows 10/11 x64** and the **MSYS2 UCRT64 x86_64** environment. Windows ARM64, Git Bash, Linux and macOS are not supported build environments for this fork.

The generated game code targets **x86-64-v2 + AVX1**. AVX2 and FMA3 are not required; FMA operations use a software fallback when the host CPU has no FMA3. The target CPU must still meet the complete x86-64-v2 baseline.

## 1. Clone the repository

Use a short path and disable automatic CRLF conversion:

\`\`\`powershell
git clone -c core.autocrlf=false https://github.com/ta955995-cmd/LASRecomp-NoAVX2.git C:\dev\LASRecomp-NoAVX2
cd C:\dev\LASRecomp-NoAVX2
\`\`\`

Do not clone the upstream \`peiikai/LASRecomp\` repository for this build guide. The compatibility changes are maintained in this fork.

## 2. Install the build environment

Run this in PowerShell from the repository root:

\`\`\`powershell
powershell -ExecutionPolicy Bypass -File tools\setup_windows.ps1
\`\`\`

The setup script checks that Windows itself is x64, then installs MSYS2 UCRT64 and the required packages: Clang/LLD, GNU Make, binutils, SDL3, FFmpeg, Vulkan headers/loader, shaderc, Vulkan Memory Allocator, validation layers, NASM, Git and the supporting tools. It also installs CPython 3.12 x64 and prepares the Python environments used by the generator tools.

The script requires \`winget\` when MSYS2 or Python 3.12 is not already installed. If it reports that Windows is not x64, stop here: ARM64 is not a supported target.

## 3. Open the correct terminal

Open **MSYS2 UCRT64** from the Start menu. Do not use the MSYS, MINGW64 or CLANGARM64 environments.

\`\`\`bash
cd /c/dev/LASRecomp-NoAVX2
\`\`\`

The UCRT64 terminal supplies the required compiler and DLL paths. The Makefile and dependency scripts reject unsupported MSYS2 architectures/environments rather than silently building for the wrong target.

## 4. Quick development build

To compile the application without producing the self-contained player package:

\`\`\`bash
make -j"$(nproc)" build/lasrecomp.exe
\`\`\`

This development executable uses the libraries installed in MSYS2 and should be run from the same UCRT64 environment so those DLLs are available.

To run a source build with your own game files, use the development target:

```bash
make dev
./build/lasrecomp.exe
```

`make dev` builds the standalone game-code generator, fetches the pinned Zig compiler, and stages `lasgen/` beside the executable in `build/`. This is important: the launcher resolves its game-code builder and compiler relative to the executable, just as it does in the release ZIP. Running `./build/lasrecomp.exe` directly after only compiling the application can therefore show a missing-builder message. Use `make dev` instead. You still do not need to run `make gen`: game-code generation starts in the launcher from the player's own selected files.

To compile only the runtime objects as a quick compiler check:

\`\`\`bash
make -j"$(nproc)" runtime-objs
\`\`\`

You do **not** need to run \`make gen\` to build the application or the player ZIP. The start screen builds the game code locally when the player selects their own game files.

## 5. Build the self-contained Windows ZIP

Run these commands from the repository root in the MSYS2 UCRT64 terminal:

\`\`\`bash
make deps-windows
tools/fetch_zig.sh
make rando-helper gen-helper
make -j"$(nproc)" dist
\`\`\`

What each step does:

- \`make deps-windows\` builds the LGPL-only FFmpeg libraries bundled with the ZIP. The MSYS2 FFmpeg package is GPL-licensed and is not used in the release package.
- \`tools/fetch_zig.sh\` downloads and verifies the pinned x86_64-windows Zig compiler.
- \`make rando-helper gen-helper\` builds the seed generator and game-code generator as standalone Windows helpers.
- \`make dist\` builds the release executable, prepares the slim Zig runtime, collects the required DLLs, checks that GPL codec libraries and local paths are absent, and creates the ZIP.

The resulting archive is written to:

\`\`\`text
build/dist/LAS Recomp-<version>-windows.zip
\`\`\`

The package includes \`lasrecomp.exe\`, the generator helpers, the compiler runtime and the required application DLLs. It does not contain Nintendo game files, extracted files or generated game code. The application folder must be writable because saves, settings, logs and game data are stored beside the executable.

The Makefile automatically detects the CPython 3.12 installation created by tools/setup_windows.ps1, including when the Windows py launcher is not visible inside the MSYS2 shell. It prefers this python.org interpreter because the Windows helper builds require native wheels that are not available for MSYS2's Python.

If Python 3.12 was installed in a custom location, pass its executable explicitly. Replace <user> with the Windows account folder:

```bash
make RANDO_PY="/c/Users/<user>/AppData/Local/Programs/Python/Python312/python.exe" rando-helper gen-helper
```

Then run make dist again.

## 6. Optional: pre-generate game code for local development

This is only for developers who intentionally want the generated C code in their local checkout. It requires the player's own extracted game files in the expected \`extracted/exefs/main\` and \`extracted/exefs/sdk\` folders:

\`\`\`bash
make gen
make -j"$(nproc)"
\`\`\`

Never commit or distribute the extracted files or generated game code.

## Runtime requirements

- Windows 10 or Windows 11, 64-bit x86.
- CPU with x86-64-v2 and AVX1; AVX2 and FMA3 are optional.
- GPU and driver supporting Vulkan 1.3.
- Current NVIDIA/AMD/Intel graphics driver with Vulkan 1.3 support.

The runtime uses Vulkan. A Vulkan 1.3-capable GPU/driver is required to run the application; it is not necessary merely to compile the C/C++ source.

## Tests and diagnostics

The Windows CI workflow compiles the application and runs the Windows-specific regression tests. For manual Vulkan/shader checks, the following scripts are available:

- \`tools/test_translate.sh\` — shader translator fuzzing and GLSL validation.
- \`tools/test_vk_pipelines.sh\` — shader pipeline compilation/reflection tests.
- \`LARECOMP_VK_VALIDATION=1\` — enables Vulkan validation-layer logging when the Khronos layer is installed.

Run test windows directly, not under MSYS \`timeout\`; it can stall the application window.
