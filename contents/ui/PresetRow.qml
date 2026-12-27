// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
// The presets next to each other, in the order of the context menu.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

RowLayout {
    id: root

    required property var presets
    property int currentIndex: -1

    signal picked(index: int)

    spacing: Kirigami.Units.smallSpacing

    // Only the number, so that the buttons stay when a preset changes. A layout on
    // a hidden page keeps pointers to buttons that were removed, and the panel
    // would crash as soon as the page is shown again (Qt 6.10).
    Repeater {
        model: root.presets.length

        delegate: PlasmaComponents.ToolButton {
            id: button

            required property int index
            readonly property var preset: root.presets[index]

            Layout.preferredWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing
            Layout.preferredHeight: Layout.preferredWidth
            checked: index === root.currentIndex
            Accessible.name: i18n("Preset %1", index + 1)
            onClicked: root.picked(index)

            contentItem: Item {
                MarkPreview {
                    anchors.centerIn: parent
                    opacity: enabled ? 1 : 0.4
                    width: Kirigami.Units.iconSizes.smallMedium + 4
                    height: width
                    mark: button.preset.color
                    shape: button.preset.shape
                    fillOpacity: button.preset.opacity / 100
                }
            }
        }
    }
}
