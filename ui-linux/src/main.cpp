#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QIcon>
#include "backend.h"
#include "deployer.h"
#include "oauthservice.h"

#ifndef CR_VERSION
#define CR_VERSION "2.0.5"
#endif

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName("CloudRedirect");
    app.setApplicationName("CloudRedirect");
    app.setApplicationVersion(CR_VERSION);
    
    // Set window icon: try theme first, fall back to embedded resource
    QIcon appIcon = QIcon::fromTheme("cloudredirect");
    if (appIcon.isNull())
        appIcon = QIcon(":/icons/cloudredirect.png");
    app.setWindowIcon(appIcon);

    // Set desktop filename for Wayland compositor window matching
    app.setDesktopFileName("cloudredirect");

    // Use Breeze style on KDE, fallback to Fusion
    if (QQuickStyle::name().isEmpty())
        QQuickStyle::setStyle("org.kde.desktop");

    QQmlApplicationEngine engine;

    // Register backend singletons
    Backend backend;
    Deployer deployer;
    OAuthService oauthService;

    engine.rootContext()->setContextProperty("backend", &backend);
    engine.rootContext()->setContextProperty("deployer", &deployer);
    engine.rootContext()->setContextProperty("oauth", &oauthService);

    // Wire OAuth signals to backend
    QObject::connect(&oauthService, &OAuthService::authSucceeded, &backend, &Backend::refreshStatus);
    QObject::connect(&oauthService, &OAuthService::authSucceeded, &backend, &Backend::saveConfig);
    
    // Wire deployer signals to backend so Dashboard updates after deploy/undeploy
    QObject::connect(&deployer, &Deployer::checkCompleted, &backend, &Backend::refreshStatus);

    // Load QML from the compiled-in resource
    const QUrl url(QStringLiteral("qrc:/CloudRedirect/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
        &app, [url](QObject* obj, const QUrl& objUrl) {
            if (!obj && url == objUrl) {
                qCritical("QML load failed");
                QCoreApplication::exit(-1);
            }
        },
        Qt::QueuedConnection);
    engine.load(url);

    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
