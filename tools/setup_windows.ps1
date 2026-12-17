# One-time setup of the supported Windows x64 build environment (see docs/BUILD-windows.md).
# Installs MSYS2 UCRT64 and Python 3.12, then creates the Python environments used by the tools.
# Safe to re-run.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

$osArch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
if ($osArch -ne 'X64') {
    throw "This fork supports Windows x64 only. Detected Windows architecture: $osArch."
}

if (-not (Test-Path C:\msys64\usr\bin\pacman.exe)) {
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        throw 'Install Microsoft App Installer (winget), then run this script again.'
    }
    winget install --id MSYS2.MSYS2 -e --accept-source-agreements --accept-package-agreements --silent
    if ($LASTEXITCODE -ne 0) { throw "MSYS2 installation failed (exit code $LASTEXITCODE)." }
}

$env:MSYSTEM = 'UCRT64'
$env:CHERE_INVOKING = '1'
$bash = 'C:\msys64\usr\bin\bash.exe'
& $bash -lc 'pacman -Syuu --noconfirm' | Out-Null
if ($LASTEXITCODE -ne 0) { throw "MSYS2 first update failed (exit code $LASTEXITCODE)." }
& $bash -lc 'pacman -Syuu --noconfirm' | Out-Null
if ($LASTEXITCODE -ne 0) { throw "MSYS2 second update failed (exit code $LASTEXITCODE)." }

$mp = 'mingw-w64-ucrt-x86_64'
$pkgs = @('git', 'make', 'zip', 'unzip') + (@('clang', 'lld', 'binutils', 'sdl3', 'ffmpeg', 'vulkan-devel', 'shaderc',
        'spirv-tools', 'pkgconf', 'curl', 'gdb', 'vulkan-memory-allocator', 'vulkan-validation-layers', 'nasm') |
        ForEach-Object { "$mp-$_" })
& $bash -lc "pacman -S --needed --noconfirm $($pkgs -join ' ')"
if ($LASTEXITCODE -ne 0) { throw "MSYS2 package installation failed (exit code $LASTEXITCODE)." }

# Use python.org CPython: the Windows helper builds need native Windows wheels for unicorn / capstone.
$py = "$env:LOCALAPPDATA\Programs\Python\Python312\python.exe"
if (-not (Test-Path $py)) {
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        throw 'Install Microsoft App Installer (winget) or Python 3.12 x64, then run this script again.'
    }
    winget install --id Python.Python.3.12 -e --scope user --accept-source-agreements --accept-package-agreements --silent
    if ($LASTEXITCODE -ne 0) { throw "Python 3.12 installation failed (exit code $LASTEXITCODE)." }
}
if (-not (Test-Path $py)) {
    throw "Python 3.12 x64 was not found at $py. Install it from python.org and re-run this script."
}
& $py -c 'import struct, sys; assert sys.version_info[:2] == (3, 12) and struct.calcsize("P") == 8, (sys.version, struct.calcsize("P") * 8)'
if ($LASTEXITCODE -ne 0) { throw 'Python 3.12 x64 could not be started.' }
if (-not (Test-Path "$root\tools\venv\Scripts\python.exe")) {
    & $py -m venv "$root\tools\venv"
    if ($LASTEXITCODE -ne 0) { throw 'Could not create tools/venv.' }
}
& "$root\tools\venv\Scripts\python.exe" -m pip install -q --upgrade pip
if ($LASTEXITCODE -ne 0) { throw 'Could not upgrade pip in tools/venv.' }
& "$root\tools\venv\Scripts\python.exe" -m pip install -q lz4 capstone unicorn
if ($LASTEXITCODE -ne 0) { throw 'Could not install the Python tool dependencies.' }

# The vendored randomizer's development/test environment.
$las = "$root\third_party\LAS-Randomizer"
if (-not (Test-Path "$las\venv\Scripts\python.exe")) {
    & $py -m venv "$las\venv"
    if ($LASTEXITCODE -ne 0) { throw "Could not create the randomizer virtual environment." }
}
& "$las\venv\Scripts\python.exe" -m pip install -q -r "$las\requirements.txt"
if ($LASTEXITCODE -ne 0) { throw 'Could not install the randomizer Python dependencies.' }

# Bash tools in this repository require LF line endings.
git -C $root config core.autocrlf false
if ($LASTEXITCODE -ne 0) { throw 'Could not disable Git CRLF conversion.' }
git -C $root config core.eol lf
if ($LASTEXITCODE -ne 0) { throw 'Could not set Git LF line endings.' }

Write-Host 'Setup complete. Open the MSYS2 UCRT64 terminal, enter the repository, and follow docs/BUILD-windows.md.'
Write-Host 'Supported target: Windows x64, CPU x86-64-v2 + AVX1, Vulkan 1.3.'
