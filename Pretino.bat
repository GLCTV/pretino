@echo off
rem Porneste programul Pretino fara fereastra CMD: daca Git si Bun exista, deschide direct programul (ascuns, prin gui\Porneste-ascuns.vbs) si se inchide imediat.
rem Doar daca lipseste Git sau Bun ramane o fereastra pentru instalare, apoi porneste programul.
set "PATH=%USERPROFILE%\.bun\bin;%ProgramFiles%\Git\cmd;%PATH%"
where git >nul 2>nul || goto instalare
where bun >nul 2>nul || goto instalare
start "" wscript.exe //nologo "%~dp0gui\Porneste-ascuns.vbs"
exit

:instalare
chcp 65001 >nul
title Pretino - instalare componente
where git >nul 2>nul || winget install --id Git.Git -e --silent --accept-package-agreements --accept-source-agreements
where bun >nul 2>nul || powershell -NoProfile -ExecutionPolicy Bypass -Command "irm bun.sh/install.ps1 | iex"
set "PATH=%USERPROFILE%\.bun\bin;%ProgramFiles%\Git\cmd;%PATH%"
where bun >nul 2>nul || (echo Nu am putut instala Bun. Vezi https://bun.sh & pause & exit /b 1)
start "" wscript.exe //nologo "%~dp0gui\Porneste-ascuns.vbs"
exit
