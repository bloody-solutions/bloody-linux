@echo off
cd /d "%~dp0"
if not exist "build\bloody-linux.img" (
    echo Run make disk on x86-64 Linux, then copy bloody-linux.img into build.
    exit /b 1
)
echo Bloody Linux live session. Changes disappear at shutdown.
qemu-system-x86_64.exe -machine pc -cpu max -m 256M -display none -nic none -serial stdio -monitor none -drive file=build/bloody-linux.img,if=ide,format=raw,snapshot=on -boot c
if errorlevel 1 pause
