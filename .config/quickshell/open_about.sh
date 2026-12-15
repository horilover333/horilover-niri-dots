#!/usr/bin/env bash
pgrep -f "qs -p.*about.qml" >/dev/null || qs -p $HOME/.config/quickshell/about.qml
