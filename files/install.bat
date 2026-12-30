mkdir \run
mkdir \run\WINDOWS
mkdir \run\WINDOWS\SYSTEM

copy *.ini \run\WINDOWS

cd win31

copy core\kernel\retail3\KRNL386.EXE \run\WINDOWS\SYSTEM
copy core\kernel\retail2\KRNL286.EXE \run\WINDOWS\SYSTEM
copy core\dosx\retail\DOSX.EXE \run\WINDOWS\SYSTEM
copy core\gdi\retail\GDI.EXE \run\WINDOWS\SYSTEM
copy core\user\retail\USER.EXE \run\WINDOWS\SYSTEM

copy win386r\WIN386.EXE \run\WINDOWS\SYSTEM
copy win386r\WINOA386.MOD \run\WINDOWS\SYSTEM

copy core\winoldap\woa286rm\WINOLDAP.MOD
copy core\winoldap\swapper\DSWAP.EXE
copy core\winoldap\swapper\WSWAP.EXE

copy core\system\SYSTEM.DRV \run\WINDOWS\SYSTEM
copy drivers\display\4plane\vga\VGA.DRV \run\WINDOWS\SYSTEM
copy drivers\display\4plane\svga\SUPERVGA.DRV \run\WINDOWS\SYSTEM
copy drivers\keyboard\KBD.DRV \run\WINDOWS\SYSTEM\KEYBOARD.DRV
copy drivers\keyboard\tables\KBDUS.DLL \run\WINDOWS\SYSTEM
copy drivers\mouse\801\MOUSE.DRV \run\WINDOWS\SYSTEM
copy drivers\comm\COMM.DRV \run\WINDOWS\SYSTEM

copy core\winoldap\grabbers\vga\vgacolor\VGACOLOR.2GR \run\WINDOWS\SYSTEM
copy win386r\VGA.3GR \run\WINDOWS\SYSTEM
copy win386r\VGADIB.3GR \run\WINDOWS\SYSTEM
copy win386r\VGA30.3GR \run\WINDOWS\SYSTEM

copy core\shell\library\SHELL.DLL \run\WINDOWS\SYSTEM
copy core\shell\control\MAIN.CPL \run\WINDOWS\SYSTEM
copy sdk\commdlg\COMMDLG.DLL \run\WINDOWS\SYSTEM
copy sdk\ddeml\retail\DDEML.DLL \run\WINDOWS\SYSTEM
copy sdk\ole\client\retail\OLECLI.DLL \run\WINDOWS\SYSTEM
copy sdk\ole\server\retail\OLESVR.DLL \run\WINDOWS\SYSTEM
copy sdk\ver\VER.DLL \run\WINDOWS\SYSTEM

copy core\debug\toolhelp\TOOLHELP.DLL  \run\WINDOWS\SYSTEM
copy core\lz\lzexpand\LZEXPAND.DLL \run\WINDOWS\SYSTEM

copy core\language\LANGENG.DLL \run\WINDOWS\SYSTEM
copy win386r\w386cpl\CPWIN386.CPL \run\WINDOWS\SYSTEM
copy win386r\winmem32\WINMEM32.DLL  \run\WINDOWS\SYSTEM

copy win386r\*.FON \run\WINDOWS\SYSTEM
copy dev\windows\*.FOT \run\WINDOWS\SYSTEM
copy core\fonts\truetype\*.TTF \run\WINDOWS\SYSTEM
copy dev\windows\MORICONS.DLL \run\WINDOWS\SYSTEM

copy core\fonts\system\vga\VGASYS.FON  \run\WINDOWS\SYSTEM
copy core\fonts\system\ega\EGASYS.FON  \run\WINDOWS\SYSTEM
copy core\fonts\system\cga\CGASYS.FON  \run\WINDOWS\SYSTEM

copy core\fonts\fixed\vga\*.FON \run\WINDOWS\SYSTEM
copy core\fonts\fixed\ega\*.FON \run\WINDOWS\SYSTEM
copy core\fonts\fixed\cga\*.FON \run\WINDOWS\SYSTEM

copy core\fonts\serif\*.FON \run\WINDOWS\SYSTEM
copy core\fonts\sserif\*.FON \run\WINDOWS\SYSTEM
copy core\fonts\cour\*.FON \run\WINDOWS\SYSTEM
copy core\fonts\symbol\SYMBOLE.FON \run\WINDOWS\SYSTEM
copy core\fonts\preview\vga\SMALLE.FON \run\WINDOWS\SYSTEM

copy core\fonts\*\*.FON \run\WINDOWS\SYSTEM


copy \sonic\31\dev\windows\MMSOUND.DRV \run\WINDOWS\SYSTEM


cd \win31

copy core\shell\progman\PROGMAN.EXE \run\WINDOWS
copy core\shell\winfile\lfn\WINFILE.EXE \run\WINDOWS
copy core\shell\taskman\TASKMAN.EXE \run\WINDOWS
copy core\shell\cpl\CONTROL.EXE \run\WINDOWS
copy core\shell\printman\PRINTMAN.EXE \run\WINDOWS
copy apps\calc\CALC.EXE \run\WINDOWS
copy apps\calendar\CALENDAR.EXE \run\WINDOWS
copy apps\cardfile\CARDFILE.EXE \run\WINDOWS
copy apps\charmap\CHARMAP.EXE \run\WINDOWS
copy apps\clipbrd\CLIPBRD.EXE \run\WINDOWS
copy apps\clock\CLOCK.EXE \run\WINDOWS
copy apps\notepad\NOTEPAD.EXE \run\WINDOWS
copy apps\packager\PACKAGER.EXE \run\WINDOWS
copy apps\pbrush\PBRUSH.EXE \run\WINDOWS
copy apps\pbrush\PBRUSH.DLL \run\WINDOWS
copy apps\recorder\RECORDER.EXE \run\WINDOWS
copy apps\recorder\RECORDER.DLL \run\WINDOWS
copy apps\sysedit\SYSEDIT.EXE \run\WINDOWS
copy apps\terminal\TERMINAL.EXE \run\WINDOWS
copy apps\tutor\WINTUTOR.EXE \run\WINDOWS
copy apps\write\WRITE.EXE \run\WINDOWS
copy apps\games\sol\SOL.EXE \run\WINDOWS
copy apps\games\winmine\WINMINE.EXE \run\WINDOWS
copy win386r\pifedit\PIFEDIT.EXE \run\WINDOWS
copy apps\setup\winver\WINVER.EXE \run\WINDOWS
copy sdk\sherlock\DRWATSON.EXE \run\WINDOWS
copy core\shell\scrnsave\stars\*.scr \run\WINDOWS
copy core\shell\scrnsave\mystify\*.scr \run\WINDOWS
copy core\shell\scrnsave\marquee\*.scr \run\WINDOWS
copy core\shell\scrnsave\flywin\*.scr \run\WINDOWS
copy core\shell\scrnsave\default\*.scr \run\WINDOWS
copy help\*.HLP \run\WINDOWS
copy apps\wallpape\*.BMP \run\WINDOWS

cd \WIN31\core\winoldap\setup
copy /b WIN.CNF+VGALOGO.LGO+logo\VGALOGO.RLE \run\windows\WIN.COM
