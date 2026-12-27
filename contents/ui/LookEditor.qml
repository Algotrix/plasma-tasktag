// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
// Preview, color, shape and opacity. Used for one window and for the presets.

import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import "shapes.js" as Shapes

GridLayout {
    id: root

    required property var look // { color, shape, opacity }, what is missing is not chosen yet
    property var iconSource: "utilities-terminal"

    signal edited(changes: var)

    readonly property alias choosingColor: colorDialog.visible
    readonly property bool colored: look?.color !== undefined
    readonly property color mark: look?.color ?? "transparent"
    readonly property string shape: Shapes.find(look?.shape).id
    readonly property int fillOpacity: look?.opacity ?? 30

    readonly property var palette: [
        "#e53935", "#fb8c00", "#fdd835", "#43a047", "#1e88e5", "#8e24aa",
        "#f06292", "#c0ca33", "#00acc1", "#6d4c41", "#757575", "#ffffff"
    ]

    columns: 3
    columnSpacing: Kirigami.Units.largeSpacing
    rowSpacing: Kirigami.Units.largeSpacing

    // An entry of a taskbar with the usual height, a bit enlarged.
    Rectangle {
        id: preview

        readonly property rect area: Shapes.area(Shapes.find(root.shape), width, height, width / 2, width)

        Layout.rowSpan: 3
        Layout.preferredWidth: 54
        Layout.preferredHeight: 46
        Layout.margins: Kirigami.Units.largeSpacing
        Layout.leftMargin: 9
        Layout.rightMargin: 9 + 2 * Kirigami.Units.largeSpacing
        Layout.alignment: Qt.AlignCenter
        scale: 4 / 3
        radius: 4
        color: Qt.alpha(Kirigami.Theme.textColor, 0.08)

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 32
            height: 32
            source: root.iconSource
        }

        MarkShape {
            x: preview.area.x
            y: preview.area.y
            width: preview.area.width
            height: preview.area.height
            visible: root.colored
            mark: root.mark
            shape: root.shape
            fillOpacity: root.fillOpacity / 100
        }
    }

    PlasmaComponents.Label {
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        text: i18n("Color")
    }

    RowLayout {
        spacing: Kirigami.Units.smallSpacing

        // In the chosen shape, but always filled so that the colors are easy to tell.
        Grid {
            columns: 6

            Repeater {
                model: root.palette

                delegate: PlasmaComponents.ToolButton {
                    id: swatch

                    required property color modelData

                    width: 36
                    height: 32
                    checked: root.colored && Qt.colorEqual(root.mark, modelData)
                    Accessible.name: String(modelData)
                    onClicked: root.edited({ color: String(modelData) })

                    contentItem: Item {
                        MarkShape {
                            anchors.centerIn: parent
                            opacity: enabled ? 1 : 0.4
                            width: 22
                            height: 22
                            mark: swatch.modelData
                            shape: root.shape
                            fillOpacity: 1
                            lineColor: Qt.alpha(Kirigami.Theme.textColor, 0.35)
                            lineWidth: 1
                        }
                    }
                }
            }
        }

        PlasmaComponents.ToolButton {
            icon.name: "color-picker"
            text: i18n("Custom…")
            onClicked: {
                colorDialog.selectedColor = root.colored ? root.mark : root.palette[0];
                colorDialog.open();
            }
        }
    }

    PlasmaComponents.Label {
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        text: i18n("Shape")
    }

    // Starts a new line when there are more shapes than fit.
    Flow {
        Layout.fillWidth: true
        Layout.preferredWidth: 1

        Repeater {
            model: Shapes.list

            delegate: PlasmaComponents.ToolButton {
                id: shapeButton

                required property var modelData

                width: 36
                height: 32
                checked: root.shape === modelData.id
                Accessible.name: Shapes.name(modelData.id)
                PlasmaComponents.ToolTip.text: Shapes.name(modelData.id)
                PlasmaComponents.ToolTip.visible: hovered
                onClicked: root.edited({ shape: modelData.id })

                contentItem: Item {
                    MarkPreview {
                        anchors.centerIn: parent
                        opacity: enabled ? 1 : 0.4
                        width: 22
                        height: 22
                        mark: root.colored ? root.mark : Kirigami.Theme.textColor
                        shape: shapeButton.modelData.id
                        fillOpacity: root.fillOpacity / 100
                    }
                }
            }
        }
    }

    PlasmaComponents.Label {
        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
        text: i18n("Opacity")
    }

    RowLayout {
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents.Slider {
            Layout.fillWidth: true
            from: 0
            to: 100
            value: root.fillOpacity
            Accessible.name: i18n("Opacity")
            onMoved: root.edited({ opacity: Math.round(value) })
        }

        PlasmaComponents.Label {
            Layout.preferredWidth: percentMetrics.width
            horizontalAlignment: Text.AlignRight
            text: i18nc("opacity in percent", "%1%", root.fillOpacity)

            TextMetrics {
                id: percentMetrics
                text: i18nc("opacity in percent", "%1%", 100)
            }
        }
    }

    ColorDialog {
        id: colorDialog
        title: i18n("Choose a color")
        onAccepted: root.edited({ color: String(selectedColor) })
    }
}
