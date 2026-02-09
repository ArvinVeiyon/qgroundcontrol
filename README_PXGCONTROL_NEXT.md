PX-GControl Build Resume Notes

Status:
- Branch: qgc-v5.0.8-work
- QGC rebranded to: PX-GControl
- PXLABS pages added: PXLABS, Companion Control, Relay Control
- CLI bridge: pxlabs_cli.py (uses Drone_Control_v1.4 config + keyring)
- Post-build step copies pxlabs_cli.py next to the EXE

Required to continue:
1) Qt MSVC 2022 64-bit kit installed.
   Example path: E:\Qt\6.9.0\msvc2022_64
2) CMake installed:
   C:\Program Files\CMake\bin\cmake.exe
3) Ninja installed (PATH may need new shell).

Next steps (tomorrow):
1) Share Qt MSVC path.
2) Configure build (PowerShell):
   mkdir build
   cd build
   & "C:\Program Files\CMake\bin\cmake.exe" -G Ninja `
     -DCMAKE_PREFIX_PATH="E:\Qt\6.9.0\msvc2022_64" `
     -DCMAKE_BUILD_TYPE=Release `
     ..
3) Build:
   & "C:\Program Files\CMake\bin\cmake.exe" --build . --config Release

Result:
- EXE output should be PX-GControl.exe
- pxlabs_cli.py auto-copied to the same folder as the EXE

Notes:
- Keyring entries exist:
  Drone-Control / roz
  Drone-Control / vind-admin
