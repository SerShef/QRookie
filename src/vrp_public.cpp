/*
 Copyright (c) 2024 glaumar <glaumar@geekgo.tech>

 This program is free software: you can redistribute it and/or modify
 it under the terms of the GNU General Public License as published by
 the Free Software Foundation, either version 3 of the License, or
 (at your option) any later version.

 This program is distributed in the hope that it will be useful,
 but WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 GNU General Public License for more details.

 You should have received a copy of the GNU General Public License
 along with this program. If not, see <https://www.gnu.org/licenses/>.
 */

#include "vrp_public.h"

#include <QCoroSignal>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>

namespace
{
// The fix from the README asks for a local vrp-public.json with blank
// baseUri/password fields that the user can fill with a custom mirror. When
// the file is blank we fall back to the current public mirror.
constexpr auto FALLBACK_BASE_URI = "https://go.srcdl1.xyz/";
constexpr auto FALLBACK_PASSWORD = "Z0w1OVZmZ1B4b0hS";
// Public mirror API key. The mirror now rejects requests without X-API-Key.
constexpr auto FALLBACK_API_KEY = "6ca62a7d57d5eff818789f441eac3af033877be9eed862865aea6d2afb6f2091";
// Old baked-in default from an earlier build; replace it with the blank
// template so users pick up the fallback mirror.
constexpr auto OBSOLETE_BASE_URI = "https://theapp.vrrookie.xyz/";

QByteArray blankConfigJson()
{
    QJsonObject config;
    config.insert("baseUri", "");
    config.insert("password", "");
    return QJsonDocument(config).toJson(QJsonDocument::Indented);
}

void setFallbackConfig(QString &base_url, QString &password, QString &api_key)
{
    base_url = FALLBACK_BASE_URI;
    password = QString(QByteArray::fromBase64(FALLBACK_PASSWORD));
    api_key = FALLBACK_API_KEY;
}
} // namespace

VrpPublic::VrpPublic(QObject *parent)
    : QObject(parent)
    , base_url_("")
    , password_("")
    , api_key_("")
    , manager_(nullptr)
{
}

QCoro::Task<bool> VrpPublic::update()
{
    // Create the blank template automatically, matching the local-mirror fix
    // described in the README.
    const QString file_path = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/qrookie/vrp-public.json";
    QDir().mkpath(QFileInfo(file_path).absolutePath());

    qDebug() << "Reading vrp-public.json from " << file_path;

    api_key_.clear();

    QFile file(file_path);
    if (!file.exists()) {
        if (file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
            file.write(blankConfigJson());
            file.close();
            qDebug() << "Created blank vrp-public.json at" << file_path;
        } else {
            qWarning() << "Could not create vrp-public.json at" << file_path;
        }
    }

    if (file.open(QIODevice::ReadOnly)) {
        const QByteArray data = file.readAll();
        file.close();

        QString api_key;
        auto [base_url, password] = parseJson(data, &api_key);
        if (!base_url.isEmpty() && !password.isEmpty()) {
            if (base_url == OBSOLETE_BASE_URI) {
                if (file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
                    file.write(blankConfigJson());
                    file.close();
                    qDebug() << "Replaced obsolete mirror defaults with blank vrp-public.json";
                }
            } else {
                base_url_ = base_url;
                password_ = password;
                api_key_ = api_key;
                co_return true;
            }
        }
    } else if (file.exists()) {
        qWarning() << "Could not read vrp-public.json:" << file_path;
    }

    qDebug() << "vrp-public.json is blank, using built-in public mirror";
    setFallbackConfig(base_url_, password_, api_key_);
    co_return !base_url_.isEmpty() && !password_.isEmpty();
}

// downloadJson is no longer needed for local file access, 
// but kept here for structural compatibility if your header requires it.
QCoro::Task<QPair<bool, QByteArray>> VrpPublic::downloadJson(const QString url)
{
    // This function is effectively deprecated by the local file logic in update()
    co_return QPair<bool, QByteArray>(false, QByteArray());
}

QPair<QString, QString> VrpPublic::parseJson(const QByteArray &json, QString *api_key)
{
    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull()) {
        qDebug() << "Parsing vrp-public.json Error: invalid json: " << json;
        return QPair<QString, QString>("", "");
    }

    QJsonObject obj = doc.object();
    if (obj.isEmpty()) {
        qDebug() << "Parsing vrp-public.json Error: empty json: " << json;
        return QPair<QString, QString>("", "");
    }

    QString base_url = obj["baseUri"].toString();
    // password is base64 encoded
    QString password = QString(QByteArray::fromBase64(obj["password"].toString().toUtf8()));
    if (api_key) {
        *api_key = obj["apiKey"].toString();
    }

    qDebug() << "Parsed vrp-public.json";
    return QPair<QString, QString>(base_url, password);
}
