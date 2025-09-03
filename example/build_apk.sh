#!/bin/bash

# Set project name and date
PROJECT_NAME="sotaid"
DATE=$(date +%F)
ZIP_NAME="${PROJECT_NAME}_apk_${DATE}.zip"

# Navigate to project directory (update path if needed)
cd "$(dirname "$0")"

echo "🧹 Cleaning project..."
flutter clean

echo "📦 Getting dependencies..."
flutter pub get

echo "🚀 Building APK..."
# Try release build first, fall back to debug if it fails
if flutter build apk --split-per-abi --release; then
    echo "✅ Release build successful!"
    BUILD_TYPE="release"
    APK_PATTERN="app-*-release.apk"
else
    echo "⚠️ Release build failed, trying debug build..."
    if flutter build apk --debug; then
        echo "✅ Debug build successful!"
        BUILD_TYPE="debug"
        APK_PATTERN="app-debug.apk"
    else
        echo "❌ Both release and debug builds failed!"
        exit 1
    fi
fi

echo "🗜️ Zipping APKs..."
# Check if the flutter-apk directory exists
if [ ! -d "build/app/outputs/flutter-apk" ]; then
    echo "❌ Error: build/app/outputs/flutter-apk directory not found!"
    echo "Build may have failed or output structure is different."
    exit 1
fi

cd build/app/outputs/flutter-apk

# Find all APK files and zip them
APK_FILES=$(find . -name "*.apk" -type f | sed 's|^\./||' | tr '\n' ' ')
if [ -z "$APK_FILES" ]; then
    echo "❌ Error: No APK files found in build/app/outputs/flutter-apk/"
    exit 1
fi

echo "📦 Found APK files: $APK_FILES"
zip -r "$ZIP_NAME" $APK_FILES

echo "✅ Done! File created at: build/app/outputs/flutter-apk/$ZIP_NAME"
open . # opens the folder in Finder
