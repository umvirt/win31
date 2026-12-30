d:
cd \win31\drivers\mouse\spag
set path=D:\DOS\TOOLS\BIN;C:\DOS
set include=D:\DOS\TOOLS\INCLUDE;D:\WIN31\CORE\INC
set MASM=/Mx /t /DLCD /DV820 /DV820A
for %%f in (entry mousevar mouse function newfunc local isr cursor setmasks egaint10) do masm %%f.asm;
for %%f in (sprite2 video7 init parse mouseini hpinit isr2 hpbios writeini mousestr) do masm %%f.asm;
link @mouse.lrf
exe2bin entry mouse.sys
set MASM=
