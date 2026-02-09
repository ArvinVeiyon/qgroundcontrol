# PXLABS Integration (Final Status)

## Current Tracking
- Upstream base tag: `v5.0.8`
- PXLABS tag: `PXLABS-v5.0.8-r1`
- Working branch: `qgc-v5.0.8-work`
- Current commit: `fbd832957`

## App Identity and Output
- Runtime app branding includes `PXLABS` in Fly View toolbar.
- Release binary in build output:
  - `build/Release/PXLABS-GControl.exe`
- CLI bridge deployed with app:
  - `build/Release/pxlabs_cli.py`
- Canonical build target remains `QGroundControl.exe` internally for CMake install/packaging flow.

## What Is Integrated
- Dedicated Drone App controls under `System Settings`:
  - `PXLABS`
  - `Connection Settings`
  - `Companion Control`
  - `Relay Control`
- Fly View overlays:
  - Camera panel (`Front`, `Bottom`, `Split F/B`, `Split B/F`) with drag support.
  - Power panel toggle with move support.
  - Power actions include confirmation dialogs.
- Toolbar:
  - Bold `PXLABS` label.
  - `Wi-Fi Temp` indicator polling through CLI.

## Video Configuration (Windows)
- Required CMake options:
  - `QGC_ENABLE_GST_VIDEOSTREAMING=ON`
  - `QGC_ENABLE_QT_VIDEOSTREAMING=ON`
  - `QGC_ENABLE_UVC=ON`
  - `PKG_CONFIG_EXECUTABLE=E:/gstreamer/1.0/msvc_x86_64/bin/pkg-config.exe`
- Expected result:
  - Full Video Source list visible in `Application Settings > Video`.

## Command Execution Model
- System Settings buttons execute through `PXLABSCommandRunner`.
- Command output panels show:
  - Executed command string
  - Output
  - Error
- Runner was updated to execute command + args directly (no `cmd /c` parsing), fixing Windows quoted-path issues.

## SSH Behavior
- `Companion -> Open SSH Terminal` and `Relay -> Open SSH Terminal` open Windows terminal SSH sessions.
- SSH terminal open no longer depends on saved keyring password.
- Password is still required for remote privileged actions (`reboot`, `shutdown`, service control, camera apply/query, etc.).

## CLI Configuration Safety
- `pxlabs_cli_cmd` is sanitized to valid format:
  - `python "<.../pxlabs_cli.py>"`
- Invalid or malformed values auto-fallback to default command.
- `PXLABS -> Test CLI` runs:
  - `config show`

## Key Files
- `src/QmlControls/SystemSettings.qml`
- `src/UI/AppSettings/PXLABSSettings.qml`
- `src/UI/AppSettings/ConnectionControl.qml`
- `src/UI/AppSettings/CompanionControl.qml`
- `src/UI/AppSettings/RelayControl.qml`
- `src/FlightDisplay/FlyViewCustomLayer.qml`
- `src/QmlControls/FlyViewToolBar.qml`
- `src/Utilities/PXLABSCommandRunner.h`
- `src/Utilities/PXLABSCommandRunner.cc`
- `tools/pxlabs_cli.py`

## Future Release Checklist
1. Rebase onto new upstream tag and update this file (`Current Tracking`).
2. Update integration tag with format `PXLABS-v<upstream>-r<revision>`.
3. Reconfigure + rebuild release with required video options.
4. Smoke-test:
   - Fly View camera buttons and split modes
   - Fly View power panel + confirmation dialogs
   - System Settings command output behavior
   - Companion/Relay SSH terminal launch
   - `Application Settings > Video` source list
