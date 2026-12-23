//
//  Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>
//
//  This file is part of PlasmaCube 3D.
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

#include <KCModule>
#include <KConfigGroup>
#include <KConfigLoader>
#include <KLocalizedString>
#include <KLocalizedTranslator>
#include <KPluginFactory>
#include <KSharedConfig>

#include <QCheckBox>
#include <QColor>
#include <QColorDialog>
#include <QComboBox>
#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusVariant>
#include <QDir>
#include <QDragEnterEvent>
#include <QDragMoveEvent>
#include <QDropEvent>
#include <QEvent>
#include <QFile>
#include <QFileDialog>
#include <QFileInfo>
#include <QLabel>
#include <QLineEdit>
#include <QMimeData>
#include <QPushButton>
#include <QSlider>
#include <QSpinBox>
#include <QStackedWidget>
#include <QStandardPaths>
#include <QUiLoader>
#include <QUrl>
#include <QVBoxLayout>

static constexpr const char *kTranslationDomain = "kwin_effect_cube3dwindows";

class Cube3DWindowsEffectConfig : public KCModule
{
    Q_OBJECT

public:
    explicit Cube3DWindowsEffectConfig(QObject *parent, const KPluginMetaData &data)
        : KCModule(parent, data)
        , m_translator(new KLocalizedTranslator(this))
    {
        QCoreApplication::instance()->installTranslator(m_translator);

        auto *layout = new QVBoxLayout(widget());

        QString packageRoot = QStandardPaths::locate(
            QStandardPaths::GenericDataLocation,
            QStringLiteral("kwin/effects/cube3dwindows"),
            QStandardPaths::LocateDirectory);
        if (packageRoot.isEmpty()) {
            packageRoot = QStandardPaths::locate(
                QStandardPaths::GenericDataLocation,
                QStringLiteral("kwin-wayland/effects/cube3dwindows"),
                QStandardPaths::LocateDirectory);
        }
        if (packageRoot.isEmpty()) {
            layout->addWidget(new QLabel(i18nd(kTranslationDomain, "Could not locate PlasmaCube 3D effect package.")));
            return;
        }

        const QString localePath = packageRoot + QStringLiteral("/contents/locale");
        if (QFileInfo::exists(localePath)) {
            KLocalizedString::addDomainLocaleDir(kTranslationDomain, localePath);
        }
        m_translator->setTranslationDomain(QString::fromLatin1(kTranslationDomain));

        const QString xmlPath = packageRoot + QStringLiteral("/contents/config/main.xml");
        const QString uiPath = packageRoot + QStringLiteral("/contents/ui/config.ui");
        if (!QFileInfo::exists(xmlPath) || !QFileInfo::exists(uiPath)) {
            layout->addWidget(new QLabel(i18nd(kTranslationDomain, "Missing PlasmaCube 3D config files (main.xml / config.ui).")));
            return;
        }

        QFile xmlFile(xmlPath);
        KConfigGroup cg = KSharedConfig::openConfig(QStringLiteral("kwinrc"))
                              ->group(QStringLiteral("Effect-cube3dwindows"));
        auto *configLoader = new KConfigLoader(cg, &xmlFile, this);

        QUiLoader loader(this);
        loader.setLanguageChangeEnabled(true);
        QFile uiFile(uiPath);
        if (!uiFile.open(QFile::ReadOnly)) {
            layout->addWidget(new QLabel(i18nd(kTranslationDomain, "Unable to open config.ui.")));
            return;
        }
        m_form = loader.load(&uiFile, widget());
        uiFile.close();

        if (!m_form) {
            layout->addWidget(new QLabel(QStringLiteral("Failed to load config.ui: ") + loader.errorString()));
            return;
        }

        m_translator->addContextToMonitor(m_form->objectName());
        QEvent le(QEvent::LanguageChange);
        QCoreApplication::sendEvent(m_form, &le);

        layout->addWidget(m_form);
        addConfig(configLoader, m_form);

        // Inline file chooser + Dolphin drag-and-drop for 360-degree Sky Sphere bitmap
        m_skyEdit = m_form->findChild<QLineEdit *>(QStringLiteral("kcfg_SkySphereImage"));
        auto *browseBtn = m_form->findChild<QPushButton *>(QStringLiteral("button_BrowseSkySphere"));
        if (auto *skyHint = m_form->findChild<QLabel *>(QStringLiteral("label_SkySphereHint"))) {
            skyHint->setText(i18nd(
                kTranslationDomain,
                "Supports PNG, JPG, WebP, HDR, and EXR. Use Browse..., drag from Dolphin, "
                "or enter a path / file:// URL (empty = built-in)."));
        }
        if (m_skyEdit) {
            m_skyEdit->setAcceptDrops(true);
            m_skyEdit->installEventFilter(this);
        }
        if (m_skyEdit && browseBtn) {
            QLineEdit *skyEdit = m_skyEdit;
            browseBtn->setVisible(true);
            connect(browseBtn, &QPushButton::clicked, this, [this, skyEdit]() {
                QString startDir = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
                if (startDir.isEmpty()) {
                    startDir = QDir::homePath();
                }
                QString current = skyEdit->text().trimmed();
                if (current.startsWith(QStringLiteral("file://"))) {
                    current = QUrl(current).toLocalFile();
                }
                if (!current.isEmpty()) {
                    const QFileInfo fi(current);
                    if (fi.exists() && fi.dir().exists()) {
                        startDir = fi.dir().absolutePath();
                    }
                }

                const QString selected = QFileDialog::getOpenFileName(
                    widget(),
                    i18nd(kTranslationDomain, "Choose Sky Sphere Image"),
                    startDir,
                    i18nd(kTranslationDomain, "Sky Sphere Images (*.png *.jpg *.jpeg *.webp *.hdr *.exr);;All Files (*)"));
                if (!selected.isEmpty()) {
                    skyEdit->setText(selected);
                }
            });
        }

        // Inline color swatch button + color chooser for Solid Color background mode
        // (hides the raw hex QLineEdit, which remains the fallback in standalone .kpackage)
        auto *bgColorEdit = m_form->findChild<QLineEdit *>(QStringLiteral("kcfg_BackgroundColor"));
        auto *bgColorBtn = m_form->findChild<QPushButton *>(QStringLiteral("button_BackgroundColor"));
        if (bgColorEdit && bgColorBtn) {
            bgColorEdit->setVisible(false);
            bgColorBtn->setVisible(true);
            bgColorBtn->setText(QString());
            connect(bgColorEdit, &QLineEdit::textChanged, this, [this]() {
                updateColorSwatch();
            });
            connect(bgColorBtn, &QPushButton::clicked, this, [this, bgColorEdit]() {
                QColor initial(bgColorEdit->text().trimmed());
                if (!initial.isValid()) {
                    initial = QColor(QStringLiteral("#212427"));
                }
                const QColor chosen = QColorDialog::getColor(
                    initial,
                    widget(),
                    i18nd(kTranslationDomain, "Choose Solid Background Color"));
                if (chosen.isValid()) {
                    bgColorEdit->setText(chosen.name(QColor::HexRgb));
                }
            });
        }

        // Reactive UI enable/disable bindings
        if (auto *bgCombo = m_form->findChild<QComboBox *>(QStringLiteral("kcfg_Background"))) {
            connect(bgCombo, qOverload<int>(&QComboBox::currentIndexChanged), this, [this](int) {
                syncControlStates();
            });
        }
        if (auto *shadowCheck = m_form->findChild<QCheckBox *>(QStringLiteral("kcfg_ShowWindowShadows"))) {
            connect(shadowCheck, &QCheckBox::toggled, this, [this](bool) {
                syncControlStates();
            });
        }

        m_desktopCount = queryVirtualDesktopCount();
        syncControlStates();
    }

    ~Cube3DWindowsEffectConfig() override
    {
        if (m_translator && QCoreApplication::instance()) {
            QCoreApplication::instance()->removeTranslator(m_translator);
        }
    }

    void load() override
    {
        KCModule::load();
        m_desktopCount = queryVirtualDesktopCount();
        syncControlStates();
    }

    void defaults() override
    {
        KCModule::defaults();
        syncControlStates();
    }

    void save() override
    {
        KCModule::save();
        QDBusMessage msg = QDBusMessage::createMethodCall(
            QStringLiteral("org.kde.KWin"),
            QStringLiteral("/Effects"),
            QStringLiteral("org.kde.kwin.Effects"),
            QStringLiteral("reconfigureEffect"));
        msg << QStringLiteral("cube3dwindows");
        QDBusConnection::sessionBus().call(msg, QDBus::NoBlock);
    }

private:
    int queryVirtualDesktopCount() const
    {
        QDBusMessage msg = QDBusMessage::createMethodCall(
            QStringLiteral("org.kde.KWin"),
            QStringLiteral("/VirtualDesktopManager"),
            QStringLiteral("org.freedesktop.DBus.Properties"),
            QStringLiteral("Get"));
        msg << QStringLiteral("org.kde.KWin.VirtualDesktopManager") << QStringLiteral("count");
        const QDBusMessage reply = QDBusConnection::sessionBus().call(msg, QDBus::Block, 300);
        if (reply.type() == QDBusMessage::ReplyMessage && !reply.arguments().isEmpty()) {
            const QVariant outer = reply.arguments().first();
            const QVariant inner = outer.canConvert<QDBusVariant>()
                ? outer.value<QDBusVariant>().variant()
                : outer;
            bool ok = false;
            const int count = inner.toInt(&ok);
            if (ok && count > 0) {
                return count;
            }
        }
        return -1;
    }

    void updateColorSwatch()
    {
        if (!m_form) {
            return;
        }
        auto *bgColorEdit = m_form->findChild<QLineEdit *>(QStringLiteral("kcfg_BackgroundColor"));
        auto *bgColorBtn = m_form->findChild<QPushButton *>(QStringLiteral("button_BackgroundColor"));
        if (!bgColorEdit || !bgColorBtn) {
            return;
        }
        QColor c(bgColorEdit->text().trimmed());
        if (!c.isValid()) {
            c = QColor(QStringLiteral("#212427"));
        }
        const QString hex = c.name(QColor::HexRgb);
        bgColorBtn->setToolTip(i18nd(kTranslationDomain, "Solid background color (%1) — click to choose", hex));
        bgColorBtn->setStyleSheet(QStringLiteral(
            "QPushButton { background-color: %1; border: 1px solid #6b7280; border-radius: 4px; min-height: 26px; }")
            .arg(hex));
    }

    void syncControlStates()
    {
        if (!m_form) {
            return;
        }

        // Lock FaceOpacity to 100% opaque (disabled) when KWin reports <= 2 virtual desktops
        const bool opacityAllowed = (m_desktopCount < 0 || m_desktopCount >= 3);
        if (auto *w = m_form->findChild<QSpinBox *>(QStringLiteral("kcfg_FaceOpacity"))) {
            w->setEnabled(opacityAllowed);
        }
        if (auto *w = m_form->findChild<QSlider *>(QStringLiteral("slider_FaceOpacity"))) {
            w->setEnabled(opacityAllowed);
        }

        // Disable ShadowOpacity when drop shadows are turned off
        bool shadowsOn = true;
        if (auto *shadowCheck = m_form->findChild<QCheckBox *>(QStringLiteral("kcfg_ShowWindowShadows"))) {
            shadowsOn = shadowCheck->isChecked();
        }
        if (auto *w = m_form->findChild<QSpinBox *>(QStringLiteral("kcfg_ShadowOpacity"))) {
            w->setEnabled(shadowsOn);
        }
        if (auto *w = m_form->findChild<QSlider *>(QStringLiteral("slider_ShadowOpacity"))) {
            w->setEnabled(shadowsOn);
        }

        // Switch visible Solid Color vs. Sky Sphere stack page based on Background mode
        int bgIndex = 1;
        if (auto *bgCombo = m_form->findChild<QComboBox *>(QStringLiteral("kcfg_Background"))) {
            bgIndex = bgCombo->currentIndex();
        }
        if (auto *bgStack = m_form->findChild<QStackedWidget *>(QStringLiteral("backgroundStack"))) {
            if (bgIndex >= 0 && bgIndex < bgStack->count()) {
                bgStack->setCurrentIndex(bgIndex);
            }
        }

        updateColorSwatch();
    }

    bool eventFilter(QObject *watched, QEvent *event) override
    {
        if (watched == m_skyEdit && m_skyEdit) {
            if (event->type() == QEvent::DragEnter) {
                auto *de = static_cast<QDragEnterEvent *>(event);
                if (de->mimeData() && de->mimeData()->hasUrls()) {
                    de->acceptProposedAction();
                    return true;
                }
            } else if (event->type() == QEvent::DragMove) {
                auto *dm = static_cast<QDragMoveEvent *>(event);
                if (dm->mimeData() && dm->mimeData()->hasUrls()) {
                    dm->acceptProposedAction();
                    return true;
                }
            } else if (event->type() == QEvent::Drop) {
                auto *drop = static_cast<QDropEvent *>(event);
                if (drop->mimeData() && drop->mimeData()->hasUrls()) {
                    const QList<QUrl> urls = drop->mimeData()->urls();
                    if (!urls.isEmpty()) {
                        const QUrl &first = urls.first();
                        m_skyEdit->setText(first.isLocalFile() ? first.toLocalFile() : first.toString());
                        drop->acceptProposedAction();
                        return true;
                    }
                }
            }
        }
        return KCModule::eventFilter(watched, event);
    }

    KLocalizedTranslator *m_translator = nullptr;
    QWidget *m_form = nullptr;
    QLineEdit *m_skyEdit = nullptr;
    int m_desktopCount = -1;
};

K_PLUGIN_CLASS(Cube3DWindowsEffectConfig)

#include "cube3dwindows_config.moc"
