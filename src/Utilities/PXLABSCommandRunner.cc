/****************************************************************************
 *
 * (c) 2009-2024 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

#include "PXLABSCommandRunner.h"

#include <QCoreApplication>

PXLABSCommandRunner::PXLABSCommandRunner(QObject* parent)
    : QObject(parent)
{
    connect(&_process, &QProcess::readyReadStandardOutput, this, [this]() {
        _appendOutput(_process.readAllStandardOutput());
    });
    connect(&_process, &QProcess::readyReadStandardError, this, [this]() {
        _appendError(_process.readAllStandardError());
    });
    connect(&_process, &QProcess::finished, this, [this](int exitCode, QProcess::ExitStatus) {
        _lastExitCode = exitCode;
        _setRunning(false);
        emit outputChanged();
    });
}

void PXLABSCommandRunner::run(const QString& commandLine)
{
    const QString trimmed = commandLine.trimmed();
    if (trimmed.isEmpty()) {
        return;
    }

    if (_running) {
        _process.kill();
        _process.waitForFinished(1000);
    }

    _lastOutput.clear();
    _lastError.clear();
    _lastExitCode = -1;

    QStringList commandParts = QProcess::splitCommand(trimmed);
    if (commandParts.isEmpty()) {
        _lastError = QStringLiteral("Invalid command line");
        emit outputChanged();
        return;
    }
    const QString program = commandParts.takeFirst();
    const QStringList args = commandParts;

    _process.start(program, args);
    _setRunning(true);
}

void PXLABSCommandRunner::cancel()
{
    if (_running) {
        _process.kill();
        _process.waitForFinished(1000);
        _setRunning(false);
    }
}

void PXLABSCommandRunner::_setRunning(bool running)
{
    if (_running == running) {
        return;
    }
    _running = running;
    emit runningChanged();
}

void PXLABSCommandRunner::_appendOutput(const QByteArray& data)
{
    if (!data.isEmpty()) {
        _lastOutput += QString::fromLocal8Bit(data);
        emit outputChanged();
    }
}

void PXLABSCommandRunner::_appendError(const QByteArray& data)
{
    if (!data.isEmpty()) {
        _lastError += QString::fromLocal8Bit(data);
        emit outputChanged();
    }
}
