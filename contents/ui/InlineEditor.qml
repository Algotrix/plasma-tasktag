// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
// The text field that takes the place of the one in the context menu. An open
// menu keeps the keyboard for itself, so nothing can be typed in the menu.

import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: editor

    property string windowId
    property string initialText

    signal textEntered(windowId: string, text: string)

    // For a text with two lines it is higher than the given area.
    function open(windowId: string, area: rect, text: string, placeholder: string): void {
        editor.windowId = windowId;
        initialText = text;
        field.lines = text.includes("\n") ? 2 : 1;
        field.width = area.width;
        field.height = Math.max(area.height, field.fittingHeight);
        field.text = text;
        field.placeholderText = placeholder;
        x = area.x;
        y = area.y + area.height - field.height;
        visible = true;
        requestActivate();
        field.focusAll();
    }

    function finish(accepted: bool): void {
        if (!visible) {
            return;
        }
        visible = false;
        if (accepted && field.text !== initialText) {
            textEntered(windowId, field.text);
        }
    }

    type: PlasmaCore.Dialog.AppletPopup
    flags: Qt.WindowStaysOnTopHint
    backgroundHints: PlasmaCore.Dialog.NoBackground

    // A click elsewhere keeps the text. Not done with hideOnWindowDeactivate: the
    // field briefly loses the focus right after it opened and would vanish.
    hideOnWindowDeactivate: false
    onActiveChanged: {
        if (active) {
            closeTimer.stop();
        } else {
            closeTimer.restart();
        }
    }

    readonly property Timer closeTimer: Timer {
        interval: 200
        onTriggered: {
            if (!editor.active) {
                editor.finish(true);
            }
        }
    }

    mainItem: TextEntry {
        id: field

        onAccepted: editor.finish(true)
        Keys.onEscapePressed: editor.finish(false)
    }
}
