#!/usr/bin/env bash
# Makes the Android project files (not kept in git) and adds what Bags Count needs.
set -e
flutter --version
flutter create --platforms=android --org com.smartbiz --project-name bagscount . > /dev/null
python3 ci/patch_android.py
flutter pub get
