/****************************************************************************
 *
 * (c) 2009-2020 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

import QtLocation
import QtPositioning
import QtQuick.Window
import QtQml.Models

import QGroundControl
import QGroundControl.Controllers
import QGroundControl.Controls
import QGroundControl.FactSystem
import QGroundControl.FlightDisplay
import QGroundControl.FlightMap
import QGroundControl.Palette
import QGroundControl.ScreenTools
import QGroundControl.Vehicle

// To implement a custom overlay copy this code to your own control in your custom code source. Then override the
// FlyViewCustomLayer.qml resource with your own qml. See the custom example and documentation for details.
Item {
    id: _root

    property var parentToolInsets               // These insets tell you what screen real estate is available for positioning the controls in your overlay
    property var totalToolInsets:   _toolInsets // These are the insets for your custom overlay additions
    property var mapControl
    property bool powerPanelVisible: false
    property bool _panelInitDone: false
    property real _topRightControlMargin: ScreenTools.defaultFontPixelWidth * 1.5

    function _clampPanel(panel) {
        if (!panel) {
            return
        }
        if (panel.x < 0) {
            panel.x = 0
        }
        if (panel.y < 0) {
            panel.y = 0
        }
        if ((panel.x + panel.width) > width) {
            panel.x = Math.max(0, width - panel.width)
        }
        if ((panel.y + panel.height) > height) {
            panel.y = Math.max(0, height - panel.height)
        }
    }

    function _confirmAndRun(title, message, commandLine) {
        mainWindow.showMessageDialog(title, message, Dialog.Yes | Dialog.No, function() {
            QGroundControl.pxlabsRunner.run(commandLine)
        })
    }

    function _sanitizeCliCmd(rawCmd) {
        let cmd = (rawCmd || "").trim()
        const def = "python \"" + QGroundControl.appDirPath + "/pxlabs_cli.py\""
        if (cmd.length === 0) {
            cmd = def
        }
        cmd = cmd.replace(/\\"/g, "\"")
        const validFormat = /^python\s+"[^"]*pxlabs_cli\.py"$/.test(cmd)
        if (!validFormat) {
            cmd = def
        }
        QGroundControl.saveGlobalSetting("pxlabs_cli_cmd", cmd)
        return cmd
    }

    function _defaultCameraX() {
        return Math.max(0, _root.width - cameraSwitchPanel.width - (_toolInsets.rightEdgeTopInset + ScreenTools.defaultFontPixelWidth))
    }

    function _defaultCameraY() {
        return Math.max(0, Math.max(_toolInsets.topEdgeRightInset, ScreenTools.toolbarHeight) + (ScreenTools.defaultFontPixelHeight * 3.5))
    }

    function _powerToggleRightMargin() {
        return _topRightControlMargin + wifiTempEstimate.width + ScreenTools.defaultFontPixelWidth
    }

    function _defaultPowerToggleX() {
        return Math.max(0, _root.width - powerPanelToggle.width - _powerToggleRightMargin())
    }

    function _defaultPowerToggleY() {
        return Math.max(0, (ScreenTools.toolbarHeight - powerPanelToggle.height) / 2)
    }

    function _savePanelPositions() {
        if (!_panelInitDone) {
            return
        }
        QGroundControl.saveGlobalSetting("pxlabs_camera_panel_x", Math.round(cameraSwitchPanel.x).toString())
        QGroundControl.saveGlobalSetting("pxlabs_camera_panel_y", Math.round(cameraSwitchPanel.y).toString())
        QGroundControl.saveGlobalSetting("pxlabs_power_toggle_x", Math.round(powerPanelToggle.x).toString())
        QGroundControl.saveGlobalSetting("pxlabs_power_toggle_y", Math.round(powerPanelToggle.y).toString())
    }

    function _restorePanelPositions() {
        const cx = parseInt(QGroundControl.loadGlobalSetting("pxlabs_camera_panel_x", "-1"))
        const cy = parseInt(QGroundControl.loadGlobalSetting("pxlabs_camera_panel_y", "-1"))
        const px = parseInt(QGroundControl.loadGlobalSetting("pxlabs_power_toggle_x", "-1"))
        const py = parseInt(QGroundControl.loadGlobalSetting("pxlabs_power_toggle_y", "-1"))
        cameraSwitchPanel.x = (cx >= 0) ? cx : _defaultCameraX()
        cameraSwitchPanel.y = (cy >= 0) ? cy : _defaultCameraY()
        powerPanelToggle.x = (px >= 0) ? px : _defaultPowerToggleX()
        powerPanelToggle.y = (py >= 0) ? py : _defaultPowerToggleY()
        _clampPanel(cameraSwitchPanel)
        _clampPanel(powerPanelToggle)
        _panelInitDone = true
        _savePanelPositions()
    }

    // since this file is a placeholder for the custom layer in a standard build, we will just pass through the parent insets
    QGCToolInsets {
        id:                     _toolInsets
        leftEdgeTopInset:       parentToolInsets.leftEdgeTopInset
        leftEdgeCenterInset:    parentToolInsets.leftEdgeCenterInset
        leftEdgeBottomInset:    parentToolInsets.leftEdgeBottomInset
        rightEdgeTopInset:      parentToolInsets.rightEdgeTopInset
        rightEdgeCenterInset:   parentToolInsets.rightEdgeCenterInset
        rightEdgeBottomInset:   parentToolInsets.rightEdgeBottomInset
        topEdgeLeftInset:       parentToolInsets.topEdgeLeftInset
        topEdgeCenterInset:     parentToolInsets.topEdgeCenterInset
        topEdgeRightInset:      parentToolInsets.topEdgeRightInset
        bottomEdgeLeftInset:    parentToolInsets.bottomEdgeLeftInset
        bottomEdgeCenterInset:  parentToolInsets.bottomEdgeCenterInset
        bottomEdgeRightInset:   parentToolInsets.bottomEdgeRightInset
    }

    QGCButton {
        id: powerPanelToggle
        text: powerPanelVisible ? qsTr("Hide Power") : qsTr("Power Panel")
        x: _defaultPowerToggleX()
        y: _defaultPowerToggleY()
        backgroundColor: powerPanelVisible ? "#7A1F1F" : "#A85D00"
        textColor: "white"
        onXChanged: { _root._clampPanel(powerPanelToggle); _root._savePanelPositions() }
        onYChanged: { _root._clampPanel(powerPanelToggle); _root._savePanelPositions() }
        onClicked: powerPanelVisible = !powerPanelVisible

        DragHandler {
            target: powerPanelToggle
            xAxis.minimum: 0
            xAxis.maximum: Math.max(0, _root.width - powerPanelToggle.width)
            yAxis.minimum: 0
            yAxis.maximum: Math.max(0, _root.height - powerPanelToggle.height - ScreenTools.defaultFontPixelHeight)
            onActiveChanged: {
                if (!active) {
                    _root._clampPanel(powerPanelToggle)
                    _root._savePanelPositions()
                }
            }
        }
    }

    QGCLabel {
        id: wifiTempEstimate
        visible: false
        text: qsTr("Wi-Fi Temp: N/A")
    }

    Rectangle {
        id: cameraSwitchPanel
        color: Qt.rgba(0, 0, 0, 0.55)
        radius: 6
        property real _panelPadding: ScreenTools.defaultFontPixelWidth
        x: _defaultCameraX()
        y: _defaultCameraY()
        border.color: QGroundControl.globalPalette.groupBorder
        border.width: 1
        width: panelColumn.implicitWidth + (_panelPadding * 2)
        height: panelColumn.implicitHeight + (_panelPadding * 2)
        onXChanged: { _root._clampPanel(cameraSwitchPanel); _root._savePanelPositions() }
        onYChanged: { _root._clampPanel(cameraSwitchPanel); _root._savePanelPositions() }

        readonly property string _defaultCliCmd: "python \"" + QGroundControl.appDirPath + "/pxlabs_cli.py\""
        property string _cliCmd: _root._sanitizeCliCmd(QGroundControl.loadGlobalSetting("pxlabs_cli_cmd", _defaultCliCmd))
        function _cmd(args) {
            return _cliCmd + " " + args
        }

        function _switchArgs(baseArgs) {
            return QGroundControl.loadBoolGlobalSetting("pxlabs_camera_swap", false) ? (baseArgs + " --swap") : baseArgs
        }

        ColumnLayout {
            id: panelColumn
            anchors.margins: ScreenTools.defaultFontPixelWidth
            anchors.fill: parent
            spacing: ScreenTools.defaultFontPixelHeight * 0.5

            QGCLabel {
                text: qsTr("Camera View")
                font.pointSize: ScreenTools.defaultFontPointSize + 1
            }

            RowLayout {
                spacing: ScreenTools.defaultFontPixelWidth

                QGCButton {
                    text: qsTr("Front")
                    backgroundColor: "#1B7F8C"
                    textColor: "white"
                    onClicked: QGroundControl.pxlabsRunner.run(cameraSwitchPanel._cmd(cameraSwitchPanel._switchArgs("companion front-switch")))
                }

                QGCButton {
                    text: qsTr("Bottom")
                    backgroundColor: "#1B7F8C"
                    textColor: "white"
                    onClicked: QGroundControl.pxlabsRunner.run(cameraSwitchPanel._cmd(cameraSwitchPanel._switchArgs("companion bottom-switch")))
                }
            }

            RowLayout {
                spacing: ScreenTools.defaultFontPixelWidth

                QGCButton {
                    text: qsTr("Split F/B")
                    backgroundColor: "#8A5A00"
                    textColor: "white"
                    onClicked: QGroundControl.pxlabsRunner.run(cameraSwitchPanel._cmd(cameraSwitchPanel._switchArgs("companion split-front-bottom")))
                }

                QGCButton {
                    text: qsTr("Split B/F")
                    backgroundColor: "#8A5A00"
                    textColor: "white"
                    onClicked: QGroundControl.pxlabsRunner.run(cameraSwitchPanel._cmd(cameraSwitchPanel._switchArgs("companion split-bottom-front")))
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            drag.target: cameraSwitchPanel
            drag.axis: Drag.XAndYAxis
            drag.minimumX: 0
            drag.minimumY: 0
            drag.maximumX: Math.max(0, _root.width - cameraSwitchPanel.width)
            drag.maximumY: Math.max(0, _root.height - cameraSwitchPanel.height)
            drag.filterChildren: true
        }
    }

    Rectangle {
        id: powerPanel
        visible: powerPanelVisible
        color: Qt.rgba(0, 0, 0, 0.55)
        radius: 6
        border.color: QGroundControl.globalPalette.groupBorder
        border.width: 1
        width: powerColumn.implicitWidth + (ScreenTools.defaultFontPixelWidth * 2)
        height: powerColumn.implicitHeight + (ScreenTools.defaultFontPixelWidth * 2)
        anchors.right: powerPanelToggle.right
        anchors.top: powerPanelToggle.bottom
        anchors.topMargin: ScreenTools.defaultFontPixelHeight * 0.5

        readonly property string _defaultCliCmd: "python \"" + QGroundControl.appDirPath + "/pxlabs_cli.py\""
        property string _cliCmd: _root._sanitizeCliCmd(QGroundControl.loadGlobalSetting("pxlabs_cli_cmd", _defaultCliCmd))
        function _cmd(args) { return _cliCmd + " " + args }

        ColumnLayout {
            id: powerColumn
            anchors.fill: parent
            anchors.margins: ScreenTools.defaultFontPixelWidth
            spacing: ScreenTools.defaultFontPixelHeight * 0.5

            QGCLabel {
                text: qsTr("System Power")
                font.pointSize: ScreenTools.defaultFontPointSize + 1
            }

            RowLayout {
                spacing: ScreenTools.defaultFontPixelWidth
                QGCButton {
                    text: qsTr("Companion Reboot")
                    backgroundColor: "#8A5A00"
                    textColor: "white"
                    onClicked: _root._confirmAndRun(qsTr("Companion Reboot"), qsTr("Reboot companion computer now?"), powerPanel._cmd("companion reboot"))
                }
                QGCButton {
                    text: qsTr("Companion Shutdown")
                    backgroundColor: "#9A1E1E"
                    textColor: "white"
                    onClicked: _root._confirmAndRun(qsTr("Companion Shutdown"), qsTr("Shutdown companion computer now?"), powerPanel._cmd("companion shutdown"))
                }
            }

            RowLayout {
                spacing: ScreenTools.defaultFontPixelWidth
                QGCButton {
                    text: qsTr("Relay Reboot")
                    backgroundColor: "#8A5A00"
                    textColor: "white"
                    onClicked: _root._confirmAndRun(qsTr("Relay Reboot"), qsTr("Reboot relay now?"), powerPanel._cmd("relay reboot"))
                }
                QGCButton {
                    text: qsTr("Relay Shutdown")
                    backgroundColor: "#9A1E1E"
                    textColor: "white"
                    onClicked: _root._confirmAndRun(qsTr("Relay Shutdown"), qsTr("Shutdown relay now?"), powerPanel._cmd("relay shutdown"))
                }
            }
        }

    }

    Component.onCompleted: Qt.callLater(_restorePanelPositions)
    onWidthChanged: {
        _clampPanel(cameraSwitchPanel)
        _clampPanel(powerPanelToggle)
        _savePanelPositions()
    }
    onHeightChanged: {
        _clampPanel(cameraSwitchPanel)
        _clampPanel(powerPanelToggle)
        _savePanelPositions()
    }
}
