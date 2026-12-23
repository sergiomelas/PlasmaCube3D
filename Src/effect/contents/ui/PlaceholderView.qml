//
//  Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>
//  Copyright (C) 2024 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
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
import QtQuick.Controls
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import "i18n.js" as I18n

Rectangle {
    color: Kirigami.Theme.backgroundColor
    focus: true

    TapHandler {
        onTapped: effect.deactivate();
    }

    PlasmaExtras.PlaceholderMessage {
        anchors.centerIn: parent
        width: parent.width - Kirigami.Units.gridUnit * 2
        iconName: "virtual-desktops"
        text: I18n.trDesktopCount(KWinComponents.Workspace.desktops.length)
        helpfulAction: Action {
            text: I18n.tr("Add Virtual Desktop")
            icon.name: "list-add-symbolic"
            onTriggered: KWinComponents.Workspace.createDesktop(KWinComponents.Workspace.desktops.length, "")
        }
    }

    Keys.onEscapePressed: effect.deactivate();
}
