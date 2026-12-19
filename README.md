# LAS Recomp — AVX1 Compatibility Fork

> [!IMPORTANT]
> **This project was made almost exclusively with AI.** Nearly all of the code, tooling, reverse engineering and
> documentation in this repository was written by and will be maintained by an AI (Anthropic's Claude, through Claude Code),
> directed, tested and reviewed by a human. As a longtime fan of the game, I created this as a personal project.
> If you don't agree with the use of AI or don't trust code written by AI, that is your right. You may simply ignore this project and its code. 
> As with anything on the internet, you run the code at your own discretion.
> The AVX1 compatibility changes specific to this fork were developed with assistance from **ChatGPT (OpenAI)**. The human maintainer directed, tested and reviewed these changes.


A community-maintained compatibility fork of [LASRecomp](https://github.com/peiikai/LASRecomp), the native static recompilation project for **The Legend of Zelda: Link's Awakening (Nintendo Switch, 2019)**.

This fork adapts the Windows x64 build to use an **x86-64-v2 + AVX1** instruction baseline. **AVX2 and FMA3 are not required**; newer processors that support those extensions remain compatible. The goal is to bring the project to older x86-64 hardware while preserving the original recompilation approach.

> **This is an independent fork, not an official release of the upstream LAS Recomp project.**

## Download

Get the latest Windows build from the **[Releases page](https://github.com/ta955995-cmd/LASRecomp-NoAVX2/releases/latest)**.


## Compatibility and system requirements

| Component | Requirement |
|---|---|
| Operating system | Windows 10 or Windows 11, 64-bit |
| CPU | x86-64-v2 with AVX1 support |
| AVX2 | Not required |
| FMA3 | Not required |
| GPU | Vulkan 1.3-compatible GPU and up-to-date graphics driver |
| RAM | 16 GB in the tested configuration |

**Important CPU note:** the processor must support both the x86-64-v2 instruction-set baseline and AVX1. AVX2 and FMA3 are optional; the fork uses a software FMA fallback when hardware FMA3 is unavailable.

### Tested hardware

The published `v0.6.4-avx1` Windows release was successfully compiled and tested on:

- **CPU:** Intel Xeon E3-1230 v2 (Ivy Bridge)
- **GPU:** NVIDIA GeForce GTX 1650 4 GB
- **RAM:** 16 GB DDR3
- **OS:** Windows 11 x64
<img width="1920" height="1080" alt="{F26FF89F-887F-4FB2-902B-1690A4F69F8E}" src="https://github.com/user-attachments/assets/901a00fb-c4ad-4a99-ab2f-a26163fa1790" />

Other processors that meet the instruction-set requirements may also work, although they have not necessarily been tested. Performance will vary depending on the CPU and GPU.

## Supported platforms

| Platform | Status |
|---|---|
| Windows x64 | **Supported by this fork** |
| Linux | **Experimental — supported by this fork; testing required** |
| macOS | Not supported by this fork; no build provided |
| Android | Not supported by this fork; no build provided |
| iOS | Not supported by this fork; no build provided |

The Windows x64 build is the validated release. A Linux x86-64 AppImage is also provided experimentally, but it has not yet been fully tested on physical Linux systems. Linux users are encouraged to test it and report compatibility issues. macOS, Android and iOS builds are not provided by this fork.

## Installation

1. Download the ZIP archive from the [latest release](https://github.com/ta955995-cmd/LASRecomp-NoAVX2/releases/latest).
2. Extract all files into a folder.
3. Run `lasrecomp.exe`.
4. Follow the on-screen instructions and supply legally obtained game files.

**No game files are included.** You must supply an extracted, legally obtained copy of *The Legend of Zelda: Link's Awakening* for Nintendo Switch. The upstream project supports game versions **1.0.0, 1.0.1 and 1.1.0**. The setup process performs the game-code recompilation locally.

## About this fork

The main compatibility changes focus on removing the Windows build's dependency on AVX2 and FMA3:

- Build target adjusted to **x86-64-v2 + AVX1**.
- CPU feature detection adapted to check for AVX support.
- Software fallback provided for FMA operations on processors without FMA3.
- Windows x64 release tested on an Intel Ivy Bridge processor.

The fork retains the original LAS Recomp project as its foundation. For upstream project information, features, credits and development, visit [peiikai/LASRecomp](https://github.com/peiikai/LASRecomp).

## Credits and acknowledgments

This fork builds on **[LASRecomp](https://github.com/peiikai/LASRecomp)**, created and maintained by **[@peiikai](https://github.com/peiikai)**. We gratefully acknowledge Peikai's original work, which makes this compatibility fork possible.

This repository is an independent project. The AVX1 compatibility work and its maintenance are specific to this fork.

## Building from source

The supported source-build target of this fork is **Windows x64 only**. Use the repository's `main` branch and follow the [Windows x64 build guide](docs/BUILD-windows.md). The guide installs the required MSYS2 UCRT64 toolchain and Python environment.

For a development build that is ready to test **Building from Code**, run `make dev` from the MSYS2 UCRT64 terminal, then launch `./build/lasrecomp.exe`. This stages the game-code generator beside the executable so the launcher can find it. To create the self-contained Windows ZIP distributed to players, follow the complete packaging sequence in the guide (`make deps-windows`, the helper builds, `tools/fetch_zig.sh` and `make dist`).

The release package contains the application and the tools required to compile game code locally. It does not contain game files or generated game code. Do not run `make gen` unless you intentionally want to generate code from your own extracted game files for a local development build.

## Legal

LAS Recomp is a fan project. It is not affiliated with, endorsed by or sponsored by Nintendo. *The Legend of Zelda*
and *Link's Awakening* are trademarks of Nintendo. No game files, game code, assets or fonts are included - not in
this repository and not in release builds. You must supply your own legally obtained game files to play.

## License

LAS Recomp's own code (the recompiler tools, the runtime, the randomizer additions) is open source under the
[MIT License](LICENSE). Third-party components keep their own licenses: LAS-Randomizer (MIT), ported audio renderer code (MIT, see `third_party/`), Dear ImGui (MIT),
Vulkan Memory Allocator (MIT), SMAA (MIT), AMD FSR 1 (MIT), the Baloo 2 and BIZ UDPGothic fonts (SIL OFL 1.1), the DejaVu Sans font (Bitstream Vera / DejaVu license), SDL 3 (zlib), FFmpeg (LGPL 2.1+), and other bundled components retain their respective licenses.

The Windows release package includes a `THIRD-PARTY-NOTICES.txt` file containing notices and license texts for bundled third-party software. The license covers LAS Recomp's code only - it grants nothing for Nintendo's game, which you must supply yourself.

## Disclaimer

This is an independent, community-maintained compatibility fork. It is not affiliated with or endorsed by Nintendo or the original LAS Recomp maintainers. *The Legend of Zelda* is a trademark of Nintendo. You are responsible for obtaining and using your own game files legally.


> [!WARNING]
> **Branch status:** the AVX1 compatibility changes described here are included in `main`. The separate `linux-experimental` branch is experimental and is not part of the supported Windows x64 build.
