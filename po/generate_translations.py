#!/usr/bin/env python3
#
#  Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>
#
#  This file is part of PlasmaCube 3D.
#
#  PlasmaCube 3D is free software: you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation, either version 2 of the License, or
#  version 3 of the License.
#
#  PlasmaCube 3D is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License
#  along with this program.  If not, see <https://www.gnu.org/licenses/>.
#
# PlasmaCube 3D — Single-Source Monolithic Localization Generator
# Usage: python3 po/generate_translations.py
#
# Outputs:
#   - po/kwin_effect_cube3dwindows.pot & po/{zh_CN,it,es,fr,ca,de,uk,ru}.po (validated via msgfmt)
#   - build/locale/<lang>/LC_MESSAGES/kwin_effect_cube3dwindows.mo (packaged into contents/locale/)
#   - Localized Name[<lang>], Description[<lang>] & X-KWin-Config-TranslationDomain in Src/effect/metadata.json
#   - Src/effect/contents/ui/i18n.js (4 QML runtime strings)

import json
import os
import shutil
import subprocess
import sys

LANGUAGES = [
    {"code": "zh_CN", "name": "Simplified Chinese", "team": "Chinese (Simplified)"},
    {"code": "it",    "name": "Italian",            "team": "Italian"},
    {"code": "es",    "name": "Spanish",            "team": "Spanish"},
    {"code": "fr",    "name": "French",             "team": "French"},
    {"code": "ca",    "name": "Catalan",            "team": "Catalan"},
    {"code": "de",    "name": "German",             "team": "German"},
    {"code": "uk",    "name": "Ukrainian",          "team": "Ukrainian"},
    {"code": "ru",    "name": "Russian",            "team": "Russian"},
]

TRANSLATIONS = {
    # Metadata & Shortcut
    "PlasmaCube 3D (3D Windows)": {
        "zh_CN": "PlasmaCube 3D (3D 窗口)",
        "it":    "PlasmaCube 3D (Finestre 3D)",
        "es":    "PlasmaCube 3D (Ventanas 3D)",
        "fr":    "PlasmaCube 3D (Fenêtres 3D)",
        "ca":    "PlasmaCube 3D (Finestres 3D)",
        "de":    "PlasmaCube 3D (3D-Fenster)",
        "uk":    "PlasmaCube 3D (3D-вікна)",
        "ru":    "PlasmaCube 3D (3D-окна)",
    },
    "Arrange desktops in a 3D virtual cube with floating elevated windows and docks": {
        "zh_CN": "将虚拟桌面排列为带悬浮立体窗口和停靠栏的 3D 立方体",
        "it":    "Disponi i desktop in un cubo virtuale 3D con finestre e dock fluttuanti",
        "es":    "Organiza los escritorios en un cubo virtual 3D con ventanas y docks flotantes",
        "fr":    "Organise les bureaux en un cube virtuel 3D avec fenêtres et docks flottants",
        "ca":    "Organitza els escriptoris en un cub virtual 3D amb finestres i docks flotants",
        "de":    "Ordnet Arbeitsflächen als 3D-Würfel mit schwebenden Fenstern und Docks an",
        "uk":    "Розташовує стільниці у 3D-кубі з плаваючими піднятими вікнами та панелями",
        "ru":    "Располагает рабочие столы в 3D-кубе с парящими объёмными окнами и доками",
    },
    "Toggle PlasmaCube 3D (3D Windows)": {
        "zh_CN": "切换 PlasmaCube 3D (3D 窗口)",
        "it":    "Attiva/disattiva PlasmaCube 3D (Finestre 3D)",
        "es":    "Activar/desactivar PlasmaCube 3D (Ventanas 3D)",
        "fr":    "Basculer PlasmaCube 3D (Fenêtres 3D)",
        "ca":    "Commuta PlasmaCube 3D (Finestres 3D)",
        "de":    "PlasmaCube 3D (3D-Fenster) umschalten",
        "uk":    "Перемкнути PlasmaCube 3D (3D-вікна)",
        "ru":    "Переключить PlasmaCube 3D (3D-окна)",
    },

    # PlaceholderView.qml
    "At least 1 virtual desktop is required to display PlasmaCube 3D, but %1 is present": {
        "zh_CN": "显示 PlasmaCube 3D 至少需要 1 个虚拟桌面，当前有 %1 个",
        "it":    "È richiesto almeno 1 desktop virtuale per mostrare PlasmaCube 3D, ma ne è presente %1",
        "es":    "Se requiere al menos 1 escritorio virtual para mostrar PlasmaCube 3D, pero hay %1",
        "fr":    "Au moins 1 bureau virtuel est requis pour afficher PlasmaCube 3D, mais %1 est présent",
        "ca":    "Cal com a mínim 1 escriptori virtual per mostrar PlasmaCube 3D, però n'hi ha %1",
        "de":    "Mindestens 1 virtuelle Arbeitsfläche ist für PlasmaCube 3D erforderlich, vorhanden: %1",
        "uk":    "Для показу PlasmaCube 3D потрібна принаймні 1 віртуальна стільниця, але є %1",
        "ru":    "Для отображения PlasmaCube 3D требуется минимум 1 виртуальный рабочий стол, сейчас %1",
    },
    "At least 1 virtual desktop is required to display PlasmaCube 3D, but %1 are present": {
        "zh_CN": "显示 PlasmaCube 3D 至少需要 1 个虚拟桌面，当前有 %1 个",
        "it":    "È richiesto almeno 1 desktop virtuale per mostrare PlasmaCube 3D, ma ne sono presenti %1",
        "es":    "Se requiere al menos 1 escritorio virtual para mostrar PlasmaCube 3D, pero hay %1",
        "fr":    "Au moins 1 bureau virtuel est requis pour afficher PlasmaCube 3D, mais %1 sont présents",
        "ca":    "Cal com a mínim 1 escriptori virtual per mostrar PlasmaCube 3D, però n'hi ha %1",
        "de":    "Mindestens 1 virtuelle Arbeitsfläche ist für PlasmaCube 3D erforderlich, vorhanden: %1",
        "uk":    "Для показу PlasmaCube 3D потрібна принаймні 1 віртуальна стільниця, але є %1",
        "ru":    "Для отображения PlasmaCube 3D требуется минимум 1 виртуальный рабочий стол, сейчас %1",
    },
    "Add Virtual Desktop": {
        "zh_CN": "添加虚拟桌面",
        "it":    "Aggiungi desktop virtuale",
        "es":    "Añadir escritorio virtual",
        "fr":    "Ajouter un bureau virtuel",
        "ca":    "Afegeix un escriptori virtual",
        "de":    "Virtuelle Arbeitsfläche hinzufügen",
        "uk":    "Додати віртуальну стільницю",
        "ru":    "Добавить рабочий стол",
    },

    # Tab titles (&& escaped as stored in config.ui for KLocalizedTranslator)
    "3D Windows && Slabs": {
        "zh_CN": "3D 窗口与厚度",
        "it":    "Finestre 3D && Spessore",
        "es":    "Ventanas 3D && Grosor",
        "fr":    "Fenêtres 3D && Épaisseur",
        "ca":    "Finestres 3D && Gruix",
        "de":    "3D-Fenster && Tiefe",
        "uk":    "3D-вікна та товщина",
        "ru":    "3D-окна и толщина",
    },
    "Appearance && Shadows": {
        "zh_CN": "外观与阴影",
        "it":    "Aspetto && Ombre",
        "es":    "Apariencia && Sombras",
        "fr":    "Apparence && Ombres",
        "ca":    "Aparença && Ombres",
        "de":    "Aussehen && Schatten",
        "uk":    "Вигляд та тіні",
        "ru":    "Внешний вид и тени",
    },
    "Background && Sky Sphere": {
        "zh_CN": "背景与全景天空球",
        "it":    "Sfondo && Sky Sphere",
        "es":    "Fondo && Esfera celeste",
        "fr":    "Arrière-plan && Sphère céleste",
        "ca":    "Fons && Esfera celeste",
        "de":    "Hintergrund && Himmelskugel",
        "uk":    "Тло та небесна сфера",
        "ru":    "Фон и небесная сфера",
    },
    "Cube Geometry && Camera": {
        "zh_CN": "立方体几何与相机",
        "it":    "Geometria Cubo && Camera",
        "es":    "Geometría del cubo && Cámara",
        "fr":    "Géométrie du cube && Caméra",
        "ca":    "Geometria del cub && Càmera",
        "de":    "Würfelgeometrie && Kamera",
        "uk":    "Геометрія куба та камера",
        "ru":    "Геометрия куба и камера",
    },

    # Tab 1: 3D Windows & Slabs
    "Window Z-spacing (per layer):": {
        "zh_CN": "窗口 Z 轴间距 (每层)：",
        "it":    "Distanza Z finestre (per livello):",
        "es":    "Espaciado Z de ventanas (por capa):",
        "fr":    "Espacement Z des fenêtres (par couche) :",
        "ca":    "Espaiat Z de finestres (per capa):",
        "de":    "Fenster-Z-Abstand (pro Ebene):",
        "uk":    "Відступ вікон по Z (на шар):",
        "ru":    "Интервал окон по Z (на слой):",
    },
    "Maximum stack elevation:": {
        "zh_CN": "最大堆叠悬浮高度：",
        "it":    "Elevazione massima della pila:",
        "es":    "Elevación máxima de la pila:",
        "fr":    "Élévation maximale de la pile :",
        "ca":    "Elevació màxima de la pila:",
        "de":    "Maximale Stapelhöhe:",
        "uk":    "Максимальна висота стека:",
        "ru":    "Максимальная высота стека:",
    },
    "Panel / Dock elevation:": {
        "zh_CN": "面板 / 停靠栏高度：",
        "it":    "Elevazione pannelli / dock:",
        "es":    "Elevación de paneles / dock:",
        "fr":    "Élévation des panneaux / docks :",
        "ca":    "Elevació de panells / dock:",
        "de":    "Leisten- / Dock-Höhe:",
        "uk":    "Висота панелей / доків:",
        "ru":    "Высота панелей / доков:",
    },
    "3D screen & window thickness:": {
        "zh_CN": "3D 屏幕与窗口厚度：",
        "it":    "Spessore 3D schermi e finestre:",
        "es":    "Grosor 3D de pantallas y ventanas:",
        "fr":    "Épaisseur 3D des écrans et fenêtres :",
        "ca":    "Gruix 3D de pantalles i finestres:",
        "de":    "3D-Dicke von Bildschirmen & Fenstern:",
        "uk":    "3D-товщина екранів і вікон:",
        "ru":    "3D-толщина экранов и окон:",
    },
    "Solid black rear face on 3D slabs (uncheck for mirrored extruded content)": {
        "zh_CN": "3D 立体块背面为纯黑色（取消勾选则显示镜像背面内容）",
        "it":    "Retro nero pieno sugli spessori 3D (deseleziona per contenuto specchiato)",
        "es":    "Cara trasera negra sólida en bloques 3D (desmarcar para contenido reflejado)",
        "fr":    "Face arrière noire unie sur les blocs 3D (décocher pour contenu miroir)",
        "ca":    "Cara posterior negra sòlida als blocs 3D (desmarca per contingut reflectit)",
        "de":    "Schwarze Rückseite bei 3D-Blöcken (abwählen für gespiegelten Inhalt)",
        "uk":    "Суцільна чорна задня грань 3D-блоків (зніміть для дзеркального вмісту)",
        "ru":    "Сплошная чёрная обратная сторона 3D-блоков (снять для зеркального контента)",
    },
    "Float panels and docks above normal windows": {
        "zh_CN": "让面板和停靠栏始终悬浮在普通窗口之上",
        "it":    "Mantieni pannelli e dock sopra le finestre normali",
        "es":    "Mantener paneles y docks por encima de las ventanas normales",
        "fr":    "Faire flotter les panneaux et docks au-dessus des fenêtres normales",
        "ca":    "Mantén panells i docks per sobre de les finestres normals",
        "de":    "Leisten und Docks über normalen Fenstern schweben lassen",
        "uk":    "Тримати панелі та доки над звичайними вікнами",
        "ru":    "Держать панели и доки поверх обычных окон",
    },
    "Smoothly animate Z-elevation on cube open/close": {
        "zh_CN": "打开/关闭立方体时平滑动画过渡 Z 轴高度",
        "it":    "Anima fluidamente l'elevazione Z all'apertura/chiusura del cubo",
        "es":    "Animar suavemente la elevación Z al abrir/cerrar el cubo",
        "fr":    "Animer avec fluidité l'élévation Z à l'ouverture/fermeture du cube",
        "ca":    "Anima suaument l'elevació Z en obrir/tancar el cub",
        "de":    "Z-Anhebung beim Öffnen/Schließen sanft animieren",
        "uk":    "Плавно анімувати підйом по Z під час відкриття/закриття куба",
        "ru":    "Плавно анимировать подъём по Z при открытии/закрытии куба",
    },
    "Clip overhanging windows to cube face edges": {
        "zh_CN": "将超出屏幕边缘的窗口裁剪到立方体面边界内",
        "it":    "Ritaglia le finestre sporgenti ai bordi della faccia del cubo",
        "es":    "Recortar las ventanas que sobresalen a los bordes de la cara del cubo",
        "fr":    "Rogner les fenêtres qui dépassent aux bords de la face du cube",
        "ca":    "Retalla les finestres que sobresurten a les vores de la cara del cub",
        "de":    "Überstehende Fenster an den Würfelkanten abschneiden",
        "uk":    "Обрізати вікна, що виступають, по краях грані куба",
        "ru":    "Обрезать выступающие окна по краям грани куба",
    },

    # Tab 2: Appearance & Shadows
    "Cube face opacity:": {
        "zh_CN": "立方体面不透明度：",
        "it":    "Opacità delle facce del cubo:",
        "es":    "Opacidad de las caras del cubo:",
        "fr":    "Opacité des faces du cube :",
        "ca":    "Opacitat de les cares del cub:",
        "de":    "Deckkraft der Würfelseiten:",
        "uk":    "Непрозорість граней куба:",
        "ru":    "Непрозрачность граней куба:",
    },
    "Note: With 1 or 2 virtual desktops, face opacity is automatically locked to 100% opaque.": {
        "zh_CN": "注意：当只有 1 或 2 个虚拟桌面时，面不透明度会自动锁定为 100%。",
        "it":    "Nota: con 1 o 2 desktop virtuali l'opacità delle facce è bloccata automaticamente al 100%.",
        "es":    "Nota: con 1 o 2 escritorios virtuales, la opacidad de las caras se bloquea al 100%.",
        "fr":    "Remarque : avec 1 ou 2 bureaux virtuels, l'opacité des faces est verrouillée à 100 %.",
        "ca":    "Nota: amb 1 o 2 escriptoris virtuals, l'opacitat de les cares es bloqueja al 100%.",
        "de":    "Hinweis: Bei 1 oder 2 Arbeitsflächen wird die Deckkraft automatisch auf 100 % gesperrt.",
        "uk":    "Примітка: за наявності 1 або 2 стільниць непрозорість граней автоматично фіксується на 100%.",
        "ru":    "Примечание: при 1 или 2 рабочих столах непрозрачность граней автоматически фиксируется на 100%.",
    },
    "Project window drop shadows onto desktop face": {
        "zh_CN": "在桌面平面上投射窗口阴影",
        "it":    "Proietta le ombre delle finestre sulla faccia del desktop",
        "es":    "Proyectar sombras de las ventanas sobre la cara del escritorio",
        "fr":    "Projeter les ombres des fenêtres sur la face du bureau",
        "ca":    "Projecta ombres de les finestres sobre la cara de l'escriptori",
        "de":    "Fensterschatten auf die Arbeitsfläche projizieren",
        "uk":    "Проєктувати тіні вікон на площину стільниці",
        "ru":    "Проецировать тени окон на плоскость рабочего стола",
    },
    "Shadow opacity:": {
        "zh_CN": "阴影不透明度：",
        "it":    "Opacità ombre:",
        "es":    "Opacidad de sombra:",
        "fr":    "Opacité des ombres :",
        "ca":    "Opacitat de les ombres:",
        "de":    "Schattendeckkraft:",
        "uk":    "Непрозорість тіней:",
        "ru":    "Непрозрачность теней:",
    },

    # Tab 3: Background & Sky Sphere
    "Background mode:": {
        "zh_CN": "背景模式：",
        "it":    "Modalità sfondo:",
        "es":    "Modo de fondo:",
        "fr":    "Mode d'arrière-plan :",
        "ca":    "Mode de fons:",
        "de":    "Hintergrundmodus:",
        "uk":    "Режим тла:",
        "ru":    "Режим фона:",
    },
    "Solid Color": {
        "zh_CN": "纯色",
        "it":    "Colore pieno",
        "es":    "Color sólido",
        "fr":    "Couleur unie",
        "ca":    "Color sòlid",
        "de":    "Einfarbig",
        "uk":    "Суцільний колір",
        "ru":    "Сплошной цвет",
    },
    "Infinite Sky Sphere (Bitmap)": {
        "zh_CN": "无限全景天空球 (位图)",
        "it":    "Sky Sphere infinito (Bitmap)",
        "es":    "Esfera celeste infinita (Mapa de bits)",
        "fr":    "Sphère céleste infinie (Image)",
        "ca":    "Esfera celeste infinita (Imatge)",
        "de":    "Unendliche Himmelskugel (Bild)",
        "uk":    "Нескінченна небесна сфера (Зображення)",
        "ru":    "Бесконечная небесная сфера (Изображение)",
    },
    "Solid background color:": {
        "zh_CN": "纯色背景颜色：",
        "it":    "Colore sfondo pieno:",
        "es":    "Color de fondo sólido:",
        "fr":    "Couleur d'arrière-plan unie :",
        "ca":    "Color de fons sòlid:",
        "de":    "Hintergrundfarbe:",
        "uk":    "Суцільний колір тла:",
        "ru":    "Сплошной цвет фона:",
    },
    "Hex color (#RRGGBB) used when Background mode is set to Solid Color.": {
        "zh_CN": "背景模式设为纯色时使用的十六进制颜色 (#RRGGBB)。",
        "it":    "Colore esadecimale (#RRGGBB) usato in modalità Colore pieno.",
        "es":    "Color hexadecimal (#RRGGBB) usado en modo Color sólido.",
        "fr":    "Couleur hexadécimale (#RRGGBB) utilisée en mode Couleur unie.",
        "ca":    "Color hexadecimal (#RRGGBB) utilitzat en mode Color sòlid.",
        "de":    "Hex-Farbe (#RRGGBB) für den einfarbigen Hintergrundmodus.",
        "uk":    "Шістнадцятковий колір (#RRGGBB) для режиму суцільного тла.",
        "ru":    "Шестнадцатеричный цвет (#RRGGBB) для режима сплошного фона.",
    },
    "Pick Color...": {
        "zh_CN": "选择颜色...",
        "it":    "Scegli colore...",
        "es":    "Elegir color...",
        "fr":    "Choisir la couleur...",
        "ca":    "Tria color...",
        "de":    "Farbe wählen ...",
        "uk":    "Вибрати колір...",
        "ru":    "Выбрать цвет...",
    },
    "Open color picker for Solid Color background mode": {
        "zh_CN": "打开纯色背景颜色选择器",
        "it":    "Apri il selettore colore per lo sfondo pieno",
        "es":    "Abrir el selector de color para el fondo sólido",
        "fr":    "Ouvrir le sélecteur de couleur pour le fond uni",
        "ca":    "Obre el selector de color per al fons sòlid",
        "de":    "Farbauswahl für einfarbigen Hintergrund öffnen",
        "uk":    "Відкрити вибір кольору для суцільного тла",
        "ru":    "Открыть выбор цвета для сплошного фона",
    },
    "Sky sphere bitmap path:": {
        "zh_CN": "天空球图片路径：",
        "it":    "Percorso bitmap Sky Sphere:",
        "es":    "Ruta de imagen de la esfera celeste:",
        "fr":    "Chemin de l'image de la sphère :",
        "ca":    "Camí de la imatge de l'esfera:",
        "de":    "Pfad zur Himmelskugel-Grafik:",
        "uk":    "Шлях до зображення небесної сфери:",
        "ru":    "Путь к изображению небесной сферы:",
    },
    "/path/to/image.jpg or file:// URL (empty = built-in)": {
        "zh_CN": "/path/to/image.jpg 或 file:// URL（留空 = 内置）",
        "it":    "/percorso/immagine.jpg o URL file:// (vuoto = integrato)",
        "es":    "/ruta/imagen.jpg o URL file:// (vacío = integrado)",
        "fr":    "/chemin/image.jpg ou URL file:// (vide = intégré)",
        "ca":    "/camí/imatge.jpg o URL file:// (buit = integrat)",
        "de":    "/pfad/zum/bild.jpg oder file://-URL (leer = integriert)",
        "uk":    "/шлях/до/зображення.jpg або file:// URL (порожньо = вбудований)",
        "ru":    "/путь/к/изображению.jpg или file:// URL (пусто = встроенный)",
    },
    "Enter a local path / file:// URL, or use Copy Location in Dolphin and paste here (PNG, JPG, WebP, HDR, or EXR).": {
        "zh_CN": "输入本地路径 / file:// URL，或在 Dolphin 中使用“复制位置”并粘贴到此处（PNG、JPG、WebP、HDR、EXR）。",
        "it":    "Inserisci un percorso / URL file:// oppure usa 'Copia posizione' in Dolphin e incolla qui (PNG, JPG, WebP, HDR, EXR).",
        "es":    "Introduce una ruta / URL file:// o usa 'Copiar ubicación' en Dolphin y pégala aquí (PNG, JPG, WebP, HDR, EXR).",
        "fr":    "Saisissez un chemin / URL file:// ou utilisez « Copier l'emplacement » dans Dolphin et collez ici (PNG, JPG, WebP, HDR, EXR).",
        "ca":    "Introdueix un camí / URL file:// o usa 'Copia la ubicació' al Dolphin i enganxa-ho aquí (PNG, JPG, WebP, HDR, EXR).",
        "de":    "Lokalen Pfad / file://-URL eingeben oder in Dolphin „Adresse kopieren“ nutzen und hier einfügen (PNG, JPG, WebP, HDR, EXR).",
        "uk":    "Введіть шлях / file:// URL або скористайтеся «Копіювати адресу» у Dolphin і вставте сюди (PNG, JPG, WebP, HDR, EXR).",
        "ru":    "Введите путь / file:// URL или используйте «Копировать адрес» в Dolphin и вставьте сюда (PNG, JPG, WebP, HDR, EXR).",
    },
    "Browse...": {
        "zh_CN": "浏览...",
        "it":    "Sfoglia...",
        "es":    "Examinar...",
        "fr":    "Parcourir...",
        "ca":    "Navega...",
        "de":    "Durchsuchen ...",
        "uk":    "Огляд...",
        "ru":    "Обзор...",
    },
    "Open file chooser to select a sky-sphere bitmap": {
        "zh_CN": "打开文件选择器以选择天空球图片",
        "it":    "Apri il selettore file per scegliere una bitmap Sky Sphere",
        "es":    "Abrir el selector de archivos para elegir una imagen de esfera celeste",
        "fr":    "Ouvrir le sélecteur de fichiers pour choisir une image de sphère céleste",
        "ca":    "Obre el selector de fitxers per triar una imatge d'esfera celeste",
        "de":    "Dateiauswahl für eine Himmelskugel-Grafik öffnen",
        "uk":    "Відкрити вибір файлу для зображення небесної сфери",
        "ru":    "Открыть выбор файла для изображения небесной сферы",
    },
    "Supports PNG, JPG, WebP, HDR, and EXR. Enter a path / file:// URL, or use 'Copy Location' in Dolphin and paste here (empty = built-in).": {
        "zh_CN": "支持 PNG、JPG、WebP、HDR 和 EXR。输入路径 / file:// URL，或在 Dolphin 中使用“复制位置”并粘贴到此处（留空 = 内置）。",
        "it":    "Supporta PNG, JPG, WebP, HDR ed EXR. Inserisci un percorso / URL file:// oppure usa 'Copia posizione' in Dolphin e incolla qui (vuoto = integrato).",
        "es":    "Admite PNG, JPG, WebP, HDR y EXR. Introduce una ruta / URL file:// o usa 'Copiar ubicación' en Dolphin y pégala aquí (vacío = integrado).",
        "fr":    "Prend en charge PNG, JPG, WebP, HDR et EXR. Saisissez un chemin / URL file:// ou utilisez « Copier l'emplacement » dans Dolphin et collez ici (vide = intégré).",
        "ca":    "Admet PNG, JPG, WebP, HDR i EXR. Introdueix un camí / URL file:// o usa 'Copia la ubicació' al Dolphin i enganxa-ho aquí (buit = integrat).",
        "de":    "Unterstützt PNG, JPG, WebP, HDR und EXR. Pfad / file://-URL eingeben oder in Dolphin „Adresse kopieren“ nutzen und hier einfügen (leer = integriert).",
        "uk":    "Підтримує PNG, JPG, WebP, HDR та EXR. Введіть шлях / file:// URL або скористайтеся «Копіювати адресу» у Dolphin і вставте сюди (порожньо = вбудований).",
        "ru":    "Поддерживает PNG, JPG, WebP, HDR и EXR. Введите путь / file:// URL или используйте «Копировать адрес» в Dolphin и вставьте сюда (пусто = встроенный).",
    },
    "Supports PNG, JPG, WebP, HDR, and EXR. Use Browse..., drag from Dolphin, or enter a path / file:// URL (empty = built-in).": {
        "zh_CN": "支持 PNG、JPG、WebP、HDR 和 EXR。可点击“浏览...”、从 Dolphin 拖放，或输入路径 / file:// URL（留空 = 内置）。",
        "it":    "Supporta PNG, JPG, WebP, HDR ed EXR. Usa Sfoglia..., trascina da Dolphin o inserisci un percorso / URL file:// (vuoto = integrato).",
        "es":    "Admite PNG, JPG, WebP, HDR y EXR. Usa Examinar..., arrastra desde Dolphin o introduce una ruta / URL file:// (vacío = integrado).",
        "fr":    "Prend en charge PNG, JPG, WebP, HDR et EXR. Utilisez Parcourir..., glissez depuis Dolphin ou saisissez un chemin / URL file:// (vide = intégré).",
        "ca":    "Admet PNG, JPG, WebP, HDR i EXR. Usa Navega..., arrossega des de Dolphin o introdueix un camí / URL file:// (buit = integrat).",
        "de":    "Unterstützt PNG, JPG, WebP, HDR und EXR. Nutzen Sie Durchsuchen ..., ziehen Sie aus Dolphin oder geben Sie einen Pfad / eine file://-URL ein (leer = integriert).",
        "uk":    "Підтримує PNG, JPG, WebP, HDR та EXR. Скористайтеся Огляд..., перетягніть із Dolphin або введіть шлях / file:// URL (порожньо = вбудований).",
        "ru":    "Поддерживает PNG, JPG, WebP, HDR и EXR. Используйте Обзор..., перетащите из Dolphin или введите путь / file:// URL (пусто = встроенный).",
    },
    "Sky sphere blur:": {
        "zh_CN": "天空球模糊度：",
        "it":    "Sfocatura Sky Sphere:",
        "es":    "Desenfoque de esfera celeste:",
        "fr":    "Flou de la sphère céleste :",
        "ca":    "Desenfocament de l'esfera:",
        "de":    "Unschärfe der Himmelskugel:",
        "uk":    "Розмиття небесної сфери:",
        "ru":    "Размытие небесной сферы:",
    },
    "Sky sphere rotation:": {
        "zh_CN": "天空球旋转角度：",
        "it":    "Rotazione Sky Sphere:",
        "es":    "Rotación de esfera celeste:",
        "fr":    "Rotation de la sphère céleste :",
        "ca":    "Rotació de l'esfera:",
        "de":    "Drehung der Himmelskugel:",
        "uk":    "Обертання небесної сфери:",
        "ru":    "Поворот небесной сферы:",
    },
    "Sky sphere brightness:": {
        "zh_CN": "天空球亮度：",
        "it":    "Luminosità Sky Sphere:",
        "es":    "Brillo de esfera celeste:",
        "fr":    "Luminosité de la sphère céleste :",
        "ca":    "Brillantor de l'esfera:",
        "de":    "Helligkeit der Himmelskugel:",
        "uk":    "Яскравість небесної сфери:",
        "ru":    "Яркость небесной сферы:",
    },

    # Tab 4: Cube Geometry & Camera
    "Cube face displacement:": {
        "zh_CN": "立方体面位移：",
        "it":    "Distanza facce del cubo:",
        "es":    "Desplazamiento de caras del cubo:",
        "fr":    "Décalage des faces du cube :",
        "ca":    "Desplaçament de les cares del cub:",
        "de":    "Abstand der Würfelseiten:",
        "uk":    "Зміщення граней куба:",
        "ru":    "Смещение граней куба:",
    },
    "Camera distance factor:": {
        "zh_CN": "相机距离系数：",
        "it":    "Fattore distanza camera:",
        "es":    "Factor de distancia de cámara:",
        "fr":    "Facteur de distance caméra :",
        "ca":    "Factor de distància de càmera:",
        "de":    "Kamera-Abstandsfaktor:",
        "uk":    "Коефіцієнт відстані камери:",
        "ru":    "Коэффициент расстояния камеры:",
    },
    "Invert horizontal mouse drag": {
        "zh_CN": "反转水平鼠标拖动",
        "it":    "Inverti trascinamento orizzontale del mouse",
        "es":    "Invertir arrastre horizontal del ratón",
        "fr":    "Inverser le glissement horizontal de la souris",
        "ca":    "Inverteix l'arrossegament horitzontal del ratolí",
        "de":    "Horizontales Ziehen mit der Maus umkehren",
        "uk":    "Інвертувати горизонтальне перетягування мишею",
        "ru":    "Инвертировать горизонтальное перетаскивание мышью",
    },
    "Invert vertical mouse drag": {
        "zh_CN": "反转垂直鼠标拖动",
        "it":    "Inverti trascinamento verticale del mouse",
        "es":    "Invertir arrastre vertical del ratón",
        "fr":    "Inverser le glissement vertical de la souris",
        "ca":    "Inverteix l'arrossegament vertical del ratolí",
        "de":    "Vertikales Ziehen mit der Maus umkehren",
        "uk":    "Інвертувати вертикальне перетягування мишею",
        "ru":    "Инвертировать вертикальное перетаскивание мышью",
    },

    # Native C++ KCM dialog titles & errors
    "Choose Sky Sphere Image": {
        "zh_CN": "选择天空球图片",
        "it":    "Scegli immagine Sky Sphere",
        "es":    "Elegir imagen de esfera celeste",
        "fr":    "Choisir l'image de la sphère céleste",
        "ca":    "Tria imatge d'esfera celeste",
        "de":    "Himmelskugel-Bild wählen",
        "uk":    "Виберіть зображення небесної сфери",
        "ru":    "Выберите изображение небесной сферы",
    },
    "Sky Sphere Images (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;All Files (*)": {
        "zh_CN": "天空球图片 (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;所有文件 (*)",
        "it":    "Immagini Sky Sphere (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;Tutti i file (*)",
        "es":    "Imágenes de esfera celeste (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;Todos los archivos (*)",
        "fr":    "Images de sphère céleste (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;Tous les fichiers (*)",
        "ca":    "Imatges d'esfera celeste (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;Tots els fitxers (*)",
        "de":    "Himmelskugel-Bilder (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;Alle Dateien (*)",
        "uk":    "Зображення небесної сфери (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;Усі файли (*)",
        "ru":    "Изображения небесной сферы (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;Все файлы (*)",
    },
    "Choose Solid Background Color": {
        "zh_CN": "选择纯色背景颜色",
        "it":    "Scegli colore di sfondo pieno",
        "es":    "Elegir color de fondo sólido",
        "fr":    "Choisir la couleur d'arrière-plan unie",
        "ca":    "Tria el color de fons sòlid",
        "de":    "Hintergrundfarbe wählen",
        "uk":    "Виберіть суцільний колір тла",
        "ru":    "Выберите сплошной цвет фона",
    },
    "Solid background color (%1) — click to choose": {
        "zh_CN": "纯色背景 (%1) — 点击选择",
        "it":    "Colore sfondo pieno (%1) — clicca per scegliere",
        "es":    "Color de fondo sólido (%1) — clic para elegir",
        "fr":    "Couleur de fond unie (%1) — cliquer pour choisir",
        "ca":    "Color de fons sòlid (%1) — clic per triar",
        "de":    "Hintergrundfarbe (%1) — zum Auswählen klicken",
        "uk":    "Суцільний колір тла (%1) — натисніть для вибору",
        "ru":    "Сплошной цвет фона (%1) — нажмите для выбора",
    },
    "Could not locate PlasmaCube 3D effect package.": {
        "zh_CN": "找不到 PlasmaCube 3D 特效包。",
        "it":    "Impossibile trovare il pacchetto effetto PlasmaCube 3D.",
        "es":    "No se pudo localizar el paquete del efecto PlasmaCube 3D.",
        "fr":    "Impossible de trouver le paquet d'effet PlasmaCube 3D.",
        "ca":    "No s'ha pogut trobar el paquet d'efecte PlasmaCube 3D.",
        "de":    "Das PlasmaCube-3D-Effektpaket konnte nicht gefunden werden.",
        "uk":    "Не вдалося знайти пакунок ефекту PlasmaCube 3D.",
        "ru":    "Не удалось найти пакет эффекта PlasmaCube 3D.",
    },
    "Missing PlasmaCube 3D config files (main.xml / config.ui).": {
        "zh_CN": "缺少 PlasmaCube 3D 配置文件 (main.xml / config.ui)。",
        "it":    "File di configurazione PlasmaCube 3D mancanti (main.xml / config.ui).",
        "es":    "Faltan archivos de configuración de PlasmaCube 3D (main.xml / config.ui).",
        "fr":    "Fichiers de configuration PlasmaCube 3D manquants (main.xml / config.ui).",
        "ca":    "Falten fitxers de configuració de PlasmaCube 3D (main.xml / config.ui).",
        "de":    "Fehlende PlasmaCube-3D-Konfigurationsdateien (main.xml / config.ui).",
        "uk":    "Відсутні файли конфігурації PlasmaCube 3D (main.xml / config.ui).",
        "ru":    "Отсутствуют файлы конфигурации PlasmaCube 3D (main.xml / config.ui).",
    },
    "Unable to open config.ui.": {
        "zh_CN": "无法打开 config.ui。",
        "it":    "Impossibile aprire config.ui.",
        "es":    "No se pudo abrir config.ui.",
        "fr":    "Impossible d'ouvrir config.ui.",
        "ca":    "No s'ha pogut obrir config.ui.",
        "de":    "config.ui konnte nicht geöffnet werden.",
        "uk":    "Не вдалося відкрити config.ui.",
        "ru":    "Не удалось открыть config.ui.",
    },
}

QML_KEYS = [
    "Toggle PlasmaCube 3D (3D Windows)",
    "At least 1 virtual desktop is required to display PlasmaCube 3D, but %1 is present",
    "At least 1 virtual desktop is required to display PlasmaCube 3D, but %1 are present",
    "Add Virtual Desktop",
]


def po_escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def c_escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def read_version(repo_root: str) -> str:
    vpath = os.path.join(repo_root, "VERSION")
    if os.path.exists(vpath):
        with open(vpath, "r", encoding="utf-8") as f:
            for line in f:
                if line.startswith("Version="):
                    return line.split("=", 1)[1].strip()
    return "0.1.2"


def generate_po_and_mo_files(repo_root: str, version: str) -> None:
    po_dir = os.path.join(repo_root, "po")
    locale_root = os.path.join(repo_root, "build", "locale")
    os.makedirs(po_dir, exist_ok=True)
    if os.path.exists(locale_root):
        shutil.rmtree(locale_root)
    os.makedirs(locale_root, exist_ok=True)
    keys = sorted(TRANSLATIONS.keys())

    pot_path = os.path.join(po_dir, "kwin_effect_cube3dwindows.pot")
    with open(pot_path, "w", encoding="utf-8") as f:
        f.write(
            "# PlasmaCube 3D — POT Translation Template\n"
            "# Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>\n"
            "# This file is distributed under the same GPL-2.0/GPL-3.0 license as PlasmaCube 3D.\n"
            'msgid ""\n'
            'msgstr ""\n'
            f'"Project-Id-Version: kwin-effect-cube3dwindows {version}\\n"\n'
            '"Report-Msgid-Bugs-To: sergiomelas@gmail.com\\n"\n'
            '"MIME-Version: 1.0\\n"\n'
            '"Content-Type: text/plain; charset=UTF-8\\n"\n'
            '"Content-Transfer-Encoding: 8bit\\n"\n\n'
        )
        for k in keys:
            f.write(f'msgid "{po_escape(k)}"\nmsgstr ""\n\n')

    msgfmt_bin = shutil.which("msgfmt")
    if not msgfmt_bin:
        raise RuntimeError("msgfmt (GNU gettext) is required to compile contents/locale/*.mo catalogs.")

    for lang in LANGUAGES:
        code = lang["code"]
        po_path = os.path.join(po_dir, f"{code}.po")
        mo_dir = os.path.join(locale_root, code, "LC_MESSAGES")
        os.makedirs(mo_dir, exist_ok=True)
        mo_path = os.path.join(mo_dir, "kwin_effect_cube3dwindows.mo")
        mapped = 0
        with open(po_path, "w", encoding="utf-8") as f:
            f.write(
                f"# {lang['name']} translations for PlasmaCube 3D.\n"
                "# Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>\n"
                "# This file is distributed under the same GPL-2.0/GPL-3.0 license as PlasmaCube 3D.\n"
                'msgid ""\n'
                'msgstr ""\n'
                f'"Project-Id-Version: kwin-effect-cube3dwindows {version}\\n"\n'
                '"Report-Msgid-Bugs-To: sergiomelas@gmail.com\\n"\n'
                '"PO-Revision-Date: 2026-12-28 00:00+0000\\n"\n'
                '"Last-Translator: Sergio Melas <sergiomelas@gmail.com>\\n"\n'
                f'"Language-Team: {lang["team"]}\\n"\n'
                f'"Language: {code}\\n"\n'
                '"MIME-Version: 1.0\\n"\n'
                '"Content-Type: text/plain; charset=UTF-8\\n"\n'
                '"Content-Transfer-Encoding: 8bit\\n"\n\n'
            )
            for k in keys:
                val = TRANSLATIONS[k].get(code, "")
                if val:
                    mapped += 1
                f.write(f'msgid "{po_escape(k)}"\nmsgstr "{po_escape(val)}"\n\n')

        res = subprocess.run([msgfmt_bin, "-c", "-v", po_path, "-o", mo_path],
                             capture_output=True, text=True, check=True)
        stat = res.stderr.strip().replace("\n", " ")
        print(f"[i18n] [{code}] {lang['name']}: {mapped}/{len(keys)} ({stat})")


def update_metadata_json(repo_root: str) -> None:
    meta_path = os.path.join(repo_root, "Src", "effect", "metadata.json")
    with open(meta_path, "r", encoding="utf-8") as f:
        data = json.load(f)

    kplugin = data["KPlugin"]
    en_name = "PlasmaCube 3D (3D Windows)"
    en_desc = "Arrange desktops in a 3D virtual cube with floating elevated windows and docks"
    kplugin["Name"] = en_name
    kplugin["Description"] = en_desc

    for key in list(kplugin.keys()):
        if key.startswith("Name[") or key.startswith("Description["):
            del kplugin[key]

    for lang in LANGUAGES:
        code = lang["code"]
        kplugin[f"Name[{code}]"] = TRANSLATIONS[en_name][code]
        kplugin[f"Description[{code}]"] = TRANSLATIONS[en_desc][code]

    data["KPlugin"] = {k: kplugin[k] for k in sorted(kplugin.keys())}
    data["X-KWin-Config-TranslationDomain"] = "kwin_effect_cube3dwindows"

    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=4, ensure_ascii=False)
        f.write("\n")


def generate_qml_i18n(repo_root: str) -> None:
    js_path = os.path.join(repo_root, "Src", "effect", "contents", "ui", "i18n.js")
    qml_table = {}
    for lang in LANGUAGES:
        code = lang["code"]
        qml_table[code] = {k: TRANSLATIONS[k][code] for k in QML_KEYS}

    content = (
        "//\n"
        "//  Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>\n"
        "//\n"
        "//  Auto-generated by po/generate_translations.py — do not edit by hand.\n"
        "//  This file is part of PlasmaCube 3D (GPL-2.0-or-later / GPL-3.0-or-later).\n"
        "//\n\n"
        ".pragma library\n\n"
        f"const _CATALOG = {json.dumps(qml_table, indent=4, ensure_ascii=False)};\n\n"
        "function _resolveLang() {\n"
        "    const raw = (Qt.locale().name || '').replace('-', '_');\n"
        "    if (_CATALOG[raw]) return raw;\n"
        "    const base = raw.split('_')[0];\n"
        "    if (_CATALOG[base]) return base;\n"
        "    if (base === 'zh') return 'zh_CN';\n"
        "    return '';\n"
        "}\n\n"
        "function tr(key) {\n"
        "    const lang = _resolveLang();\n"
        "    if (lang && _CATALOG[lang] && _CATALOG[lang][key]) {\n"
        "        return _CATALOG[lang][key];\n"
        "    }\n"
        "    return key;\n"
        "}\n\n"
        "function trDesktopCount(count) {\n"
        "    const key = (count === 1)\n"
        "        ? 'At least 1 virtual desktop is required to display PlasmaCube 3D, but %1 is present'\n"
        "        : 'At least 1 virtual desktop is required to display PlasmaCube 3D, but %1 are present';\n"
        "    return tr(key).replace('%1', String(count));\n"
        "}\n"
    )
    with open(js_path, "w", encoding="utf-8") as f:
        f.write(content)


def main() -> int:
    script_dir = os.path.dirname(os.path.abspath(__file__))
    repo_root = os.path.dirname(script_dir)
    version = read_version(repo_root)

    missing = []
    for k, m in TRANSLATIONS.items():
        for lang in LANGUAGES:
            if not m.get(lang["code"]):
                missing.append((lang["code"], k))
    if missing:
        print(f"[FAIL] Missing {len(missing)} translations: {missing[:5]}", file=sys.stderr)
        return 1

    generate_po_and_mo_files(repo_root, version)
    update_metadata_json(repo_root)
    generate_qml_i18n(repo_root)
    # Remove any legacy generated C++ header
    legacy_hdr = os.path.join(repo_root, "build", "kcm_i18n.h")
    if os.path.exists(legacy_hdr):
        os.remove(legacy_hdr)
    print(f"[i18n] OK: {len(TRANSLATIONS)} strings x {len(LANGUAGES)} languages (+ English) compiled to contents/locale/*.mo.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
