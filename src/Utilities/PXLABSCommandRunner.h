/****************************************************************************
 *
 * (c) 2009-2024 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

#pragma once

#include <QObject>
#include <QProcess>

class PXLABSCommandRunner : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool    running       READ running       NOTIFY runningChanged)
    Q_PROPERTY(QString lastOutput    READ lastOutput    NOTIFY outputChanged)
    Q_PROPERTY(QString lastError     READ lastError     NOTIFY outputChanged)
    Q_PROPERTY(int     lastExitCode  READ lastExitCode  NOTIFY outputChanged)

public:
    explicit PXLABSCommandRunner(QObject* parent = nullptr);

    Q_INVOKABLE void run(const QString& commandLine);
    Q_INVOKABLE void cancel();

    bool running() const { return _running; }
    QString lastOutput() const { return _lastOutput; }
    QString lastError() const { return _lastError; }
    int lastExitCode() const { return _lastExitCode; }

signals:
    void runningChanged();
    void outputChanged();

private:
    void _setRunning(bool running);
    void _appendOutput(const QByteArray& data);
    void _appendError(const QByteArray& data);

    QProcess _process;
    bool _running = false;
    QString _lastOutput;
    QString _lastError;
    int _lastExitCode = -1;
};
