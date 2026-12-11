/*
    SPDX-FileCopyrightText: 2022 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-FileCopyrightText: 2026 Sergio Melas <sergiomelas@gmail.com>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

Item {
    id: baseView

    required property var windowModel
    required property QtObject targetScreen
    required property var elevationMap
    required property real elevationProgress
    required property bool showWindowShadows
    required property real shadowOpacity

    clip: true

    // Fallback base surface so cube faces remain visible even without a wallpaper window
    Rectangle {
        anchors.fill: parent
        z: -1
        color: "#1b1f26"
    }

    // Layer 1: Desktop / Wallpaper windows only (z = 0 base plane)
    Repeater {
        model: baseView.windowModel

        KWinComponents.WindowThumbnail {
            readonly property QtObject win: model.window
            client: (win && win.desktopWindow) ? win : null
            x: win ? (win.x - baseView.targetScreen.geometry.x) : 0
            y: win ? (win.y - baseView.targetScreen.geometry.y) : 0
            z: win ? win.stackingOrder : 0
            visible: win !== null && win.desktopWindow && !win.minimized
        }
    }

    // Layer 2: Soft drop shadows projected onto the base plane underneath lifted windows
    Repeater {
        model: (baseView.showWindowShadows && baseView.shadowOpacity > 0.001)
            ? baseView.windowModel
            : null

        Kirigami.ShadowedRectangle {
            readonly property QtObject win: model.window
            readonly property var elevEntry: win ? (baseView.elevationMap[String(win.internalId)] || null) : null
            readonly property real currentElevation: elevEntry
                ? (elevEntry.elevation * baseView.elevationProgress)
                : 0.0
            readonly property bool shadowActive: win !== null
                && !win.desktopWindow
                && !win.dock
                && !win.minimized
                && win.hidden !== true
                && currentElevation > 0.5
            readonly property real intensity: Math.min(1.0, baseView.elevationProgress) * baseView.shadowOpacity

            visible: shadowActive
            x: win ? (win.x - baseView.targetScreen.geometry.x) : 0
            y: win ? (win.y - baseView.targetScreen.geometry.y) : 0
            width: win ? Math.max(0, win.width) : 0
            height: win ? Math.max(0, win.height) : 0
            z: 1000 + (elevEntry ? elevEntry.rank : 0)

            radius: 8
            color: Qt.rgba(0, 0, 0, intensity * 0.42)
            shadow.size: Math.max(6, Math.min(64, currentElevation * 0.7))
            shadow.xOffset: Math.min(14, currentElevation * 0.08)
            shadow.yOffset: Math.min(24, currentElevation * 0.16)
            shadow.color: Qt.rgba(0, 0, 0, intensity)
        }
    }
}
