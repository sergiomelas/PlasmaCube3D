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

Item {
    id: root

    readonly property bool busy: status.useMouse

    required property Camera camera

    property quaternion cameraRotation: Quaternion.fromEulerAngles(0, 0, 0)
    property real radius: 2000

    property real xSpeed: 10
    property real ySpeed: 10

    property bool xInvert: false
    property bool yInvert: false

    implicitWidth: parent.width
    implicitHeight: parent.height

    onCameraRotationChanged: root.updateCamera();
    onRadiusChanged: root.updateCamera();

    DragHandler {
        id: dragHandler
        target: null
        acceptedModifiers: Qt.NoModifier
        onCentroidChanged: {
            mouseMoved(Qt.vector2d(centroid.position.x, centroid.position.y), false);
        }

        onActiveChanged: {
            if (active) {
                mousePressed(Qt.vector2d(centroid.position.x, centroid.position.y));
            } else {
                mouseReleased(Qt.vector2d(centroid.position.x, centroid.position.y));
            }
        }
    }

    WheelHandler {
        id: wheelHandler
        orientation: Qt.Vertical
        target: null
        onWheel: event => {
            let delta = (event.inverted ? -1 : 1) * event.angleDelta.y * 0.01;
            root.radius = Math.max(200, root.radius + root.radius * 0.1 * delta);
        }
    }

    TapHandler {
        onTapped: root.forceActiveFocus()
    }

    function mousePressed(newPos) {
        root.forceActiveFocus();
        status.currentPos = newPos;
        status.lastPos = newPos;
        status.useMouse = true;
    }

    function mouseReleased(newPos) {
        status.useMouse = false;
    }

    function mouseMoved(newPos: vector2d) {
        status.currentPos = newPos;
    }

    function updateCamera() {
        const eulerRotation = root.cameraRotation.toEulerAngles();
        const theta = (eulerRotation.x + 90) * Math.PI / 180;
        const phi = eulerRotation.y * Math.PI / 180;

        camera.position = Qt.vector3d(radius * Math.sin(phi) * Math.sin(theta),
                                      radius * Math.cos(theta),
                                      radius * Math.cos(phi) * Math.sin(theta));
        camera.rotation = root.cameraRotation;
    }

    FrameAnimation {
        running: root.busy
        onTriggered: status.processInput(frameTime);
    }

    QtObject {
        id: status

        property bool useMouse: false

        property real minElevation: -80
        property real maxElevation: 80

        property vector2d lastPos: Qt.vector2d(0, 0)
        property vector2d currentPos: Qt.vector2d(0, 0)

        function processInput(dt) {
            if (useMouse) {
                const eulerRotation = root.cameraRotation.toEulerAngles();

                const pixelDelta = Qt.vector2d(lastPos.x - currentPos.x,
                                               lastPos.y - currentPos.y);
                lastPos = currentPos;

                let azimuthDelta = pixelDelta.x * xSpeed * dt;
                if (xInvert) {
                    azimuthDelta = -azimuthDelta;
                }
                let azimuth = (eulerRotation.y + azimuthDelta) % 360;

                let elevationDelta = pixelDelta.y * ySpeed * dt;
                if (yInvert) {
                    elevationDelta = -elevationDelta;
                }

                let elevation = eulerRotation.x + elevationDelta;
                if (elevation < minElevation) {
                    elevation = minElevation;
                } else if (elevation > maxElevation) {
                    elevation = maxElevation;
                }

                root.cameraRotation = Quaternion.fromEulerAngles(elevation, azimuth, 0);
            }
        }
    }
}
