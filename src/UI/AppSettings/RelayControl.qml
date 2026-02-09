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
    id: relayPage

    readonly property string _defaultCliCmd: "python \"" + QGroundControl.appDirPath + "/pxlabs_cli.py\""
    property string _cliCmd: ""
    property string _lastCommand: ""

    Component.onCompleted: {
        _cliCmd = _sanitizeCliCmd(QGroundControl.loadGlobalSetting("pxlabs_cli_cmd", _defaultCliCmd))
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

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Relay System")

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCButton { text: qsTr("Open SSH Terminal"); onClicked: _run("relay ssh-terminal") }
            QGCButton { text: qsTr("Reboot"); onClicked: _run("relay reboot") }
            QGCButton { text: qsTr("Shutdown"); onClicked: _run("relay shutdown") }
        }
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Relay WFB Mode")

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth
            QGCButton { text: qsTr("Refresh Mode"); onClicked: _run("relay wfb refresh") }
            QGCButton { text: qsTr("Switch Standalone"); onClicked: _run("relay wfb switch --mode standalone") }
            QGCButton { text: qsTr("Switch Cluster"); onClicked: _run("relay wfb switch --mode cluster") }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth
            QGCButton { text: qsTr("Show Status"); onClicked: _run("relay wfb status") }
            QGCButton { text: qsTr("Show Logs"); onClicked: _run("relay wfb logs") }
            QGCButton { text: qsTr("View Config"); onClicked: _run("relay wfb view-config") }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth
            QGCButton { text: qsTr("List NICs"); onClicked: _run("relay wfb list-nics") }
            QGCTextField {
                id: relayNicsField
                Layout.fillWidth: true
                placeholderText: qsTr("iface1 iface2 ...")
            }
            QGCButton { text: qsTr("Apply NICs"); onClicked: _run("relay wfb set-nics --nics " + _q(relayNicsField.text)) }
        }
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Relay Services")

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCTextField {
                id: relayServiceName
                Layout.fillWidth: true
                placeholderText: qsTr("service name (e.g., wifibroadcast@gs.service)")
            }

            QGCButton { text: qsTr("Start"); onClicked: _run("services start --target relay --service " + _q(relayServiceName.text)) }
            QGCButton { text: qsTr("Stop"); onClicked: _run("services stop --target relay --service " + _q(relayServiceName.text)) }
            QGCButton { text: qsTr("Restart"); onClicked: _run("services restart --target relay --service " + _q(relayServiceName.text)) }
            QGCButton { text: qsTr("Enable"); onClicked: _run("services enable --target relay --service " + _q(relayServiceName.text)) }
            QGCButton { text: qsTr("Disable"); onClicked: _run("services disable --target relay --service " + _q(relayServiceName.text)) }
        }

        RowLayout {
            Layout.fillWidth: true
            QGCButton { text: qsTr("Refresh Services"); onClicked: _run("services refresh --target relay") }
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
