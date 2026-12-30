# Microsoft Windows 3.1 Leaked Source Code Builder

## About

This repository contain scripts that can be used to build Windows 3.1 from leaked source code.

This repository is suitable only with leaked source code that was published 2026-12-25 on Internet Archive.

## License

Files in this repository are licensed as Public Domain.

## Preparation

- Get MS DOS 6.22 and install it as usual on first disk/partition (C:\)
- Create second disk/partition (D:\) and put leaked sources on it.
Directories "DOS", "SONIC", "WIN31", "WINHELP" should be placed on root folder.
- Copy files from this repository "files" directiory to second disk/partition
- Boot a system
- Go to D:\ disk

    d:\

- Run init script:

    init

- Resart system

## Building

- Boot a system
- Go to D:\ disk

    d:\

- Run build script:

    make

- Go to root directory

    cd \

- Run install script

    install

## Running

- Go to \run\windows directory

    cd \run\windows

- Run launcher

    win.com

## Video

- https://www.youtube.com/watch?v=L_LMo2Paupk

## Screenshots

### Splash screen

![spash screen](img/splash.png)

### Desktop

![desktop](img/desktop.png)

### About

![about](img/about.png)

## MD5-checksums

- **Win31.cue:** 74b754ad7dd6a9f5db60e337f89ad04b
- **Win31.bin:** c4d42aec681cde0836b4788dffcd8640

## Links

### Sources

- https://archive.org/details/ibm-os2-v2.x-windows-3.1-source-code

### Build instructions

- https://gist.github.com/jaronpolo/2643bc0f156dfbb83908c6f9c86641cf
- https://gist.github.com/mrsaraiva/ecaeb578f66c3d7bbc3bc41f50dcc16c
