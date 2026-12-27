// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
// Draws the outline of a shape as large as this item, wherever the shape belongs.

import QtQuick
import QtQuick.Shapes
import "shapes.js" as Shapes

Item {
    id: root

    property color mark: "transparent"
    property string shape // id in shapes.js
    property real fillOpacity: 0.3
    property color lineColor: Qt.alpha(mark, Math.max(0.75, fill.a))
    property int lineWidth: 2

    readonly property var definition: Shapes.find(shape)
    readonly property bool drawn: definition.outline !== "circle" && definition.outline !== "box"
    readonly property color fill: Qt.alpha(mark, definition.place === "corner" ? 1 : fillOpacity)
    readonly property real side: Math.min(width, height)

    Rectangle {
        readonly property bool box: root.definition.outline === "box"

        anchors.centerIn: parent
        visible: !root.drawn
        width: box ? root.width : root.side
        height: box ? root.height : root.side
        radius: box ? 5 : root.side / 2
        color: root.fill
        border.color: root.lineColor
        border.width: root.lineWidth
    }

    Loader {
        anchors.centerIn: parent
        width: Math.max(0, root.side - root.lineWidth) // the line is drawn half outside
        height: width
        active: root.drawn

        sourceComponent: Shape {
            id: drawing

            preferredRendererType: Shape.CurveRenderer // smooth edges without multisampling

            ShapePath {
                fillColor: root.fill
                strokeColor: root.lineColor
                strokeWidth: root.lineWidth
                joinStyle: ShapePath.RoundJoin
                scale: Qt.size(drawing.width / 100, drawing.height / 100)

                PathSvg {
                    path: root.drawn ? root.definition.outline : ""
                }
            }
        }
    }
}
