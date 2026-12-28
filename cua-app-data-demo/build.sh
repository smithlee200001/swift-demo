#!/bin/bash
# 编译两个独立身份的演示应用，Owner 的沙箱由 macOS 管理。
set -euo pipefail

demo_directory="$(cd "$(dirname "$0")" && pwd)"
demo_suffix="$(basename "$demo_directory" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9')"
owner_identifier="org.example.${demo_suffix}.owner"
probe_identifier="org.example.${demo_suffix}.probe"
mkdir -p "$demo_directory/dist"

# 对每个应用写入独立标识、双语资源及 Info.plist。
for application_name in CUADataOwner CUAPermissionDemo; do
    application_directory="$demo_directory/dist/$application_name.app"
    mkdir -p "$application_directory/Contents/MacOS"
    mkdir -p "$application_directory/Contents/Resources/en.lproj"
    mkdir -p "$application_directory/Contents/Resources/zh-Hans.lproj"
    application_identifier="$probe_identifier"
    compiler_arguments=(-D DATA_PROBE)
    if [ "$application_name" = CUADataOwner ]; then
        application_identifier="$owner_identifier"
        compiler_arguments=(-D DATA_OWNER)
    fi
    xcrun swiftc -swift-version 5 -parse-as-library -target arm64-apple-macosx14.0 \
        -module-cache-path "$demo_directory/module-cache" \
        "${compiler_arguments[@]}" "$demo_directory/main.swift" \
        -o "$application_directory/Contents/MacOS/$application_name"
    cp "$demo_directory/Info.plist" "$application_directory/Contents/Info.plist"
    /usr/bin/plutil -insert CFBundleIdentifier -string "$application_identifier" "$application_directory/Contents/Info.plist"
    /usr/bin/plutil -insert CFBundleExecutable -string "$application_name" "$application_directory/Contents/Info.plist"
    /usr/bin/plutil -insert CFBundleName -string "$application_name" "$application_directory/Contents/Info.plist"
    /usr/bin/plutil -insert CFBundlePackageType -string APPL "$application_directory/Contents/Info.plist"
    /usr/bin/plutil -insert CFBundleVersion -string 1 "$application_directory/Contents/Info.plist"
    /usr/bin/plutil -insert LSMinimumSystemVersion -string 14.0 "$application_directory/Contents/Info.plist"
    /usr/bin/plutil -insert NSPrincipalClass -string NSApplication "$application_directory/Contents/Info.plist"
    /usr/bin/plutil -insert DemoOwnerBundleIdentifier -string "$owner_identifier" "$application_directory/Contents/Info.plist"
    /usr/bin/plutil -insert CFBundleDevelopmentRegion -string en "$application_directory/Contents/Info.plist"
    cp "$demo_directory/en.strings" "$application_directory/Contents/Resources/en.lproj/Localizable.strings"
    cp "$demo_directory/zh-Hans.strings" "$application_directory/Contents/Resources/zh-Hans.lproj/Localizable.strings"
    if [ "$application_name" = CUADataOwner ]; then
        /usr/bin/codesign --force --sign - --entitlements "$demo_directory/owner.entitlements" "$application_directory"
    else
        /usr/bin/codesign --force --sign - "$application_directory"
    fi
    /usr/bin/codesign --verify --strict "$application_directory"
done
printf 'Demo apps built successfully in %s/dist\n' "$demo_directory"
