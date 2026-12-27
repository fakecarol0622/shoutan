@echo off
rem 双击这个文件直接开始游戏：用本机的 Godot 运行本工程，不打开编辑器。
set "GODOT=D:\Software\Godot_v4.7.1-stable_win64.exe\godot.exe"
if not exist "%GODOT%" set "GODOT=godot"
start "" "%GODOT%" --path "%~dp0."
