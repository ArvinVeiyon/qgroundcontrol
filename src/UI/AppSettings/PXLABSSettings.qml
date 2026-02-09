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
    id: pxlabsSettings

    readonly property string _defaultCliCmd: "python \"" + QGroundControl.appDirPath + "/pxlabs_cli.py\""

    property string _cliCmd: ""
    property string _lastCommand: ""

    Component.onCompleted: {
        _cliCmd = _sanitizeCliCmd(QGroundControl.loadGlobalSetting("pxlabs_cli_cmd", _defaultCliCmd))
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
        return cmd
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("PXLABS Controls")

        QGCLabel {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: qsTr("Configure the commands launched by the PXLABS buttons in the main view and here in Settings.")
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCLabel {
                Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16
                text: qsTr("CLI Command")
            }

            QGCTextField {
                Layout.fillWidth: true
                text: _cliCmd
                onTextChanged: _cliCmd = text
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth * 2

            QGCButton {
                text: qsTr("Save")
                onClicked: {
                    _cliCmd = _sanitizeCliCmd(_cliCmd)
                    QGroundControl.saveGlobalSetting("pxlabs_cli_cmd", _cliCmd)
                }
            }

            QGCButton {
                text: qsTr("Test CLI")
                onClicked: {
                    _cliCmd = _sanitizeCliCmd(_cliCmd)
                    QGroundControl.saveGlobalSetting("pxlabs_cli_cmd", _cliCmd)
                    _lastCommand = _cliCmd + " config show"
                    QGroundControl.pxlabsRunner.run(_lastCommand)
                }
            }
        }

        TextArea {
            Layout.fillWidth: true
            Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 8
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
