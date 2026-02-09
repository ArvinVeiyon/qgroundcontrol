import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Palette
import QGroundControl.Controls
import QGroundControl.ScreenTools

Rectangle {
    id:     systemSettings
    color:  qgcPal.window
    z:      QGroundControl.zOrderTopMost

    readonly property real _defaultTextHeight:  ScreenTools.defaultFontPixelHeight
    readonly property real _defaultTextWidth:   ScreenTools.defaultFontPixelWidth
    readonly property real _horizontalMargin:   _defaultTextWidth / 2
    readonly property real _verticalMargin:     _defaultTextHeight / 2
    property bool _first: true

    QGCPalette { id: qgcPal }

    ListModel {
        id: systemSettingsModel

        ListElement {
            name: qsTr("Connection Settings")
            url: "qrc:/qml/QGroundControl/AppSettings/ConnectionControl.qml"
            iconUrl: "qrc:/qmlimages/Gears.svg"
        }
        ListElement {
            name: qsTr("PXLABS")
            url: "qrc:/qml/QGroundControl/AppSettings/PXLABSSettings.qml"
            iconUrl: "qrc:/qmlimages/Gears.svg"
        }
        ListElement {
            name: qsTr("Companion Control")
            url: "qrc:/qml/QGroundControl/AppSettings/CompanionControl.qml"
            iconUrl: "qrc:/InstrumentValueIcons/drone.svg"
        }
        ListElement {
            name: qsTr("Relay Control")
            url: "qrc:/qml/QGroundControl/AppSettings/RelayControl.qml"
            iconUrl: "qrc:/InstrumentValueIcons/usb.svg"
        }
    }

    QGCFlickable {
        id:                 buttonList
        width:              buttonColumn.width
        anchors.topMargin:  _verticalMargin
        anchors.top:        parent.top
        anchors.bottom:     parent.bottom
        anchors.leftMargin: _horizontalMargin
        anchors.left:       parent.left
        contentHeight:      buttonColumn.height + _verticalMargin
        flickableDirection: Flickable.VerticalFlick
        clip:               true

        ColumnLayout {
            id:         buttonColumn
            spacing:    ScreenTools.defaultFontPixelHeight / 4

            Repeater {
                model: systemSettingsModel

                SettingsButton {
                    Layout.fillWidth:   true
                    text:               name
                    icon.source:        iconUrl

                    onClicked: {
                        if (mainWindow.allowViewSwitch()) {
                            if (rightPanel.source !== url) {
                                rightPanel.source = url
                            }
                            checked = true
                        }
                    }

                    Component.onCompleted: {
                        if (_first) {
                            _first = false
                            checked = true
                            rightPanel.source = url
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id:                     divider
        anchors.topMargin:      _verticalMargin
        anchors.bottomMargin:   _verticalMargin
        anchors.leftMargin:     _horizontalMargin
        anchors.left:           buttonList.right
        anchors.top:            parent.top
        anchors.bottom:         parent.bottom
        width:                  1
        color:                  qgcPal.windowShade
    }

    Loader {
        id:                     rightPanel
        anchors.leftMargin:     _horizontalMargin
        anchors.rightMargin:    _horizontalMargin
        anchors.topMargin:      _verticalMargin
        anchors.bottomMargin:   _verticalMargin
        anchors.left:           divider.right
        anchors.right:          parent.right
        anchors.top:            parent.top
        anchors.bottom:         parent.bottom
    }
}
