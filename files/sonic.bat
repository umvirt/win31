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

for %%d in (mmsystem timer\vtdapi vadlibd vsbd mmsound timer adlib sndblst1 sndblst2 speaker) do call \one.bat %%d
for %%d in (mpu401 mciwave mciseq mcicda mcipionr cpl\drivers cpl\midi cpl\sound soundrec mplayer) do call \one.bat %%d

cd \sonic\mpu401
rc -t -30 mpu401.res mpu401.drv
copy mpu401.drv ..\bin

