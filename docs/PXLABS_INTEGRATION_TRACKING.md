# PXLABS Integration Tracking

## Baseline
- Upstream baseline tag: `v5.0.8`
- Local integration label: `PXLABS-v5.0.8-r1`
- Primary executable: `QGroundControl.exe`
- PXLABS alias executable: `PXLABS-GControl.exe`

## Integration Scope
- Added dedicated `System Settings` tool for drone app controls:
  - `PXLABS`
  - `Companion Control`
  - `Relay Control`
- Kept native QGC `Application Settings` available and unchanged in layout.
- Fly View additions:
  - Draggable camera switch panel (`Front`, `Bottom`, `Split F/B`, `Split B/F`)
  - Draggable power panel (`Companion Reboot/Shutdown`, `Relay Reboot/Shutdown`)
  - Confirmation dialog before all reboot/shutdown commands
  - Top toolbar `Wi-Fi Temp` indicator with periodic polling
  - `Reset Panels` action and persisted panel positions

## Video Configuration (Windows)
- Required CMake options:
  - `QGC_ENABLE_GST_VIDEOSTREAMING=ON`
  - `QGC_ENABLE_QT_VIDEOSTREAMING=ON`
  - `QGC_ENABLE_UVC=ON`
  - `PKG_CONFIG_EXECUTABLE=E:/gstreamer/1.0/msvc_x86_64/bin/pkg-config.exe`
- This ensures full Video Source options are available in:
  - `Application Settings > Video`

## Drone Command Bridge
- CLI script tracked in repo:
  - `tools/pxlabs_cli.py`
- Post-build deploy:
  - Copied next to executable as `pxlabs_cli.py`
- Added companion camera actions:
  - `camera-apply`
  - `camera-query`
  - `wifi-temp`
- Added config commands:
  - `config show`
  - `config set ...`

## UI Files Touched
- `src/QmlControls/SystemSettings.qml`
- `src/UI/AppSettings/PXLABSSettings.qml`
- `src/UI/AppSettings/CompanionControl.qml`
- `src/UI/AppSettings/RelayControl.qml`
- `src/FlightDisplay/FlyViewCustomLayer.qml`
- `src/UI/MainWindow.qml`

## Build Output Notes
- `QGroundControl.exe` is the canonical build artifact.
- `PXLABS-GControl.exe` is generated as an alias copy after build.
- Legacy `PX-GControl.exe` should be removed from `build/Release` to avoid confusion.

## Future Release Tracking
When rebasing to a new upstream tag:
1. Update `Baseline` section with the new upstream tag.
2. Create/update a local integration tag with format:
   - `PXLABS-v<upstream>-r<revision>`
3. Re-run full video-enabled configure and release build.
4. Smoke test:
   - Fly View camera panel buttons
   - Fly View power panel confirmation dialogs
   - System Settings pages
   - Application Settings > Video source list
