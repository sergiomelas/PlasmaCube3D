/*
    SPDX-FileCopyrightText: 2022 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-FileCopyrightText: 2026 Sergio Melas <sergiomelas@gmail.com>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick
import QtQuick3D
import org.kde.kwin as KWinComponents

Node {
    id: cube

    required property QtObject targetScreen
    required property size faceSize

    property real faceDisplacement: 100
    property real elevationProgress: 1.0
    property real windowElevationStep: 35.0
    property real maxTotalElevation: 280.0
    property real dockElevation: 18.0
    property bool floatDocksAboveWindows: true
    property real faceOpacity: 0.90
    property bool showWindowShadows: true
    property real shadowOpacity: 0.45
    property bool clipOverhangingWindows: true

    readonly property real faceDistance: 0.5 * faceSize.width / Math.tan(angleTick * Math.PI / 360) + faceDisplacement
    readonly property real angleTick: 360 / Math.max(1, faceRepeater.count)

    function desktopAt(azimuth) {
        let index = Math.round(azimuth / angleTick) % faceRepeater.count;
        if (index < 0) {
            index += faceRepeater.count;
        }
        return faceRepeater.objectAt(index).desktop;
    }

    function desktopAzimuth(desktop) {
        return cube.angleTick * (desktop.x11DesktopNumber - 1);
    }

    Repeater3D {
        id: faceRepeater
        model: KWinComponents.VirtualDesktopModel {}
        delegate: CubeFace {
            targetScreen: cube.targetScreen
            faceSize: cube.faceSize
            elevationProgress: cube.elevationProgress
            windowElevationStep: cube.windowElevationStep
            maxTotalElevation: cube.maxTotalElevation
            dockElevation: cube.dockElevation
            floatDocksAboveWindows: cube.floatDocksAboveWindows
            faceOpacity: cube.faceOpacity
            showWindowShadows: cube.showWindowShadows
            shadowOpacity: cube.shadowOpacity
            clipOverhangingWindows: cube.clipOverhangingWindows

            // CubeFace is an unscaled 1:1 logical-pixel Node (no non-uniform scale distortion)
            eulerRotation.y: cube.angleTick * index
            position: {
                const transform = Qt.matrix4x4();
                transform.rotate(cube.angleTick * index, Qt.vector3d(0, 1, 0));
                return transform.times(Qt.vector3d(0, 0, cube.faceDistance));
            }
        }
    }
}
