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
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents
import "i18n.js" as I18n

KWinComponents.SceneEffect {
    id: effect

    property bool activated: false
    readonly property int animationDuration: Kirigami.Units.longDuration

    // Stored as a property to keep the component alive and clean up afterwards
    property var mainDelegate: KWinComponents.Workspace.desktops.length < 1
        ? Qt.createComponent("PlaceholderView.qml")
        : Qt.createComponent("ScreenView.qml")
    delegate: mainDelegate

    Instantiator {
        model: effect.configuration.BorderActivate
        KWinComponents.ScreenEdgeHandler {
            mode: KWinComponents.ScreenEdgeHandler.Pointer
            edge: modelData
            onActivated: effect.toggle();
        }
    }

    Instantiator {
        model: effect.configuration.TouchBorderActivate
        KWinComponents.ScreenEdgeHandler {
            mode: KWinComponents.ScreenEdgeHandler.Touch
            edge: modelData
            onActivated: effect.toggle();
        }
    }

    KWinComponents.ShortcutHandler {
        name: "Cube3DWindows"
        text: I18n.tr("Toggle PlasmaCube 3D (3D Windows)")
        sequence: "Meta+Shift+C"
        onActivated: effect.toggle();
    }

    Timer {
        id: deactivateTimer
        interval: effect.animationDuration
        repeat: false
        onTriggered: effect.visible = false
    }

    function toggle() {
        if (activated) {
            deactivate();
        } else {
            activate();
        }
    }

    function activate() {
        if (activated || deactivateTimer.running) {
            return;
        }
        visible = true;
        activated = true;
    }

    function deactivate() {
        if (!activated) {
            return;
        }
        activated = false;
        deactivateTimer.start();
    }
}
