/****************************************************************************
 *
 * (c) 2009-2024 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.ScreenTools

SettingsPage {
    id: companionPage

    readonly property string _defaultCliCmd: "python \"" + QGroundControl.appDirPath + "/pxlabs_cli.py\""

    property string _cliCmd: ""
    property string _lastCommand: ""
    property bool _swapCameras: false
    property string _cameraDevice: "/dev/video0"
    property string _cameraResolution: "1920x1080"
    property string _cameraFps: "60"
    property string _cameraFormat: "MJPG"

    Component.onCompleted: {
        _cliCmd = _sanitizeCliCmd(QGroundControl.loadGlobalSetting("pxlabs_cli_cmd", _defaultCliCmd))
        _swapCameras = QGroundControl.loadBoolGlobalSetting("pxlabs_camera_swap", false)
        _cameraDevice = QGroundControl.loadGlobalSetting("pxlabs_camera_device", "/dev/video0")
        _cameraResolution = QGroundControl.loadGlobalSetting("pxlabs_camera_resolution", "1920x1080")
        _cameraFps = QGroundControl.loadGlobalSetting("pxlabs_camera_fps", "60")
        _cameraFormat = QGroundControl.loadGlobalSetting("pxlabs_camera_format", "MJPG")
    }

    function _cmd(args) {
        return _cliCmd + " " + args
    }

    function _sanitizeCliCmd(rawCmd) {
        let cmd = (rawCmd || "").trim()
        if (cmd.length === 0) {
            cmd = _defaultCliCmd
        }
        cmd = cmd.replace(/\\"/g, "\"")
        const validFormat = /^python\s+"[^"]*pxlabs_cli\.py"$/.test(cmd)
        if (!validFormat) {
            cmd = _defaultCliCmd
        }
        if (cmd !== _cliCmd) {
            QGroundControl.saveGlobalSetting("pxlabs_cli_cmd", cmd)
        }
        return cmd
    }

    function _q(value) {
        return "\"" + (value || "").replace(/"/g, "\\\"") + "\""
    }

    function _run(args) {
        _lastCommand = _cmd(args)
        QGroundControl.pxlabsRunner.run(_lastCommand)
    }

    function _saveCameraDefaults() {
        QGroundControl.saveBoolGlobalSetting("pxlabs_camera_swap", _swapCameras)
        QGroundControl.saveGlobalSetting("pxlabs_camera_device", _cameraDevice)
        QGroundControl.saveGlobalSetting("pxlabs_camera_resolution", _cameraResolution)
        QGroundControl.saveGlobalSetting("pxlabs_camera_fps", _cameraFps)
        QGroundControl.saveGlobalSetting("pxlabs_camera_format", _cameraFormat)
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Companion Camera Settings")

        QGCLabel {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: qsTr("Camera switch and split-view controls are available in Fly View. Configure companion camera defaults here.")
        }

        QGCCheckBox {
            text: qsTr("Swap Cameras")
            checked: _swapCameras
            onClicked: {
                _swapCameras = checked
                QGroundControl.saveBoolGlobalSetting("pxlabs_camera_swap", _swapCameras)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth
            QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Camera Device") }
            QGCTextField { Layout.fillWidth: true; text: _cameraDevice; onTextChanged: _cameraDevice = text }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth
            QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Resolution") }
            QGCTextField { Layout.fillWidth: true; text: _cameraResolution; onTextChanged: _cameraResolution = text }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth
            QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("FPS") }
            QGCTextField { Layout.fillWidth: true; text: _cameraFps; onTextChanged: _cameraFps = text }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth
            QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Format") }
            QGCTextField { Layout.fillWidth: true; text: _cameraFormat; onTextChanged: _cameraFormat = text }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCButton {
                text: qsTr("Apply")
                onClicked: {
                    _saveCameraDefaults()
                    _run("companion camera-apply --device " + _q(_cameraDevice) + " --resolution " + _q(_cameraResolution) + " --fps " + _q(_cameraFps) + " --format " + _q(_cameraFormat))
                }
            }

            QGCButton {
                text: qsTr("Query")
                onClicked: {
                    _saveCameraDefaults()
                    _run("companion camera-query --device " + _q(_cameraDevice))
                }
            }

            QGCButton {
                text: qsTr("Save Defaults")
                onClicked: _saveCameraDefaults()
            }
        }
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Companion System")

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCButton { text: qsTr("Open SSH Terminal"); onClicked: _run("companion ssh-terminal") }
            QGCButton { text: qsTr("Reboot"); onClicked: _run("companion reboot") }
            QGCButton { text: qsTr("Shutdown"); onClicked: _run("companion shutdown") }
        }
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Companion Services")

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCTextField {
                id: companionServiceName
                Layout.fillWidth: true
                placeholderText: qsTr("service name (e.g., ssh.service)")
            }

            QGCButton { text: qsTr("Start"); onClicked: _run("services start --target companion --service " + _q(companionServiceName.text)) }
            QGCButton { text: qsTr("Stop"); onClicked: _run("services stop --target companion --service " + _q(companionServiceName.text)) }
            QGCButton { text: qsTr("Restart"); onClicked: _run("services restart --target companion --service " + _q(companionServiceName.text)) }
            QGCButton { text: qsTr("Enable"); onClicked: _run("services enable --target companion --service " + _q(companionServiceName.text)) }
            QGCButton { text: qsTr("Disable"); onClicked: _run("services disable --target companion --service " + _q(companionServiceName.text)) }
        }

        RowLayout {
            Layout.fillWidth: true
            QGCButton { text: qsTr("Refresh Services"); onClicked: _run("services refresh --target companion") }
        }
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Command Output")

        TextArea {
            Layout.fillWidth: true
            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 12
            readOnly: true
            wrapMode: TextArea.WrapAnywhere
            color: "white"
            font.pointSize: ScreenTools.defaultFontPointSize
            text: "Command: " + (_lastCommand.length > 0 ? _lastCommand : "N/A")
                  + "\n\nOutput:\n" + (QGroundControl.pxlabsRunner.lastOutput || "")
                  + ((QGroundControl.pxlabsRunner.lastError || "").length > 0 ? "\n\nError:\n" + QGroundControl.pxlabsRunner.lastError : "")
        }
    }

}
