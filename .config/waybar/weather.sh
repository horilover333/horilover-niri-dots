#!/usr/bin/env bash
curl -sf "https://wttr.in" | sed "s/+//g; s/  */ /g" || echo " --°C"
