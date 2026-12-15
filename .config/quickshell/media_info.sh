#!/usr/bin/env bash
playerctl status 2>/dev/null | head -n 1 || echo Stopped
playerctl metadata --format "{{title}}|||{{artist}}|||{{position}}|||{{mpris:length}}" 2>/dev/null | head -n 1
