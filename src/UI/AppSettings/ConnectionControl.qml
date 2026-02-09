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
    id: connectionPage

    readonly property string _defaultCliCmd: "python \"" + QGroundControl.appDirPath + "/pxlabs_cli.py\""
    property string _cliCmd: ""
    property string _lastCommand: ""

    property string _primaryIp: "10.5.6.100"
    property string _primaryPort: "2222"
    property string _secondaryIp: ""
    property string _secondaryPort: "22"
    property string _companionUser: "roz"
    property string _companionPassword: ""

    property string _relayIp: "10.5.6.100"
    property string _relayPort: "22"
    property string _relayUser: "vind-admin"
    property string _relayPassword: ""

    property bool _checkEnabled: true
    property string _checkIntervalSec: "30"
    property string _timeoutSec: "5"
    property string _maxAttempts: "3"
    property bool _wifiTempEnabled: true
    property string _wifiTempIntervalSec: "10"

    Component.onCompleted: {
        _cliCmd = _sanitizeCliCmd(QGroundControl.loadGlobalSetting("pxlabs_cli_cmd", _defaultCliCmd))

        _primaryIp = QGroundControl.loadGlobalSetting("pxlabs_primary_ip", "10.5.6.100")
        _primaryPort = QGroundControl.loadGlobalSetting("pxlabs_primary_port", "2222")
        _secondaryIp = QGroundControl.loadGlobalSetting("pxlabs_secondary_ip", "")
        _secondaryPort = QGroundControl.loadGlobalSetting("pxlabs_secondary_port", "22")
        _companionUser = QGroundControl.loadGlobalSetting("pxlabs_companion_user", "roz")
        _companionPassword = QGroundControl.loadGlobalSetting("pxlabs_companion_password", "")

        _relayIp = QGroundControl.loadGlobalSetting("pxlabs_relay_ip", "10.5.6.100")
        _relayPort = QGroundControl.loadGlobalSetting("pxlabs_relay_port", "22")
        _relayUser = QGroundControl.loadGlobalSetting("pxlabs_relay_user", "vind-admin")
        _relayPassword = QGroundControl.loadGlobalSetting("pxlabs_relay_password", "")

        _checkEnabled = QGroundControl.loadBoolGlobalSetting("pxlabs_conn_check_enabled", true)
        _checkIntervalSec = QGroundControl.loadGlobalSetting("pxlabs_conn_check_interval_sec", "30")
        _timeoutSec = QGroundControl.loadGlobalSetting("pxlabs_timeout_sec", "5")
        _maxAttempts = QGroundControl.loadGlobalSetting("pxlabs_max_attempts", "3")
        _wifiTempEnabled = QGroundControl.loadBoolGlobalSetting("pxlabs_temp_poll_enabled", true)
        _wifiTempIntervalSec = QGroundControl.loadGlobalSetting("pxlabs_temp_poll_interval_sec", "10")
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

    function _saveCompanion() {
        QGroundControl.saveGlobalSetting("pxlabs_primary_ip", _primaryIp)
        QGroundControl.saveGlobalSetting("pxlabs_primary_port", _primaryPort)
        QGroundControl.saveGlobalSetting("pxlabs_secondary_ip", _secondaryIp)
        QGroundControl.saveGlobalSetting("pxlabs_secondary_port", _secondaryPort)
        QGroundControl.saveGlobalSetting("pxlabs_companion_user", _companionUser)
        QGroundControl.saveGlobalSetting("pxlabs_companion_password", _companionPassword)
        let args = "config set --primary-ip " + _q(_primaryIp)
                + " --primary-port " + _q(_primaryPort)
                + " --secondary-port " + _q(_secondaryPort)
                + " --username " + _q(_companionUser)
        if ((_secondaryIp || "").trim().length > 0) {
            args += " --secondary-ip " + _q(_secondaryIp)
        }
        _run(args)
    }

    function _saveRelay() {
        QGroundControl.saveGlobalSetting("pxlabs_relay_ip", _relayIp)
        QGroundControl.saveGlobalSetting("pxlabs_relay_port", _relayPort)
        QGroundControl.saveGlobalSetting("pxlabs_relay_user", _relayUser)
        QGroundControl.saveGlobalSetting("pxlabs_relay_password", _relayPassword)
        _run("config set --relay-ip " + _q(_relayIp) + " --relay-ssh-port " + _q(_relayPort) + " --relay-username " + _q(_relayUser))
    }

    function _savePolling() {
        const tempMs = Math.max(1, parseInt(_wifiTempIntervalSec)) * 1000
        const checkMs = Math.max(1, parseInt(_checkIntervalSec)) * 1000
        QGroundControl.saveBoolGlobalSetting("pxlabs_conn_check_enabled", _checkEnabled)
        QGroundControl.saveGlobalSetting("pxlabs_conn_check_interval_sec", _checkIntervalSec)
        QGroundControl.saveGlobalSetting("pxlabs_timeout_sec", _timeoutSec)
        QGroundControl.saveGlobalSetting("pxlabs_max_attempts", _maxAttempts)
        QGroundControl.saveBoolGlobalSetting("pxlabs_temp_poll_enabled", _wifiTempEnabled)
        QGroundControl.saveGlobalSetting("pxlabs_temp_poll_interval_sec", _wifiTempIntervalSec)
        QGroundControl.saveGlobalSetting("pxlabs_temp_poll_ms", tempMs.toString())
        _run("config set --connection-check-enabled " + (_checkEnabled ? "1" : "0")
             + " --connection-check-interval " + checkMs
             + " --timeout " + _q(_timeoutSec)
             + " --max-attempts " + _q(_maxAttempts)
             + " --temp-poll-enabled " + (_wifiTempEnabled ? "1" : "0")
             + " --temp-poll-ms " + tempMs)
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Companion SSH Configuration")

        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Primary IP") } QGCTextField { Layout.fillWidth: true; text: _primaryIp; onTextChanged: _primaryIp = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Primary Port") } QGCTextField { Layout.fillWidth: true; text: _primaryPort; onTextChanged: _primaryPort = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Secondary IP") } QGCTextField { Layout.fillWidth: true; text: _secondaryIp; onTextChanged: _secondaryIp = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Secondary Port") } QGCTextField { Layout.fillWidth: true; text: _secondaryPort; onTextChanged: _secondaryPort = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Username") } QGCTextField { Layout.fillWidth: true; text: _companionUser; onTextChanged: _companionUser = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Password") } QGCTextField { Layout.fillWidth: true; echoMode: TextInput.Password; text: _companionPassword; onTextChanged: _companionPassword = text } }
        RowLayout { Layout.fillWidth: true; QGCButton { text: qsTr("Apply"); onClicked: _saveCompanion() } }
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Relay SSH Configuration")

        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Relay IP") } QGCTextField { Layout.fillWidth: true; text: _relayIp; onTextChanged: _relayIp = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Relay Port") } QGCTextField { Layout.fillWidth: true; text: _relayPort; onTextChanged: _relayPort = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Username") } QGCTextField { Layout.fillWidth: true; text: _relayUser; onTextChanged: _relayUser = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Password") } QGCTextField { Layout.fillWidth: true; echoMode: TextInput.Password; text: _relayPassword; onTextChanged: _relayPassword = text } }
        RowLayout { Layout.fillWidth: true; QGCButton { text: qsTr("Apply"); onClicked: _saveRelay() } }
    }

    SettingsGroupLayout {
        Layout.fillWidth: true
        heading: qsTr("Periodic Check & Wi-Fi Temperature")

        QGCCheckBox { text: qsTr("Enable Periodic Connection Check"); checked: _checkEnabled; onClicked: _checkEnabled = checked }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Check Interval (sec)") } QGCTextField { Layout.fillWidth: true; text: _checkIntervalSec; onTextChanged: _checkIntervalSec = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Timeout (sec)") } QGCTextField { Layout.fillWidth: true; text: _timeoutSec; onTextChanged: _timeoutSec = text } }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Max Attempts") } QGCTextField { Layout.fillWidth: true; text: _maxAttempts; onTextChanged: _maxAttempts = text } }
        QGCCheckBox { text: qsTr("Enable Wi-Fi Temperature"); checked: _wifiTempEnabled; onClicked: _wifiTempEnabled = checked }
        RowLayout { Layout.fillWidth: true; QGCLabel { Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16; text: qsTr("Temp Interval (sec)") } QGCTextField { Layout.fillWidth: true; text: _wifiTempIntervalSec; onTextChanged: _wifiTempIntervalSec = text } }
        RowLayout { Layout.fillWidth: true; QGCButton { text: qsTr("Apply"); onClicked: _savePolling() } }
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
