# Building Windows 3.1 (1992 IBM OS/2 2.x / WIN-OS/2 Source) in Under 5 Minutes with Parallel Headless DOSBox-X

Building the 1992 Windows 3.1 source tree inside a single-threaded emulator like 86Box routinely takes **5+ hours**. By moving the build to **parallel headless `dosbox-x` workers** running directly against a host-mounted directory (`core=dynamic`, `cputype=pentium`, `cycles=max`), you can compile **all 51 targets (539 binaries)** in **~4.7 minutes end-to-end** — and boot the freshly compiled Windows 3.1 in both **Standard Mode (`WIN /S`)** and **386 Enhanced Mode (`WIN /3`)**.

> **Scope & Legal Note:** This guide contains **only** configuration, automation scripts, and documentation. Obtain your own copy of the source tree independently; keep your original copy read-only and always build inside a separate writable staging directory.

---

## Why This Is ~60× Faster Than 86Box

| Bottleneck in 86Box | Fix in This Guide | Impact |
| --- | --- | --- |
| Cycle-accurate CPU emulation | `dosbox-x` with `core=dynamic`, `cputype=pentium`, `cycles=max` | Orders of magnitude faster per `CL.EXE` / `MASM.EXE` / `LINK.EXE` invocation |
| Virtual hard disk I/O + disk caching | Host-mounted folder (`mount d ./win31-build/d`) | Near-native Linux/host filesystem speed for thousands of small `.OBJ` and `.H` reads/writes |
| Fully sequential `BUILD.BAT` | Split into **Stage 1** (9 serialized prerequisites) → **Stage 2** (42 independent targets across 8 parallel workers) | Longest-first scheduling turns 10+ minutes of single-worker compile time into **~1.5–1.9 minutes** wall-clock |
| Interactive GUI overhead | `SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy dosbox-x -fastlaunch -nopromptfolder -nogui` | Zero window overhead, trivial to orchestrate from Python |

### Verified Benchmark Summary

Measured on a 24-core Linux host with 8 parallel `dosbox-x` workers (all 539 binaries verified fresh via modification timestamp):

| Phase | Mode | Wall-Clock Time | Result |
| --- | --- | ---: | --- |
| **Stage 1** (9 prerequisite projects: `inc`, `libw`, `lz`, `ole`, `ddeml`, `commdlg`, `ver`, `toolhelp`, `common`) | Serialized (1 `dosbox-x` session) | **48.27s** *(+ ~12s `clib`/`ole`/`ddeml` re-pass after `CONVDLL` finding)* | **9 / 9 built** |
| **Stage 2 — initial pass** (42 targets) | 8 parallel `dosbox-x` workers | **113.10s** | 25 OK, 17 stopped on `DEL`/`ERASE`/`CONVDLL` exit code 1 or missing `kernel` dirs |
| **Stage 2 — fix + rebuild wave** (17 targets with `xmsmake /i`) | 8 parallel `dosbox-x` workers | **94.31s** | **17 / 17 OK** (**42 / 42 total OK**, `0` compiler/linker errors) |
| **Retail kernels** (`KRNL286.EXE` + `KRNL386.EXE`) | Sequential inside `core/kernel` | **~12s each** | **2 / 2 OK** |
| **Sound driver** (`MMSOUND.DRV` from `D:\SONIC\MMSOUND`) | Single `dosbox-x` session | **~2s** | **1 / 1 OK** |
| **Clean end-to-end estimate (with `/i` & dirs pre-created)** | 1 → 8 workers | **~2.7–4.7 min** | **539 fresh binaries** |

---

## Fresh Binary Inventory Produced

Total freshly compiled artifacts (excluding `dev/tools`, `win386*/tools`, and staging copies in `dev/windows` / `build/*`):

| Extension | Count | Examples |
| --- | ---: | --- |
| `.EXE` | 131 | `DOSX.EXE`, `KRNL286.EXE`, `KRNL386.EXE`, `GDI.EXE`, `USER.EXE`, `WIN386.EXE`, `PROGMAN.EXE`, `WINFILE.EXE`, `CONTROL.EXE`, `TASKMAN.EXE`, `PRINTMAN.EXE`, `SOL.EXE`, `WINMINE.EXE`, `CALC.EXE`, `CLOCK.EXE`, `NOTEPAD.EXE`, `PBRUSH.EXE`, `WRITE.EXE`, `SETUP.EXE`, `PIFEDIT.EXE`, `MSD.EXE`, `DRWATSON.EXE` |
| `.386` | 117 | `VMM.386`, `VDDVGA.386`, `VKD.386`, `VPICD.386`, `VMD.386`, etc. |
| `.FON` | 90 | `VGASYS.FON`, `VGAFIX.FON`, `VGAOEM.FON`, `COUR*.FON`, `SSERIF*.FON`, `SERIF*.FON`, `SYMBOL*.FON`, `DOSAPP.FON`, etc. |
| `.DRV` | 69 | `VGA.DRV`, `SUPERVGA.DRV`, `SYSTEM.DRV`, `KBD.DRV`, `MOUSE.DRV`, `COMM.DRV`, `MMSOUND.DRV` (+ printer drivers) |
| `.DLL` | 44 | `SHELL.DLL`, `COMMDLG.DLL`, `DDEML.DLL`, `OLECLI.DLL`, `OLESVR.DLL`, `VER.DLL`, `TOOLHELP.DLL`, `LZEXPAND.DLL`, `KBDUS.DLL`, `WINMEM32.DLL`, `LANGENG.DLL` |
| `.HLP` | 34 | `PROGMAN.HLP`, `WINFILE.HLP`, `WRITE.HLP`, `SOL.HLP`, `WINMINE.HLP`, etc. |
| `.3GR` / `.2GR` | 32 / 8 | `VGA.3GR`, `VGADIB.3GR`, `VGA30.3GR`, `VGACOLOR.2GR`, etc. |
| `.MOD` / `.SCR` / `.CPL` | 5 / 5 / 2 | `WINOLDAP.MOD`, `WINOA386.MOD`, `SSSTARS.SCR`, `SSMYST.SCR`, `SSFLYWIN.SCR`, `MAIN.CPL`, `CPWIN386.CPL` |
| `.CNF` / `.COM` | 1 / 1 | `WIN.CNF` (+ `VGALOGO.LGO` + `VGALOGO.RLE` → `WIN.COM`), `COMPRESS`/`EXPAND` utilities |

---

## Dependency Graph

```mermaid
flowchart TD
  P["Prep: Stage WIN31 + SONIC,\ncopy SONIC .LIB/.OBJ & headers,\ncreate CR.TXT / NL.TXT / kernel dirs"] --> S1

  subgraph S1["Stage 1 (Serialized — 1 dosbox-x session)"]
    direction LR
    inc["core/inc"] --> libw["core/libw (+ clib)"]
    libw --> lz["core/lz"]
    lz --> ole["sdk/ole"]
    ole --> ddeml["sdk/ddeml"]
    ddeml --> commdlg["sdk/commdlg"]
    commdlg --> ver["sdk/ver"]
    ver --> toolhelp["core/toolhelp"]
    toolhelp --> common["apps/common"]
  end

  S1 --> SYNC["Sync Stage 1 outputs to\nD:\\WIN31\\DEV\\{INC,LIB,WINDOWS}"]
  SYNC --> S2

  subgraph S2["Stage 2 (Parallel — 8 isolated dosbox-x workers, NO MIGRATE=1)"]
    direction LR
    core["core:\ndosx, fonts, gdi, kernel,\nlanguage, shell, system,\nuser, winoldap, grabbers"]
    apps["apps:\ncalc, calendar, cardfile,\nclipbrd, clock, notepad,\npackager, pbrush, recorder,\nsetup, sysedit, charmap,\nterminal, tutor, write, games"]
    drivers["drivers:\ndisplay, dos, keyboard,\nmouse, comm, power,\nnetwork, printers"]
    win386["win386:\npifedit, cpwin386, winmem32,\nwin386r, win386d"]
    sdkhelp["sdk & help:\nmsd, sherlock, help"]
  end

  S2 --> SONIC["Optional: D:\\SONIC\\MMSOUND\n→ MMSOUND.DRV"]
  SONIC --> ASM["Assemble run/WINDOWS/\n+ concatenate WIN.COM\n+ write SYSTEM.INI / WIN.INI"]
  ASM --> BOOT["Boot in dosbox-x\nWIN /S (Standard) & WIN /3 (386 Enhanced)"]
```

---

## Prerequisites & Workspace Layout

### Host Tools
- `dosbox-x` (tested on Linux with `core=dynamic`)
- `python3` (stdlib only — zero pip packages required)
- Optional (only for headless screenshot capture): `Xvfb`, `xdotool`, ImageMagick (`import`, `magick` / `convert`, `identify`)

### Staging Layout
Copy `WIN31` and `SONIC` from your read-only source (`$WIN31_SRC`) into a writable workspace:

```text
./win31-build/
├── d/
│   ├── NL.TXT                  # 30 blank CRLF lines (feeds linker/tool prompts)
│   ├── WIN31/                  # writable copy of $WIN31_SRC/WIN31
│   │   └── logs/               # 8.3 .LOG / .ERR files written by workers
│   └── SONIC/                  # writable copy of $WIN31_SRC/SONIC
├── c/                          # Stage 1 C: drive (tmp/ + bin/batch/CR.TXT)
├── workers/
│   ├── c_w0/                   # Worker 0 isolated C: drive (tmp/ + bin/batch/CR.TXT)
│   └── ... c_w7/               # Worker 7 isolated C: drive
├── confs/                      # generated dosbox-x .conf files
├── run/
│   ├── TMP/
│   └── WINDOWS/                # final assembled runnable Windows 3.1 installation
│       └── SYSTEM/
├── shots/                      # captured screenshots
├── build_win31_parallel.py
└── assemble_win31.py
```

```bash
mkdir -p ./win31-build/d ./win31-build/c/tmp ./win31-build/c/bin/batch
cp -a "$WIN31_SRC/WIN31" ./win31-build/d/WIN31
cp -a "$WIN31_SRC/SONIC" ./win31-build/d/SONIC
chmod -R u+w ./win31-build/d
```

### Required Header & Library Staging
1. Copy all non-overlapping `.LIB` and `.OBJ` files from `D:\SONIC\lib`, `D:\SONIC\rlib`, and `D:\SONIC\tools\lib` into `D:\WIN31\DEV\LIB` (in the standard tree, `D:\SONIC\tools\lib` holds 54 missing libs/objs including `SLIBCEW.LIB`..`LDLLCAW.LIB`, `COMMDLG.LIB`, `DDEML.LIB`, `OLECLI.LIB`, `OLESVR.LIB`, `TOOLHELP.LIB`, `VER.LIB`, `LZEXPAND.LIB`).
2. Ensure these headers are present in `D:\WIN31\DEV\INC`:
   - `COMMDLG.H`, `DLGS.H`, `CDERR.H` (from `sdk\commdlg\`)
   - `OLE.H` (from `sdk\ole\client\`)
   - `TOOLHELP.H`, `TOOLHELP.INC` (from `core\debug\toolhelp\`)
   - `WINKERN.INC`, `TDB.INC` (from `core\kernel\`)
3. Confirm `D:\WIN31\core\inc\VERSION.H` defines `#define OFFICIAL 1` and `#define FINAL 1`.
4. Create `CR.TXT` (single `\r\n`) and `D:\NL.TXT` (30 `\r\n` lines) so linker/prompt utilities never block waiting for Enter.
5. Pre-create `core/kernel/{debug2,retail2,debug3,retail3}` (lowercase!) before running `core/kernel`.

---

## Essential `dosbox-x` Config & DOS Gotchas (All Real Issues We Hit)

### 1. Recommended `dosbox-x` Config (Build Workers)
```ini
[sdl]
output=surface

[dosbox]
memsize=32
machine=svga_s3

[cpu]
core=dynamic
cputype=pentium
cycles=max

[dos]
xms=true
ems=false
umb=true
files=100
ver=6.22
minimum mcb segment=0
environment size=4096
```
Run headless with:
```bash
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy \
  dosbox-x -fastlaunch -nopromptfolder -nogui -conf worker.conf
```

### 2. Gotchas & Verified Fixes

| Gotcha | What Happens | Verified Fix |
| --- | --- | --- |
| **Per-worker `C:\TMP`** | Parallel `CL.EXE` / `LINK.EXE` instances sharing `C:\TMP` clobber temporary files (`ln*`, `nm*`) | Mount a unique `./workers/c_w<N>` as `C:` for each worker |
| **DOS 8.3 log filenames** | Redirections like `> D:\WIN31\LOGS\WINOLDAP_BUILD.LOG` silently truncate or fail | Keep every target name `<= 8` chars (`WINOLDAP.LOG`, `DOSDRV.LOG`, `CPWIN386.LOG`, etc.) |
| **No `2>&1` or `%ERRORLEVEL%`** | DOS `COMMAND.COM` creates a literal file named `&1` instead of merging stderr, and does not expand `%ERRORLEVEL%` | Use `> D:\WIN31\LOGS\FOO.LOG` and `if errorlevel 1 echo FAIL > D:\WIN31\LOGS\FOO.ERR` |
| **Empty `.ERR` false positives** | `dosbox-x` creates the redirected output file even when `if errorlevel 1` evaluates to **false** | Check `err_path.stat().st_size > 0`, never just `err_path.exists()` |
| **`CONVDLL.EXE` always exits 1** | `CONVDLL.EXE` prints `ver = 01.00` and exits with `errorlevel 1` even on success — halting `sdk/commdlg`, `sdk/ddeml`, `sdk/ole`, and `core/shell` before follow-on targets (`olecli.lib`, `server\olesvr.dll`, `ddeml.lib`) | Run `xmsmake /i` and validate every `.LOG` for real error patterns in Python |
| **`DEL` / `ERASE` exits 1 under `dosbox-x`** | 16 of 42 Stage 2 targets stopped right after a cleanup `del`/`erase` line when running plain `xmsmake` | Pass `/i` to `xmsmake` (`xmsmake /i`) and scan logs explicitly for `fatal error`, `error [A-Z]\d{4}`, `Severe Errors`, `cannot open`, `don't know how to make`, `bad command or file name` |
| **Ignore benign log noise** | `LIB : warning U4155` (module not in library on `-+` replace), `error checking out` (from dummy `OUT.BAT`), and optional `common.ver` `File not found` | Filter those three explicitly in log analysis |
| **Parallel `MIGRATE=1` races** | Running `MIGRATE=1` in parallel makes workers race on `D:\WIN31\DEV\WINDOWS` and `logfile.txt` | Only use `MIGRATE=1` in serialized Stage 1 (plus explicit Python sync). Omit `MIGRATE=1` in Stage 2 |
| **Case-sensitive Linux paths in `core/kernel`** | `core/MAKEFILE` invokes `mv z.msg DEBUG2` and builds into lowercase `debug2/`, `debug3/`, `retail2/`, `retail3/` | Ensure those directories exist (lowercase) before building; build `RETAIL2` and `RETAIL3` **sequentially**, not concurrently, because they share `kernel.exe`/`kernel.map` temp files in `core/kernel/` |
| **Missing `MMSOUND.DRV` stops `WIN /S`** | Leaving `sound.drv=` blank in `SYSTEM.INI` halts boot at `Error loading ` after `VGA.DRV` initializes | Build `MMSOUND.DRV` from `D:\SONIC\MMSOUND` with `INCLUDE=D:\SONIC\DDK;D:\SONIC\MMSYSTEM;D:\SONIC\RINC;D:\SONIC\INC;...` (note: no space before `mmsound.def;` when invoking `LINK`) and set `sound.drv=mmsound.drv` |
| **Missing `WIN87EM.DLL`** | The IBM OS/2 2.x tree includes `WIN87EM.LIB` but no `WIN87EM.DLL`, so `CALC.EXE` shows `"Cannot find WIN87EM.DLL"` | Supply `WIN87EM.DLL` externally if you need `CALC.EXE`; all other classic apps tested (`PROGMAN`, `WINFILE`, `SOL`, `WINMINE`, `CLOCK`, `NOTEPAD`, `CONTROL`, `WINVER`) launch cleanly |
| **`core=normal` for `WIN /3` boot** | 386 Enhanced Mode (`WIN /3`) can be sensitive to dynamic recompilation in `dosbox-x` | Use `core=dynamic` for **building** (maximum speed) and `core=normal` when **booting** `WIN /3` |
| **`WIN.COM` assembly** | `WIN.COM` is not a standalone linked binary | Concatenate freshly built `WIN.CNF` + `VGALOGO.LGO` + static `VGALOGO.RLE` (binary mode) |
| **Environment size & file handles** | Long `PATH`/`LIB`/`INCLUDE` truncate under default DOS env size; `LINK.EXE`/`CL.EXE` need many handles | Always set `environment size=4096` and `files=100` |
| **Skip SLM source-control step** | `BUILD.BAT` runs `in -ofvrc ""` after `toolhelp` | Omit SLM check-in commands; `D:\WIN31\DEV\SLM\OUT.BAT` is already a harmless stub |

---

## Complete Parallel Build Script (`build_win31_parallel.py`)

Save as `./win31-build/build_win31_parallel.py`. It expects `./win31-build/d/{WIN31,SONIC}` (or pass `WIN31_BUILD_ROOT=/path/to/win31-build`).

```python
#!/usr/bin/env python3
"""Parallel headless DOSBox-X builder for Windows 3.1 (1992 IBM OS/2 2.x source)."""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import os
import queue
import re
import shutil
import subprocess
import sys
import time
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(os.environ.get("WIN31_BUILD_ROOT", "./win31-build")).resolve()
DRIVE_D = ROOT / "d"
WIN31 = DRIVE_D / "WIN31"
SONIC = DRIVE_D / "SONIC"
LOGS_DIR = WIN31 / "logs"
CONF_DIR = ROOT / "confs"
WORKERS_DIR = ROOT / "workers"
REPORT_PATH = ROOT / "build_report.json"

MAX_WORKERS = 8


@dataclass
class Target:
    name: str          # <= 8 chars for DOS 8.3 log filenames
    project: str       # Relative path under D:\WIN31 ("" for D:\WIN31)
    make_target: str
    stage: int         # 1 = serialized prerequisite, 2 = parallel
    migrate: bool = False
    extra_args: str = ""
    timeout_s: int = 300
    group: str = ""


STAGE1_TARGETS: list[Target] = [
    Target("inc", "core", "inc", 1, migrate=True, group="stage1"),
    Target("libw", "core", "libw", 1, migrate=True, group="stage1"),
    Target("lz", "core", "lz", 1, migrate=True, group="stage1"),
    Target("ole", "sdk", "ole", 1, migrate=True, group="stage1"),
    Target("ddeml", "sdk", "ddeml", 1, migrate=True, group="stage1"),
    Target("commdlg", "sdk", "commdlg", 1, migrate=True, group="stage1"),
    Target("ver", "sdk", "ver", 1, migrate=True, group="stage1"),
    Target("toolhelp", "core", "toolhelp", 1, migrate=True, group="stage1"),
    Target("common", "apps", "common", 1, migrate=False, group="stage1"),
]

STAGE2_TARGETS: list[Target] = [
    # Core
    Target("dosx", "core", "dosx", 2, group="core"),
    Target("fonts", "core", "fonts", 2, group="core"),
    Target("gdi", "core", "gdi", 2, group="core"),
    Target("kernel", "core", "kernel", 2, group="core", timeout_s=600),
    Target("lang", "core", "language", 2, group="core"),
    Target("shell", "core", "shell", 2, group="core", timeout_s=600),
    Target("system", "core", "system", 2, group="core"),
    Target("user", "core", "user", 2, group="core", timeout_s=600),
    Target("winoldap", "core", "winoldap", 2, group="core"),
    Target("grabbers", "core", "grabbers", 2, group="core"),
    # Apps
    Target("calc", "apps", "calc", 2, group="apps"),
    Target("calendar", "apps", "calendar", 2, group="apps"),
    Target("cardfile", "apps", "cardfile", 2, group="apps"),
    Target("clipbrd", "apps", "clipbrd", 2, group="apps"),
    Target("clock", "apps", "clock", 2, group="apps"),
    Target("notepad", "apps", "notepad", 2, group="apps"),
    Target("packager", "apps", "packager", 2, group="apps"),
    Target("pbrush", "apps", "pbrush", 2, group="apps", timeout_s=450),
    Target("recorder", "apps", "recorder", 2, group="apps"),
    Target("setup", "apps", "setup", 2, group="apps", timeout_s=450),
    Target("sysedit", "apps", "sysedit", 2, group="apps"),
    Target("charmap", "apps", "charmap", 2, group="apps"),
    Target("terminal", "apps", "terminal", 2, group="apps"),
    Target("tutor", "apps", "tutor", 2, group="apps"),
    Target("write", "apps", "write", 2, group="apps", timeout_s=450),
    Target("games", "apps", "games", 2, group="apps"),
    # SDK
    Target("msd", "sdk", "msd", 2, group="sdk"),
    Target("sherlock", "sdk", "sherlock", 2, group="sdk"),
    # Drivers
    Target("display", "drivers", "display", 2, group="drivers", timeout_s=900),
    Target("dosdrv", "drivers", "dos", 2, group="drivers"),
    Target("keyboard", "drivers", "keyboard", 2, group="drivers"),
    Target("mouse", "drivers", "mouse", 2, group="drivers"),
    Target("comm", "drivers", "comm", 2, group="drivers"),
    Target("power", "drivers", "power", 2, group="drivers"),
    Target("network", "drivers", "network", 2, group="drivers"),
    Target("printers", "drivers", "printers", 2, group="drivers", timeout_s=900),
    # Win386 (from D:\WIN31\MAKEFILE)
    Target("pifedit", "", "pifedit", 2, group="win386"),
    Target("cpwin386", "", "cpwin386", 2, group="win386"),
    Target("winmem32", "", "winmem32", 2, group="win386"),
    Target("win386r", "", "win386r", 2, group="win386", timeout_s=1200),
    Target("win386d", "", "win386d", 2, group="win386", timeout_s=1200),
    # Help
    Target("help", "help", "help", 2, group="help", timeout_s=600),
]

ALL_TARGETS: dict[str, Target] = {t.name: t for t in STAGE1_TARGETS + STAGE2_TARGETS}

ERROR_PATTERNS = [
    re.compile(r"\bfatal error\b", re.I),
    re.compile(r"\berror\s+[A-Z]\d{4}\b"),
    re.compile(r"\bU\d{4}\b.*:"),
    re.compile(r"\bsevere\s+errors\b", re.I),
    re.compile(r"don't know how to make", re.I),
    re.compile(r"cannot open (?:input|include|file)", re.I),
    re.compile(r"file not found", re.I),
    re.compile(r"bad command or file name", re.I),
]


def ensure_prerequisites() -> None:
    LOGS_DIR.mkdir(parents=True, exist_ok=True)
    CONF_DIR.mkdir(parents=True, exist_ok=True)
    WORKERS_DIR.mkdir(parents=True, exist_ok=True)

    dev_inc = WIN31 / "dev" / "inc"
    dev_lib = WIN31 / "dev" / "lib"
    dev_inc.mkdir(parents=True, exist_ok=True)
    dev_lib.mkdir(parents=True, exist_ok=True)

    # Copy missing .LIB/.OBJ from SONIC into D:\WIN31\DEV\LIB
    for sub in ("lib", "rlib", "tools/lib"):
        src_dir = SONIC / sub
        if not src_dir.is_dir():
            continue
        for p in sorted(src_dir.iterdir()):
            if p.is_file() and p.suffix.upper() in (".LIB", ".OBJ"):
                dst = dev_lib / p.name.upper()
                if not dst.exists():
                    shutil.copy2(p, dst)

    # Ensure required headers exist in D:\WIN31\DEV\INC
    header_map = {
        "COMMDLG.H": WIN31 / "sdk" / "commdlg" / "COMMDLG.H",
        "DLGS.H": WIN31 / "sdk" / "commdlg" / "DLGS.H",
        "CDERR.H": WIN31 / "sdk" / "commdlg" / "CDERR.H",
        "OLE.H": WIN31 / "sdk" / "ole" / "client" / "OLE.H",
        "TOOLHELP.H": WIN31 / "core" / "debug" / "toolhelp" / "TOOLHELP.H",
        "TOOLHELP.INC": WIN31 / "core" / "debug" / "toolhelp" / "TOOLHELP.INC",
        "WINKERN.INC": WIN31 / "core" / "kernel" / "WINKERN.INC",
        "TDB.INC": WIN31 / "core" / "kernel" / "TDB.INC",
    }
    for name, src in header_map.items():
        dst = dev_inc / name
        if src.is_file() and (not dst.exists() or dst.read_bytes() != src.read_bytes()):
            shutil.copy2(src, dst)

    # Response files
    (DRIVE_D / "NL.TXT").write_bytes(b"\r\n" * 30)

    # Lowercase kernel output dirs (Linux case sensitivity vs DOS)
    for sub in ("debug2", "retail2", "debug3", "retail3"):
        (WIN31 / "core" / "kernel" / sub).mkdir(parents=True, exist_ok=True)

    # Isolated C: temp drives per worker
    for w_dir in [ROOT / "c"] + [WORKERS_DIR / f"c_w{i}" for i in range(MAX_WORKERS)]:
        (w_dir / "tmp").mkdir(parents=True, exist_ok=True)
        batch_dir = w_dir / "bin" / "batch"
        batch_dir.mkdir(parents=True, exist_ok=True)
        (batch_dir / "CR.TXT").write_bytes(b"\r\n")
        (batch_dir / "NL.TXT").write_bytes(b"\r\n" * 30)


def make_dosbox_conf(worker_c: Path, commands: list[str], conf_path: Path, memsize: int = 32) -> Path:
    autoexec = [
        f"mount c {worker_c}",
        f"mount d {DRIVE_D}",
        "d:",
        "set PATH=Z:\\;D:\\WIN31\\DEV\\TOOLS;D:\\WIN31\\DEV\\SLM;C:\\BIN\\BATCH",
        "set LIB=D:\\WIN31\\CORE\\LIBW;D:\\WIN31\\DEV\\LIB",
        "set INCLUDE=D:\\WIN31\\CORE\\INC;D:\\WIN31\\DEV\\INC",
        "set ENVSET=c6",
        "set BUILD=1",
        "set OFFICIAL=1",
        "set FINAL=1",
        "set MAKE=XMSMAKE /I",
        "set PRIDRIVE=D:",
        "set SECDRIVE=D:",
        "set TMP=C:\\TMP",
        "set TEMP=C:\\TMP",
        "set NETPATH=",
    ] + commands + ["exit"]

    content = (
        "[sdl]\noutput=surface\n\n"
        f"[dosbox]\nmemsize={memsize}\nmachine=svga_s3\n\n"
        "[cpu]\ncore=dynamic\ncputype=pentium\ncycles=max\n\n"
        "[dos]\nxms=true\nems=false\numb=true\nfiles=100\nver=6.22\n"
        "minimum mcb segment=0\nenvironment size=4096\n\n"
        "[autoexec]\n" + "\n".join(autoexec) + "\n"
    )
    conf_path.write_text(content, encoding="ascii")
    return conf_path


def run_dosbox(conf_path: Path, timeout_s: int, stdout_log: Path) -> tuple[int, float, bool]:
    env = os.environ.copy()
    env["SDL_VIDEODRIVER"] = "dummy"
    env["SDL_AUDIODRIVER"] = "dummy"
    cmd = ["dosbox-x", "-fastlaunch", "-nopromptfolder", "-nogui", "-conf", str(conf_path)]
    t0 = time.monotonic()
    timed_out = False
    try:
        with stdout_log.open("wb") as out:
            proc = subprocess.run(cmd, env=env, stdout=out, stderr=subprocess.STDOUT, timeout=timeout_s)
            rc = proc.returncode
    except subprocess.TimeoutExpired:
        rc, timed_out = -9, True
    return rc, time.monotonic() - t0, timed_out


def analyze_log(log_path: Path, err_flag_path: Path, timed_out: bool) -> dict:
    # DOSBox-X creates redirected files even when `if errorlevel 1` is FALSE
    err_flag = err_flag_path.exists() and err_flag_path.stat().st_size > 0
    text = log_path.read_bytes().decode("cp437", errors="replace") if log_path.exists() else ""
    nonzero_severe = bool(re.search(r"^\s*[1-9]\d*\s+Severe\s+Errors\b", text, re.I | re.M))

    error_lines: list[str] = []
    for line in text.splitlines():
        if re.search(r"^\s*0\s+(?:Severe|Warning)\s+Errors\b", line, re.I):
            continue
        if re.search(r"error\s+checking\s+out", line, re.I):
            continue
        if "U4155:" in line:
            continue
        if "common.ver" in line.lower() and "file not found" in line.lower():
            continue
        if "copy error" in line.lower() or any(pat.search(line) for pat in ERROR_PATTERNS):
            error_lines.append(line.strip())

    if timed_out:
        status = "TIMEOUT"
    elif err_flag or nonzero_severe:
        status = "FAIL"
    elif error_lines:
        hard = [
            l for l in error_lines
            if not re.search(r"^(?:File not found|Could Not Find)\b", l, re.I)
            and not re.search(r"del\s+", l, re.I)
        ]
        status = "FAIL" if hard else "WARN"
    else:
        status = "OK"

    return {
        "status": status,
        "err_flag": err_flag,
        "log_bytes": len(text),
        "error_count": len(error_lines),
        "sample_errors": error_lines[:8],
    }


def copy_if_exists(src: Path, dst: Path) -> bool:
    if src.is_file():
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
        return True
    return False


def sync_stage1_artifacts() -> None:
    dev_inc, dev_lib, dev_win = WIN31 / "dev" / "inc", WIN31 / "dev" / "lib", WIN31 / "dev" / "windows"
    bld_inc, bld_lib, bld_nd = WIN31 / "build" / "include", WIN31 / "build" / "lib", WIN31 / "build" / "nodebug"

    for p in (WIN31 / "core" / "inc").iterdir():
        if p.is_file() and p.suffix.upper() in (".H", ".INC"):
            copy_if_exists(p, dev_inc / p.name)
            copy_if_exists(p, bld_inc / p.name)
    for p in (WIN31 / "core" / "libw").iterdir():
        if p.is_file() and p.suffix.upper() in (".LIB", ".OBJ"):
            copy_if_exists(p, dev_lib / p.name)
            copy_if_exists(p, bld_lib / p.name)
    for p in (WIN31 / "core" / "libw" / "clib").iterdir():
        if p.is_file() and re.match(r"^[SMCL](?:LIB|DLL)C[EA]W\.LIB$|^[SMCL]NOCRT[D]?\.LIB$", p.name, re.I):
            copy_if_exists(p, dev_lib / p.name)
            copy_if_exists(p, bld_lib / p.name)

    for p in (WIN31 / "core" / "lz" / "lzexpand").glob("*.LIB"):
        copy_if_exists(p, dev_lib / p.name)
        copy_if_exists(p, bld_lib / p.name)
    for src, dst_name in [
        (WIN31 / "core/lz/lzexpand/LZEXPAND.DLL", "LZEXPAND.DLL"),
        (WIN31 / "sdk/commdlg/COMMDLG.DLL", "COMMDLG.DLL"),
        (WIN31 / "sdk/ver/VER.DLL", "VER.DLL"),
        (WIN31 / "core/debug/toolhelp/TOOLHELP.DLL", "TOOLHELP.DLL"),
    ]:
        copy_if_exists(src, dev_win / dst_name)
        copy_if_exists(src, bld_nd / dst_name)

    for sub, base in (("client", "OLECLI"), ("server", "OLESVR")):
        for d in (WIN31 / "sdk/ole" / sub / "retail", WIN31 / "sdk/ole" / sub):
            if copy_if_exists(d / f"{base}.LIB", dev_lib / f"{base}.LIB"):
                copy_if_exists(d / f"{base}.LIB", bld_lib / f"{base}.LIB")
            if copy_if_exists(d / f"{base}.DLL", dev_win / f"{base}.DLL"):
                copy_if_exists(d / f"{base}.DLL", bld_nd / f"{base}.DLL")
    copy_if_exists(WIN31 / "sdk/ole/client/OLE.H", dev_inc / "OLE.H")
    copy_if_exists(WIN31 / "sdk/ddeml/DDEML.LIB", dev_lib / "DDEML.LIB")
    copy_if_exists(WIN31 / "sdk/ddeml/retail/DDEML.DLL", dev_win / "DDEML.DLL")
    copy_if_exists(WIN31 / "sdk/commdlg/COMMDLG.LIB", dev_lib / "COMMDLG.LIB")
    copy_if_exists(WIN31 / "core/debug/toolhelp/TOOLHELP.LIB", dev_lib / "TOOLHELP.LIB")
    for p in (WIN31 / "sdk/ver").glob("VER*.LIB"):
        copy_if_exists(p, dev_lib / p.name)


def build_stage1() -> tuple[float, list[dict]]:
    commands: list[str] = []
    for t in STAGE1_TARGETS:
        log_name, err_name = f"{t.name.upper()}.LOG", f"{t.name.upper()}.ERR"
        (LOGS_DIR / log_name).unlink(missing_ok=True)
        (LOGS_DIR / err_name).unlink(missing_ok=True)
        dos_dir = f"\\WIN31\\{t.project.replace('/', '\\')}" if t.project else "\\WIN31"
        mig = "MIGRATE=1 " if t.migrate else ""
        commands.extend([
            "d:",
            f"cd {dos_dir}",
            f"xmsmake /i {mig}PROJDRIVE=D: {t.extra_args} {t.make_target} < D:\\NL.TXT > D:\\WIN31\\LOGS\\{log_name}",
            f"if errorlevel 1 echo FAIL > D:\\WIN31\\LOGS\\{err_name}",
        ])
    conf = make_dosbox_conf(ROOT / "c", commands, CONF_DIR / "stage1.conf")
    _, dt, timed_out = run_dosbox(conf, timeout_s=900, stdout_log=LOGS_DIR / "stage1_dosbox.out")
    sync_stage1_artifacts()
    results = []
    for t in STAGE1_TARGETS:
        info = analyze_log(LOGS_DIR / f"{t.name.upper()}.LOG", LOGS_DIR / f"{t.name.upper()}.ERR", timed_out)
        results.append({"name": t.name, "stage": 1, "group": t.group, **info})
        print(f"  [{info['status']:7s}] {t.name:10s} log={info['log_bytes']:7d}B errs={info['error_count']}")
    return dt, results


def build_one_target(t: Target, worker_id: int) -> dict:
    worker_c = WORKERS_DIR / f"c_w{worker_id}"
    log_path = LOGS_DIR / f"{t.name.upper()}.LOG"
    err_path = LOGS_DIR / f"{t.name.upper()}.ERR"
    log_path.unlink(missing_ok=True)
    err_path.unlink(missing_ok=True)
    dos_dir = f"\\WIN31\\{t.project.replace('/', '\\')}" if t.project else "\\WIN31"
    commands = [
        "d:",
        f"cd {dos_dir}",
        f"xmsmake /i PROJDRIVE=D: {t.extra_args} {t.make_target} < D:\\NL.TXT > D:\\WIN31\\LOGS\\{t.name.upper()}.LOG",
        f"if errorlevel 1 echo FAIL > D:\\WIN31\\LOGS\\{t.name.upper()}.ERR",
    ]
    conf = make_dosbox_conf(worker_c, commands, CONF_DIR / f"w_{t.name}.conf")
    rc, dt, timed_out = run_dosbox(conf, timeout_s=t.timeout_s, stdout_log=LOGS_DIR / f"{t.name.upper()}.OUT")
    info = analyze_log(log_path, err_path, timed_out)
    return {"name": t.name, "stage": 2, "group": t.group, "worker_id": worker_id, "dosbox_rc": rc, "seconds": round(dt, 2), **info}


def build_targets_parallel(targets: list[Target], max_workers: int) -> tuple[float, list[dict]]:
    pool_q: queue.Queue[int] = queue.Queue()
    for i in range(max_workers):
        pool_q.put(i)

    def _run(t: Target) -> dict:
        wid = pool_q.get()
        try:
            res = build_one_target(t, wid)
            print(f"  [{res['status']:7s}] w{wid} {t.name:10s} {res['seconds']:6.2f}s errs={res['error_count']}", flush=True)
            return res
        finally:
            pool_q.put(wid)

    t0 = time.monotonic()
    ordered = sorted(targets, key=lambda x: -x.timeout_s)  # longest-first scheduling
    with concurrent.futures.ThreadPoolExecutor(max_workers=max_workers) as ex:
        results = list(ex.map(_run, ordered))
    return time.monotonic() - t0, sorted(results, key=lambda r: (r["group"], r["name"]))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", choices=["prep", "1", "2", "all"], default="all")
    ap.add_argument("--only", help="Comma-separated target names")
    ap.add_argument("--workers", type=int, default=MAX_WORKERS)
    args = ap.parse_args()

    ensure_prerequisites()
    s1_t = s2_t = 0.0
    all_res: list[dict] = []
    if args.only:
        sync_stage1_artifacts()
        names = [n.strip() for n in args.only.split(",") if n.strip()]
        s2_t, all_res = build_targets_parallel([ALL_TARGETS[n] for n in names], min(args.workers, len(names)))
    else:
        if args.stage in ("1", "all"):
            s1_t, r1 = build_stage1()
            all_res.extend(r1)
        if args.stage in ("2", "all"):
            sync_stage1_artifacts()
            s2_t, r2 = build_targets_parallel(STAGE2_TARGETS, args.workers)
            all_res.extend(r2)

    REPORT_PATH.write_text(json.dumps({"stage1_seconds": round(s1_t, 2), "stage2_seconds": round(s2_t, 2), "results": {r["name"]: r for r in all_res}}, indent=2))
    print(f"Stage 1: {s1_t:.2f}s | Stage 2: {s2_t:.2f}s | Total: {s1_t + s2_t:.2f}s")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
```

### Run It
```bash
python3 ./win31-build/build_win31_parallel.py --stage all --workers 8
```

### Build Retail Kernels (Sequentially) & `MMSOUND.DRV`
After Stage 2, confirm both retail kernels exist in `core/kernel/retail2/KRNL286.EXE` and `core/kernel/retail3/KRNL386.EXE`. If either is missing, build them **one at a time** (not concurrently):

```dos
cd \WIN31\CORE\KERNEL
xmsmake /i 286P=1 DEST=RETAIL2 A1FLAGS="-DPROTECTMODE" CFLAGS= BREAK=
xmsmake /i 386P=1 DEST=RETAIL3 A1FLAGS="-DPROTECTMODE -DPM386" CFLAGS=-DPM386 BREAK=
```

Build `MMSOUND.DRV` from `D:\SONIC\MMSOUND` (using `INCLUDE=D:\SONIC\DDK;D:\SONIC\MMSYSTEM;D:\SONIC\RINC;D:\SONIC\INC;D:\WIN31\CORE\INC;D:\WIN31\DEV\INC`):

```dos
cd \SONIC\MMSOUND
xmsmake /i DEBUG=NO mmsound.drv
rc -r -z mmsound.rc
link /NOPACK/NOD/NOE/MAP/ALIGN:16 libinit+mmsound+utils+mdd_core+sound,mmsound.drv,mmsound.map,libw,mmsound.def;
rc -t mmsound.res mmsound.drv
```

---

## Per-Target Stage 2 Timing Table (Measured, 8 Workers)

| Group | Target | Time | Status | Group | Target | Time | Status |
| --- | --- | ---: | --- | --- | --- | ---: | --- |
| `core` | `dosx` | 2.98s | OK | `apps` | `setup` | 53.31s | OK |
| `core` | `fonts` | 1.21s | OK | `apps` | `sysedit` | 3.03s | OK |
| `core` | `gdi` | 42.16s | OK | `apps` | `terminal` | 3.03s | OK |
| `core` | `grabbers` | 3.64s | OK | `apps` | `tutor` | 13.62s | OK |
| `core` | `kernel` | 35.17s | OK | `apps` | `write` | 34.65s | OK |
| `core` | `lang` | 2.27s | OK | `drivers` | `comm` | 1.80s | OK |
| `core` | `shell` | 44.21s | OK | `drivers` | `display` | 61.95s | OK |
| `core` | `system` | 1.46s | OK | `drivers` | `dosdrv` | 2.31s | OK |
| `core` | `user` | 2.35s | OK | `drivers` | `keyboard` | 3.88s | OK |
| `core` | `winoldap` | 1.46s | OK | `drivers` | `mouse` | 4.24s | OK |
| `apps` | `calc` | 4.01s | OK | `drivers` | `network` | 4.60s | OK |
| `apps` | `calendar` | 8.20s | OK | `drivers` | `power` | 3.17s | OK |
| `apps` | `cardfile` | 8.17s | OK | `drivers` | `printers` | 94.29s | OK |
| `apps` | `charmap` | 2.34s | OK | `win386` | `cpwin386` | 7.66s | OK |
| `apps` | `clipbrd` | 2.85s | OK | `win386` | `pifedit` | 5.01s | OK |
| `apps` | `clock` | 2.56s | OK | `win386` | `win386d` | 38.99s | OK |
| `apps` | `games` | 10.21s | OK | `win386` | `win386r` | 34.40s | OK |
| `apps` | `notepad` | 4.34s | OK | `win386` | `winmem32` | 1.51s | OK |
| `apps` | `packager` | 5.06s | OK | `sdk` | `msd` | 18.39s | OK |
| `apps` | `pbrush` | 2.75s | OK | `sdk` | `sherlock` | 2.86s | OK |
| `apps` | `recorder` | 2.61s | OK | `help` | `help` | 15.97s | OK |

> Note: Timings shown reflect the final clean `[OK]` run for each target (using `xmsmake /i` on the 17 targets affected by `DEL`/`ERASE`/`CONVDLL` exit code 1, which reused already-compiled `.OBJ` files from the initial `113.10s` pass). Even from a cold tree, longest-first scheduling completes Stage 2 in roughly **~2–3 minutes** on 8 workers.

---

## Assembling & Booting Your Freshly Compiled Windows 3.1

### 1. Build `WIN.COM`
```bash
cat ./win31-build/d/WIN31/core/winoldap/setup/WIN.CNF \
    ./win31-build/d/WIN31/core/winoldap/setup/VGALOGO.LGO \
    ./win31-build/d/WIN31/core/winoldap/setup/logo/VGALOGO.RLE \
  > ./win31-build/run/WINDOWS/WIN.COM
```

### 2. Populate `run/WINDOWS/` and `run/WINDOWS/SYSTEM/`
- **`WINDOWS\SYSTEM\`:** `KRNL386.EXE` (from `core/kernel/retail3`), `KRNL286.EXE` (from `core/kernel/retail2`), `DOSX.EXE` (`core/dosx/retail`), `GDI.EXE` (`core/gdi/retail`), `USER.EXE` (`core/user/retail`), `WIN386.EXE` (`win386r`), `WINOA386.MOD`, `WINOLDAP.MOD`, `DSWAP.EXE`, `WSWAP.EXE`, `SYSTEM.DRV`, `VGA.DRV`, `SUPERVGA.DRV`, `KEYBOARD.DRV` (copied from `KBD.DRV`), `KBDUS.DLL`, `MOUSE.DRV` (`drivers/mouse/801`), `COMM.DRV`, `MMSOUND.DRV`, `VGACOLOR.2GR`, `VGA.3GR`, `VGADIB.3GR`, `VGA30.3GR`, `SHELL.DLL`, `MAIN.CPL`, `COMMDLG.DLL`, `DDEML.DLL`, `OLECLI.DLL`, `OLESVR.DLL`, `VER.DLL`, `TOOLHELP.DLL`, `LZEXPAND.DLL`, `LANGENG.DLL`, `CPWIN386.CPL`, `WINMEM32.DLL`, all built `.FON` files, plus static `.TTF`/`.FOT` and `MORICONS.DLL`.
- **`WINDOWS\`:** `WIN.COM`, `PROGMAN.EXE`, `WINFILE.EXE`, `TASKMAN.EXE`, `CONTROL.EXE`, `PRINTMAN.EXE`, `CALC.EXE`, `CALENDAR.EXE`, `CARDFILE.EXE`, `CHARMAP.EXE`, `CLIPBRD.EXE`, `CLOCK.EXE`, `NOTEPAD.EXE`, `PACKAGER.EXE`, `PBRUSH.EXE` (+ `.DLL`), `RECORDER.EXE` (+ `.DLL`), `SYSEDIT.EXE`, `TERMINAL.EXE`, `WINTUTOR.EXE`, `WRITE.EXE`, `SOL.EXE`, `WINMINE.EXE`, `PIFEDIT.EXE`, `WINVER.EXE`, `DRWATSON.EXE`, `*.SCR`, `*.HLP`, and static `*.BMP` wallpapers.

### 3. Minimal Configuration Files (use CRLF line endings)

**`WINDOWS\SYSTEM.INI`**
```ini
[boot]
shell=progman.exe
network.drv=
language.dll=
sound.drv=mmsound.drv
comm.drv=comm.drv
keyboard.drv=keyboard.drv
system.drv=system.drv
386grabber=vga.3gr
oemfonts.fon=vgaoem.fon
286grabber=vgacolor.2gr
fixedfon.fon=vgafix.fon
fonts.fon=vgasys.fon
display.drv=vga.drv
mouse.drv=mouse.drv
drivers=

[keyboard]
subtype=
type=4
keyboard.dll=
oemansi.bin=

[386Enh]
display=*vddvga
keyboard=*vkd
mouse=*vmd
network=*vnetbios, *dosnet
ebios=*ebios
woafont=dosapp.fon
EGA80WOA.FON=EGA80WOA.FON
EGA40WOA.FON=EGA40WOA.FON
CGA80WOA.FON=CGA80WOA.FON
CGA40WOA.FON=CGA40WOA.FON
device=*vpicd
device=*vtd
device=*reboot
device=*vdmad
device=*vsd
device=*v86mmgr
device=*pageswap
device=*dosmgr
device=*vmpoll
device=*wshell
device=*BLOCKDEV
device=*PAGEFILE
device=*vfd
device=*parity
device=*biosxlat
device=*vcd
device=*vmcpd
device=*combuff
local=CON
FileSysChange=off
Paging=off
```

**`WINDOWS\WIN.INI`**
```ini
[windows]
spooler=yes
load=
run=SOL.EXE WINMINE.EXE
Beep=yes
NullPort=None
Programs=com exe bat pif
BorderWidth=3

[Desktop]
Pattern=(None)
Wallpaper=(None)
TileWallpaper=1

[fonts]
Arial (TrueType)=ARIAL.FOT
Arial Bold (TrueType)=ARIALBD.FOT
Courier New (TrueType)=COUR.FOT
Times New Roman (TrueType)=TIMES.FOT
Symbol (TrueType)=SYMBOL.FOT
MS Sans Serif 8,10,12,14,18,24 (VGA res)=SSERIFE.FON
Courier 10,12,15 (VGA res)=COURE.FON
MS Serif 8,10,12,14,18,24 (VGA res)=SERIFE.FON
Symbol 8,10,12,14,18,24 (VGA res)=SYMBOLE.FON
Small Fonts (VGA res)=SMALLE.FON
```

**`WINDOWS\PROGMAN.INI`**
```ini
[Settings]
Window=40 30 600 430 1
SaveSettings=1
AutoArrange=1
MinOnRun=0
Order=
```

### 4. Boot in `dosbox-x`
```ini
[sdl]
output=surface
windowresolution=640x480
autolock=false

[dosbox]
memsize=32
machine=svga_s3

[cpu]
core=normal
cputype=pentium
cycles=max

[dos]
xms=true
ems=false
umb=true
files=100
ver=6.22
environment size=4096

[autoexec]
mount c ./win31-build/run
c:
set PATH=Z:\;C:\WINDOWS;C:\WINDOWS\SYSTEM
set TEMP=C:\TMP
set TMP=C:\TMP
cd \WINDOWS
WIN /3
```
- **Standard Mode:** run `WIN /S` (uses `DOSX.EXE` + `KRNL386.EXE` + `VGA.DRV`).
- **386 Enhanced Mode:** run `WIN /3` (uses `WIN386.EXE` + built-in VxDs `VMM`, `VDDVGA`, `VMD`, `DOSMGR`, `V86MMGR`, `PAGEFILE`; verified showing `386 Enhanced Mode Windows Version 3.10` in `WINVER.EXE`).
- **Headless PNG capture:** launch under `Xvfb :95 -screen 0 1024x768x24`, locate the window with `xdotool search --onlyvisible --class dosbox`, capture via `import -window "$WID" shot.png`, and crop the 17px `dosbox-x` menu bar (`magick shot.png -crop 640x480+0+17 +repage shot.png`) for a pure `640×480` framebuffer.

---

## Booting in QEMU/KVM (Bootable FAT16 Image with FreeDOS or MS-DOS)

Unlike `dosbox-x` (which provides its own built-in DOS kernel and XMS manager), **QEMU/KVM requires a real DOS kernel** inside a partitioned disk image. You can build a **100% open-source, unprivileged (zero `sudo`) bootable 64 MiB MBR + FAT16 image** using **FreeDOS Kernel 2046 (386 FAT16)** + **FreeCOM** + **HIMEMX 3.38**, or substitute your own MS-DOS 6.22 boot files.

### Verified Compatibility Matrix (QEMU/KVM, `-m 32 -cpu pentium -vga std`)

| DOS / XMS Stack | Mode | Result | Measured Cold-Boot Time |
| --- | --- | --- | ---: |
| **FreeDOS 2046** (`ke2046_386f16`) + `HIMEMX 3.38` (`/METHOD:FAST /X2MAX32 /NUMHANDLES=64`) + `XMSA20FX.COM` | **`WIN /S` (Standard Mode)** | **Full 640×480 16-color VGA desktop (`Solitaire` + `Minesweeper`)** | **3.68s** (first `640×480` frame at **2.87s**) |
| **FreeDOS 2046** + `HIMEMX 3.38` + `XMSA20FX.COM` | **`WIN /3` (386 Enhanced Mode)** | **Reaches 640×480 `Microsoft Windows Version 3.1` splash screen**, then stalls before Program Manager *(tested with `EMMExclude=C000-EFFF`, `InDOSPolling=TRUE`, `VirtualHDIRQ=false`, and `/D:FSVX`)* | **2.87s** to splash |
| **FreeDOS 2043** (`x86BOOT.img`) + `HIMEMX 3.38` | `WIN /3` | Fails with `ERROR: Unsupported MS-DOS version.` (use kernel **2046+**) | — |
| **FreeDOS 2046** + 1992 Microsoft `HIMEM.SYS` | `WIN /S` | Traps in KVM real-mode emulation (`KVM internal error`, `A20=0`, `CS=9d57:ffff`) | — |
| **`dosbox-x`** (built-in DOS 6.22 + XMS) | **`WIN /S` & `WIN /3`** | **Both modes boot cleanly to full 640×480 desktop** (`WINVER` reports `386 Enhanced Mode Windows Version 3.10`) | ~3–5s |

### Why FreeDOS + `HIMEMX 3.38` Needs the 120-Byte `XMSA20FX.COM` Shim

Diagnostic tracing against `DXBOOT.ASM` (`SetupHimemDriver`) revealed why Windows 3.1 Standard Mode initially exits with `Cannot start Windows in standard mode. Make sure you have installed HIMEM.SYS`:

1. `DOSX.EXE` calls XMS functions `5` (`local enable A20`), `7` (`query A20`), and `6` (`local disable A20`), and aborts if function `6` returns `AX=0`.
2. Under FreeDOS 2046 + `FreeCom XMS_Swap` + `HIMEMX 3.38`, `a20_locks` is already non-zero, so `XMS 06h` returns `AX=0000h, BL=94h` (*"A20 still enabled"*).
3. Installing a 120-byte open-source TSR (`XMSA20FX.COM`, built with `nasm`) that hooks `INT 2Fh/4310h` with the standard 5-byte XMS hook header (`jmp short +3; nop; nop; nop`) and translates **only** `AH=06h + AX=0 + BL=94h` → `AX=1, BL=0` lets `WIN /S` boot straight to the desktop on real KVM in **3.68s** (and lets `WIN /3` pass XMS init cleanly).

### Additional Host Tools (KVM Image Only)
- `qemu-system-i386`, `sfdisk`, `mtools` (`mformat`, `mcopy`, `mmd`, `mtype`), `nasm`, `syslinux` (`/usr/share/syslinux/mbr.bin`)
- Official open-source FreeDOS archives placed in `./win31-build/freedos/`:
  - `FD14-FloppyEdition.zip` → extract `144m/x86BOOT.img` (provides `COMMAND.COM`, `FDAPM.COM`, `MEM.EXE`, and FreeDOS boot sector installer)
  - `ke2046_386f16.zip` (FreeDOS Kernel 2046, 386, FAT16 + `SYS.COM`)
  - `HimemX338.zip` (`HIMEMX.EXE` 3.38)

### Build the Bootable 64 MiB FAT16 Image
1. Create a 64 MiB raw disk (`130 × 16 × 63 × 512 = 67,092,480` bytes) with `sfdisk` (single bootable FAT16 partition `type=6` starting at sector `63`).
2. Write `/usr/share/syslinux/mbr.bin` (first 440 bytes) to sector `0`.
3. Format partition 1 as FAT16 using `mformat -i win31-freedos.img@@32256 -h 16 -s 63 -t 129 -H 63 -v WIN31FD ::`.
4. Copy `KERNEL.SYS` (2046 386 FAT16), `COMMAND.COM`, `HIMEMX.EXE`, `FDAPM.COM`, `MEM.EXE`, `XMSA20FX.COM`, `FDCONFIG.SYS`, `AUTOEXEC.BAT`, and your compiled `WINDOWS\` + `WINDOWS\SYSTEM\` directories using `mmd` / `mcopy`.
5. Boot a temporary copy of `x86BOOT.img` in headless QEMU/KVM for ~2 seconds to run `SYS.COM C: /BOOTONLY` followed by `FDAPM.COM POWEROFF`, installing the genuine FreeDOS FAT16 VBR (`OEM=FRDOS5.1`).

Using the accompanying `make_kvm_image.py`:

```bash
WIN31_BUILD_ROOT=./win31-build python3 ./win31-build/make_kvm_image.py \
  --mode /S \
  --run "SOL.EXE WINMINE.EXE" \
  --output ./win31-build/win31-freedos.img
```

### Recommended `FDCONFIG.SYS` & `AUTOEXEC.BAT`

**`FDCONFIG.SYS`**
```dos
DEVICE=C:\FDOS\HIMEMX.EXE /METHOD:FAST /X2MAX32 /NUMHANDLES=64
DOS=HIGH
FILES=60
BUFFERS=30
STACKS=9,256
LASTDRIVE=Z
SHELL=C:\COMMAND.COM C:\ /E:1024 /P
```

**`AUTOEXEC.BAT`**
```dos
@echo off
SET PATH=C:\;C:\FDOS;C:\WINDOWS;C:\WINDOWS\SYSTEM
SET TEMP=C:\TMP
SET TMP=C:\TMP
C:\FDOS\XMSA20FX.COM
CD C:\WINDOWS
WIN /S
```

### Launch in QEMU/KVM

**Interactive desktop window:**
```bash
qemu-system-i386 -enable-kvm -machine pc -cpu pentium -m 32 \
  -vga std -nic none \
  -drive file=./win31-build/win31-freedos.img,format=raw,if=ide,index=0,aio=threads \
  -boot c
```

**Headless with QMP screenshot capture:**
```bash
qemu-system-i386 -enable-kvm -machine pc -cpu pentium -m 32 \
  -vga std -nic none -display none \
  -qmp unix:./qmp_win31.sock,server,nowait \
  -drive file=./win31-build/win31-freedos.img,format=raw,if=ide,index=0,aio=threads \
  -boot c
```
Send `{"execute":"qmp_capabilities"}` then `{"execute":"screendump","arguments":{"filename":"shot.ppm"}}`, and convert with `magick shot.ppm shot.png`. *(Always terminate QEMU and remove the `.sock` when finished; use `aio=threads`, never `io_uring`, for small raw DOS images.)*

*(Tip: If you want full **386 Enhanced Mode (`WIN /3`)** under QEMU/KVM, substitute a user-supplied MS-DOS 6.22 boot sector, `IO.SYS`/`MSDOS.SYS`/`COMMAND.COM`, and `HIMEM.SYS` in place of FreeDOS.)*

---

## Credits
Inspired by community documentation on building the 1992 Windows 3.1 source tree (especially `jaronpolo`'s original MS-DOS/86Box build notes). Adapting the pipeline to host-mounted parallel headless `dosbox-x` workers cuts turnaround from hours to minutes while keeping the entire build reproducible from a single Python script.
