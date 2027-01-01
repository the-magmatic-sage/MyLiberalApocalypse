#!/usr/bin/env bash
# Plays the browser build at http://localhost:8000
cd "$(dirname "$0")/../builds/web" && exec python3 -m http.server 8000 --bind 127.0.0.1
