# Building Windows 3.1 from the leaked source

Recently, the source code to Windows 3.1 was leaked on the Internet Archive! This is a guide on how to build it. It assumes you already have the disc image (it's an easy find if you look hard enough.)

## What you need

- An emulator/VM running MS-DOS 6.22, as the build environment (well, you can use other setups, but this worked ok for me.) Do NOT use QEMU; you'll run into a copious amount of memory issues. 86Box, or another hardware-accurate emulator, is recommended.
- A recommended minimum of 500 MB of disk space
- Patience! Things may go wrong. Furthermore, on accurate hardware, this build CAN take UP TO five hours to complete.

## Set up the build machine

First thing you must do is make a second hard disk, as `D:`. We'll be copying:

- `WIN31\WIN31` to `D:\WIN31`
- `WIN31\SONIC` to `D:\SONIC`

Then, we need to edit `CONFIG.SYS`.

- load HIMEM - `DEVICE=C:\DOS\HIMEM.SYS`. Gives programs access to memory above 1MB, which the build tools need.
- set FILES handles to 80 - `FILES=80`. Lets up to 80 files be open at once, which is needed for compiling & linking open many files.
- set BUFFERS to 40 - `BUFFERS=40`. Sets aside 40 disk buffers in memory. Not really needed, but it speeds up disk accesses a little.
- choose the command interpreter, and give it 4KB for envars. `/P` keeps it loaded & runs `AUTOEXEC.BAT`. `SHELL=C:\DOS\COMMAND.COM C:\DOS\ /P /E:4096`. Needed because the 256 bytes (default) is far too small for the build's `PATH`, `LIB`, `INCLUDE`, etc.
- modify DOS=HIGH to DOS=HIGH,UMB to allow DOS to manage upper memory blocks.
- add DEVICE=C:\DOS\EMM386.EXE NOEMS on a new line to enable UMBs and disable EMS emulation.

## Create a dumb file that the build expects

For whatever reason, `BUILD.BAT` feeds a file containing a blank line to the `time` command. You need to create it.

```bat
md C:\BIN
md C:\BIN\BATCH
echo.> C:\BIN\BATCH\CR.TXT
```

(this creates `CR.TXT` containing a single blank line)

## Edit BUILD.BAT

I highly recommend keeping a copy of the original. Anyway - there are four edits to make.

**a.** Near the top, find `call setenv`. Delete the `echo Make sure you ssync...` line and the `pause` after it, and add this in their place:

```bat
rem setup drive mappings & temp file directories
set PRIDRIVE=D:
set SECDRIVE=D:
rem create C:\TMP if it doesn't exist
if not exist C:\TMP\NUL md C:\TMP
set TMP=C:\TMP
set TEMP=C:\TMP

rem find the real DOS COMMAND.COM before the old one in DEV\TOOLS
set path=C:\DOS;%path%

rem answer linker prompts with Enter so the build can't hang on one. if you leave this out, also remove "< D:\NL.TXT" in edit d
echo.> D:\NL.TXT
for %%i in (1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20) do echo.>> D:\NL.TXT

rem gather all libraries and headers into D:\WIN31\DEV
copy D:\SONIC\TOOLS\LIB\*.LIB D:\WIN31\DEV\LIB
copy D:\WIN31\SDK\COMMDLG\COMMDLG.H D:\WIN31\DEV\INC
copy D:\WIN31\SDK\COMMDLG\DLGS.H D:\WIN31\DEV\INC
copy D:\WIN31\SDK\COMMDLG\CDERR.H D:\WIN31\DEV\INC
copy D:\WIN31\SDK\OLE\CLIENT\OLE.H D:\WIN31\DEV\INC
copy D:\WIN31\CORE\DEBUG\TOOLHELP\TOOLHELP.H D:\WIN31\DEV\INC
copy D:\WIN31\CORE\DEBUG\TOOLHELP\TOOLHELP.INC D:\WIN31\DEV\INC
copy D:\WIN31\CORE\KERNEL\WINKERN.INC D:\WIN31\DEV\INC
copy D:\WIN31\CORE\KERNEL\TDB.INC D:\WIN31\DEV\INC
```

**b.** Under `:SSYNC`, delete the line that runs `c:\bin\tools\clean /q`.

**c.** Under `:toolhelp`, delete the line `in -ofvrc ""` (a source control command, which obviously we don't need here!).

**d.** Under `:BUILDIT`, change the `tee xmsmake` line. Remove `MIGRATE=1` (it publishes files through source control) & add the input redirect:

```bat
tee xmsmake PROJDRIVE=%drive% %app% < D:\NL.TXT >> %PRIDRIVE%\win31\logs\%app%.txt
```

^ that's a bit of a mouthful.

- `tee` is a small tool in the source tree that runs the command after it. Meaning that we can watch the output while it's also saved to the log!
- `< D:\NL.TXT` - once again, technically optional. But it feeds the blank lines in as typed input so that prompts that require keypresses don't keep waiting for one!
- `>> %PRIDRIVE%\win31\logs\%app%.txt` adds the output to the end of that component's log. ie `calc.txt`.

If `tee` seems to freeze the build, you can try removing it. It's an optional nice-to-have!


## And now, we build!

Hurrah! An easy step. Simply navigate to `D:\WIN31` and run:

```bat
build.bat BUILDALL
```

Any failures that occur are logged at `\WIN31\LOGS\LOGFILE.TXT`. Furthermore, the log for each failed component stays in the same folder.

The `readme`, `wallpape` and `3rdparty` steps won't build anything. Everything they do is for publishing files through src control, which we turned off by removing `MIGRATE=1` - so this is expected.

## Building the rest (optional)

Perhaps unsurprisingly, `BUILD.BAT` doesn't build _everything_ - so we'll do the rest manually. The paths assume DOS is in `C:\DOS`. If you've installed it to a different location or are using DOSBox, adjust these.

Some things (printer mini-drivers, `WIN87EM.DLL`, Registry Editor) have no source that I could find. As a result, they cannot be built.

### Multimedia (`SONIC`)

_Sonic_ is the codename for the multimedia bits - such as sound drivers, Media Player, Sound Recorder, the Sound Control Panel, and others.

```bat
d:
set path=D:\SONIC\TOOLS\BIN;C:\DOS
set lib=D:\SONIC\LIB;D:\SONIC\TOOLS\LIB
set include=D:\SONIC\INC;D:\SONIC\TOOLS\INC
set INIT=
set MAKE=
set MASM=
set CL=
set TMP=C:\
set DEBUG=NO
copy D:\SONIC\RINC\mmsysver.* D:\SONIC\INC
```
This points DOS at `SONIC`'s tools, libraries and headers, clears any leftover build settings from before, specifies a release build and copies the version files into place.

Anyway, now for compiling. Each folder gets built the same way, so make a tiny batch file called `D:\ONE.BAT` with these two lines:

```bat
cd \sonic\%1
D:\WIN31\DEV\TOOLS\XMSMAKE /a DEBUG=NO
```

Then run it for each folder. It's easier to do this with a simple for loop. The order of this does matter, as the first one installs headers the rest need.

```bat
for %d in (mmsystem timer\vtdapi vadlibd vsbd mmsound timer adlib sndblst1 sndblst2 speaker) do call \one.bat %d
for %d in (mpu401 mciwave mciseq mcicda mcipionr cpl\drivers cpl\midi cpl\sound soundrec mplayer) do call \one.bat %d
```

(In a batch file, write `%%d`.)

`XMSMAKE` must be  used here, as with plain `NMAKE` the compiler tends to run out of memory on `MMSYSTEM`.

Unfortunately, `MPU401` fails at the very last step, as it looks for the wrong resource file name. Finish it by hand.

```bat
cd \sonic\mpu401
rc -t -30 mpu401.res mpu401.drv
copy mpu401.drv ..\bin
```

### Memory drivers & `XMSMMGR.EXE`

Copy `WIN31\DOS` to `D:\DOS` first.
Then point DOS to the following paths, clear leftover assembler & compiler options, and put temporary files in C:\. Then build.
```bat
d:
set path=D:\DOS\TOOLS\BIN;C:\DOS
set init=D:\DOS\TOOLS\BIN
set lib=D:\DOS\TOOLS\LIB
set include=D:\DOS\TOOLS\INCLUDE
set MASM=
set CL=
set TMP=C:\
cd \dos\dev\himem
D:\WIN31\DEV\TOOLS\XMSMAKE /a
D:\WIN31\DEV\TOOLS\XMSMAKE /a xmsmmgr.exe
cd \dos\dev\emm386
D:\WIN31\DEV\TOOLS\XMSMAKE /a
cd \dos\dev\ramdrive
D:\WIN31\DEV\TOOLS\XMSMAKE /a
```
Again, be sure to use `XMSMAKE`.

### DOS mouse drivers (`MOUSE.COM` & `MOUSE.SYS`)

For whatever reason, the makefile's release targets miss a version switch (namely `/DV820`) that the code needs, so we'll assemble these drivers by hand. 

Also - like before, you'll need `WIN31\DOS` copied to `D:\DOS`.

```bat
d:
cd \win31\drivers\mouse\spag
set path=D:\DOS\TOOLS\BIN;C:\DOS
set include=D:\DOS\TOOLS\INCLUDE;D:\WIN31\CORE\INC
set MASM=/Mx /t /DCOMFILE /DLCD /DV820 /DV820A
for %f in (entry mousevar mouse function newfunc local isr cursor setmasks egaint10) do masm %f.asm;
for %f in (sprite2 video7 init parse mouseini hpinit isr2 hpbios writeini mousestr) do masm %f.asm;
link @mouse.lrf
exe2bin entry mouse.com
```
Repeat this for `MOUSE.SYS`. It's the same, but without `/DCOMFILE`.

```bat
set MASM=/Mx /t /DLCD /DV820 /DV820A
for %f in (entry mousevar mouse function newfunc local isr cursor setmasks egaint10) do masm %f.asm;
for %f in (sprite2 video7 init parse mouseini hpinit isr2 hpbios writeini mousestr) do masm %f.asm;
link @mouse.lrf
exe2bin entry mouse.sys
set MASM=
```

(In a batch file, be sure to write `%%f`.)

Annoyingly, `LINK` warns about there being no stack segment. This doesn't matter though. 

The HP drivers do not build. It would appear that they haven't been kept up with the rest of the mouse code. Building them requires edits to the source code, which I don't want to cover here.

### `MONOUMB2.386`
This is a small worakaround driver for third-party memory managers. It essentially stops Windows from claiming unused monchrome display memory, so the memory manager can use it as upper memory.
I don't know why it's not built by the main build script, but my best guess is that it's left out due to being an optional workaround for other companies' memory managers.
```bat
d:
cd \win31\win386r\vxd\monoumb2
set path=D:\WIN31\WIN386R\TOOLS;C:\DOS
set INCLUDE=D:\WIN31\WIN386R\INCLUDE
nmake
```

todo: add making install media & compiling Windows Help