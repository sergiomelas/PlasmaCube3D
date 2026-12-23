//
//  Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>
//  Copyright (C) 2022 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
//
//  This file is part of PlasmaCube 3D.
//  Derived from KDE Plasma 6 KWin Desktop Cube (GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL).
//
//  PlasmaCube 3D is free software: you can redistribute it and/or modify
//  it under the terms of the GNU General Public License as published by
//  the Free Software Foundation, either version 2 of the License, or
//  version 3 of the License.
//
//  PlasmaCube 3D is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program.  If not, see <https://www.gnu.org/licenses/>.
//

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
    property real slabThickness: 8.0
    property bool blackBackFace: true
    property real rockTime: 0.0
    property real rockBeat: 0.0
    property real rockIntensity: 0.0

    readonly property int faceCount: Math.max(1, faceRepeater.count)
    readonly property real angleTick: 360 / faceCount
    readonly property real faceDistance: {
        if (faceCount === 1) {
            return 0.0;
        }
        if (faceCount === 2) {
            // Back-to-back 2-desktop slab: front & rear faces sit flush on one shared thick slab
            return Math.max(2.0, slabThickness * 0.5 + 0.5);
        }
        return 0.5 * faceSize.width / Math.tan(angleTick * Math.PI / 360) + faceDisplacement;
    }

    function desktopAt(azimuth) {
        if (faceRepeater.count <= 0) {
            return null;
        }
        let index = Math.round(azimuth / angleTick) % faceRepeater.count;
        if (index < 0) {
            index += faceRepeater.count;
        }
        if (index === 0) {
            index = 0; // Normalize -0 to +0
        }
        const faceItem = faceRepeater.objectAt(index);
        return faceItem ? faceItem.desktop : null;
    }

    function desktopAzimuth(desktop) {
        if (!desktop) {
            return 0;
        }
        return cube.angleTick * (desktop.x11DesktopNumber - 1);
    }

    Repeater3D {
        id: faceRepeater
        model: KWinComponents.VirtualDesktopModel {}
        delegate: CubeFace {
            targetScreen: cube.targetScreen
            faceSize: cube.faceSize
            faceCount: cube.faceCount
            elevationProgress: cube.elevationProgress
            windowElevationStep: cube.windowElevationStep
            maxTotalElevation: cube.maxTotalElevation
            dockElevation: cube.dockElevation
            floatDocksAboveWindows: cube.floatDocksAboveWindows
            faceOpacity: cube.faceOpacity
            showWindowShadows: cube.showWindowShadows
            shadowOpacity: cube.shadowOpacity
            clipOverhangingWindows: cube.clipOverhangingWindows
            slabThickness: cube.slabThickness
            blackBackFace: cube.blackBackFace
            rockTime: cube.rockTime
            rockBeat: cube.rockBeat
            rockIntensity: cube.rockIntensity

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
