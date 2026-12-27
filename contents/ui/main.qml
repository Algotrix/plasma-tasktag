// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
//
// TaskTag: tags single windows on their taskbar icon with a color and a text.
// The taskbar is not modified. This widget sits in the same panel, looks up
// the icon of a tagged window and attaches the tag to it, so the tag moves,
// hides and animates together with the icon.
//
// A tag is set with a row in the context menu of the icon, or in the settings
// that open from there.

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    // What the colors in the context menu stand for: { color: string, shape:
    // id in shapes.js, opacity: int }. The opacity is the one of the filling in
    // percent. A tag is a copy, so changing a preset changes no tag.
    readonly property var defaultPresets: [
        "#e53935", // red
        "#fb8c00", // orange
        "#fdd835", // yellow
        "#43a047", // green
        "#1e88e5", // blue
        "#8e24aa"  // purple
    ].map(color => Object.assign({ color: color }, defaultLook))
    readonly property var defaultLook: ({ shape: "circle", opacity: 30 })
    readonly property var presets: {
        const saved = parse(Plasmoid.configuration.presets, []);
        return defaultPresets.map((preset, index) => Object.assign({}, preset, saved[index]));
    }

    // Window id -> { color, shape, opacity as in a preset, text: string, title:
    // bool }. With title, the title of the window is shown instead of the text,
    // which is kept for later. The text has one or two lines. What a window does
    // not have is missing here. Kept in the configuration so the tags survive a
    // restart of the panel. Window ids are never reused.
    property var marks: ({})

    // The items inside the task managers of this panel that hold the icons.
    property var taskContainers: []
    property var overlays: []
    property var menuHooks: []

    Plasmoid.status: PlasmaCore.Types.HiddenStatus // only shown while editing the panel

    // Only a full representation: with a compact one, Plasma would open an
    // empty popup of its own on a click.
    preferredRepresentation: fullRepresentation
    fullRepresentation: Kirigami.Icon {
        source: Plasmoid.icon
    }

    Component.onCompleted: {
        marks = parse(Plasmoid.configuration.marks, {});
        Qt.callLater(attachOverlays, true);
    }

    Component.onDestruction: {
        overlays.forEach(overlay => overlay?.release());
        [...overlays, ...menuHooks].forEach(attached => attached?.destroy());
    }

    function parse(json: string, fallback: var): var {
        try {
            return JSON.parse(json) ?? fallback;
        } catch (error) {
            return fallback;
        }
    }

    // --- Marks ---------------------------------------------------------------

    function setMark(windowId: string, mark: var): void {
        if (!windowId) {
            return;
        }
        const updated = Object.assign({}, marks);
        if (mark) {
            updated[windowId] = mark;
        } else {
            delete updated[windowId];
        }
        marks = updated;
        Plasmoid.configuration.marks = JSON.stringify(updated);
        attachOverlays(true);
    }

    // Takes over what is not given from what the window already has.
    function changeLook(windowId: string, changes: var): void {
        setMark(windowId, Object.assign({}, defaultLook, marks[windowId], changes));
    }

    function removeColor(windowId: string): void {
        changeMark(windowId, { color: undefined, shape: undefined, opacity: undefined });
    }

    // Changes only what is given, undefined removes it.
    function changeMark(windowId: string, changes: var): void {
        const mark = Object.assign({}, marks[windowId], changes);
        Object.keys(mark).filter(key => mark[key] === undefined).forEach(key => delete mark[key]);
        setMark(windowId, mark.color || mark.text || mark.title ? mark : null);
    }

    // An own text takes the place of the title.
    function setText(windowId: string, text: string): void {
        const lines = text.split("\n").map(line => line.trim()).filter(line => line);
        changeMark(windowId, { text: lines.join("\n") || undefined, title: undefined });
    }

    function setTitled(windowId: string, titled: bool): void {
        changeMark(windowId, { title: titled || undefined });
    }

    // --- Windows -------------------------------------------------------------

    TaskManager.TasksModel {
        id: windowsModel

        groupMode: TaskManager.TasksModel.GroupDisabled

        onCountChanged: {
            pruneTimer.restart();
            root.attachOverlays(false);
            Qt.callLater(root.hookMenus);
        }
    }

    function firstWindowId(windowIds: var): string {
        return windowIds?.length === 1 ? String(windowIds[0]) : "";
    }

    function openWindowIds(): var {
        const open = new Set();
        for (let i = 0; i < windowsModel.count; ++i) {
            const windowIds = windowsModel.data(windowsModel.makeModelIndex(i), TaskManager.AbstractTasksModel.WinIdList) ?? [];
            windowIds.forEach(windowId => open.add(String(windowId)));
        }
        return open;
    }

    // Forgets closed windows. Waits a while so that windows that are still being
    // listed after a start of the panel are not mistaken for closed ones.
    Timer {
        id: pruneTimer
        interval: 5000
        onTriggered: {
            const open = root.openWindowIds();
            const kept = Object.keys(root.marks).filter(windowId => open.has(windowId));
            if (kept.length !== Object.keys(root.marks).length) {
                const updated = {};
                kept.forEach(windowId => updated[windowId] = root.marks[windowId]);
                root.marks = updated;
                Plasmoid.configuration.marks = JSON.stringify(updated);
            }
        }
    }

    // --- Attaching to the taskbar icons ---------------------------------------

    // PLASMA 6 SPECIAL CASE: relies on the icons ("Task.qml") having the
    // properties "tasksRoot" and "model". There is no public interface for it.
    function isTask(item: var): bool {
        return item?.tasksRoot !== undefined && item.model !== undefined;
    }

    // The title only fits next to the icon in a horizontal taskbar with one row.
    // The taskbar with titles already shows it.
    function showsTitles(task: var): bool {
        const taskbar = task?.tasksRoot;
        return taskbar?.iconsOnly === true && !taskbar.vertical && taskbar.taskList?.rows === 1;
    }

    // The icons of all taskbars in this panel.
    function allTasks(): var {
        const found = [];
        taskContainers.forEach(container => found.push(...Array.from(container?.children ?? []).filter(isTask)));
        return found;
    }

    function collectContainers(item: Item, found: var): void {
        for (const child of item.children) {
            if (isTask(child)) {
                found.push(item);
                return;
            }
            collectContainers(child, found);
        }
    }

    function scanContainers(): void {
        const found = [];
        const top = root.Window.window?.contentItem;
        if (top) {
            collectContainers(top, found);
        }
        taskContainers = found;
    }

    function attachOverlays(rescan: bool): void {
        const wanted = new Set(Object.keys(marks));
        if (wanted.size === 0) {
            return;
        }
        if (rescan || taskContainers.length === 0 || taskContainers.some(container => !container)) {
            scanContainers();
        }

        overlays = overlays.filter(overlay => overlay);
        for (const task of allTasks()) {
            if (wanted.has(firstWindowId(task.model.WinIdList)) && !overlays.some(overlay => overlay.task === task)) {
                overlays.push(overlayComponent.createObject(task, { task: task }));
            }
        }
    }

    // Icons are recreated when windows move between desktops, for example.
    Timer {
        id: attachTimer
        property int ticks: 0
        interval: 250
        repeat: true
        running: Object.keys(root.marks).length > 0
        onTriggered: root.attachOverlays(++ticks % 8 === 0)
    }

    // Lets the context menu of every icon be extended when it opens.
    function hookMenus(): void {
        scanContainers();
        menuHooks = menuHooks.filter(hook => hook);
        for (const task of allTasks()) {
            if (!menuHooks.some(hook => hook.task === task)) {
                menuHooks.push(menuHookComponent.createObject(task, { task: task }));
            }
        }
        updateSettings();
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.hookMenus()
    }

    Component {
        id: menuHookComponent

        Connections {
            required property Item task

            target: task

            function onContextMenuChanged(): void {
                const windowId = root.firstWindowId(task.model.WinIdList);
                if (task.contextMenu && windowId) {
                    menuColors.extend(task, task.contextMenu, windowId);
                }
            }
        }
    }

    MenuColors {
        id: menuColors

        presets: root.presets
        location: Plasmoid.location
        entry: root.marks[windowId]
        titleAvailable: root.showsTitles(task)

        onPicked: (windowId, preset) => root.changeLook(windowId, preset)
        onTextEntered: (windowId, text) => root.setText(windowId, text)
        onTitleToggled: windowId => root.setTitled(windowId, !entry?.title)
        onSettingsRequested: windowId => root.openSettings(windowId)
        onRemoved: windowId => root.setMark(windowId, null)
    }

    Component {
        id: overlayComponent

        TaskOverlay {
            entry: root.marks[root.firstWindowId(task?.model?.WinIdList)]
        }
    }

    // --- Settings --------------------------------------------------------------

    function findTask(windowId: string): Item {
        return allTasks().find(task => firstWindowId(task.model.WinIdList) === windowId) ?? null;
    }

    function openSettings(windowId: string): void {
        settings.windowId = windowId;
        updateSettings();
        settings.open();
    }

    // The settings stay open while windows come, go and move.
    function updateSettings(): void {
        if (settings.windowId) {
            settings.task = findTask(settings.windowId);
            settings.windowOpen = openWindowIds().has(settings.windowId);
        }
    }

    SettingsWindow {
        id: settings

        presets: root.presets
        defaultPresets: root.defaultPresets
        entry: root.marks[windowId]
        titleAvailable: root.showsTitles(task)

        onLookEdited: (windowId, changes) => root.changeLook(windowId, changes)
        onColorRemoved: windowId => root.removeColor(windowId)
        onTextEdited: (windowId, text) => root.setText(windowId, text)
        onTitleToggled: windowId => root.setTitled(windowId, !titled)
        onPresetsSaved: presets => Plasmoid.configuration.presets = JSON.stringify(presets)
    }
}
