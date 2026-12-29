#!/bin/bash
# ============================================================================
# ADK_MVP 构建脚本：Vue WebUI + C++ 引擎（arm64-v8a/本机）+ 组装模块 + 打包 zip
#
# 目录约定:
#   src/      引擎源码
#   frontend/ Vue 3 前端源码
#   module/   模块本体（module.prop 等 + webroot）
#   build/    编译中间产物
#   dist/     发布产物（ADK_MVP-v<版本>.zip、.sha256、update.json、changelog.md）
#
# 用法:
#   ./build.sh                 # 有 NDK 用 NDK clang，否则用本机静态 g++
#   NDK=/path/to/ndk ./build.sh
#   RELEASE_CHANNEL=preview ./build.sh
# ============================================================================
set -e

HERE="$(cd "$(dirname "$0")" && pwd)"
# module.prop 是版本号的唯一来源，同时注入二进制与产物文件名。
VERSION_RAW="$(sed -n 's/^version=//p' "$HERE/module/module.prop")"
VERSION="${VERSION_RAW#v}"
VERSION_CODE="$(sed -n 's/^versionCode=//p' "$HERE/module/module.prop")"
RELEASE_CHANNEL="${RELEASE_CHANNEL:-stable}"
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] ||
   [[ ! "$VERSION_CODE" =~ ^[0-9]+$ ]] || [ "$VERSION_CODE" -lt 2 ]; then
  echo "❌ module.prop 的 version/versionCode 非法"
  exit 1
fi
case "$RELEASE_CHANNEL" in
  stable) ;;
  preview) VERSION_CODE=$((VERSION_CODE - 1)) ;;
  *) echo "invalid RELEASE_CHANNEL (stable|preview)"; exit 1 ;;
esac

DIST="$HERE/dist"
[ "$RELEASE_CHANNEL" = preview ] && DIST="$DIST/preview"
BIN="$HERE/build/adk_mvp"
mkdir -p "$HERE/build" "$DIST"

echo "[1/4] 构建 Vue WebUI..."
command -v npm >/dev/null 2>&1 || { echo "❌ 请先安装 Node.js 22.12+ 或 24 LTS（含 npm）"; exit 1; }
if [ ! -d "$HERE/frontend/node_modules" ]; then
  npm --prefix "$HERE/frontend" ci --include=dev --no-audit --no-fund
fi
npm --prefix "$HERE/frontend" run build
python3 "$HERE/tests/test_webui_contract.py" "$HERE/module/webroot/index.html"

echo "[2/4] 编译引擎 (${RELEASE_CHANNEL})..."
if [ -n "${NDK:-}" ] && [ -d "${NDK:-}" ]; then
  # 优先使用 Android NDK clang（动态链接 bionic，体积更小）。
  HOST_PREFIX=$(uname -s | tr '[:upper:]' '[:lower:]')
  HOST_ARCH=$(uname -m)
  CXX=
  for tag in "$HOST_PREFIX-$HOST_ARCH" "$HOST_PREFIX-x86_64" \
             "$HOST_PREFIX-arm64" "$HOST_PREFIX-aarch64"; do
    candidate="$NDK/toolchains/llvm/prebuilt/$tag/bin/aarch64-linux-android31-clang++"
    if [ -x "$candidate" ]; then CXX="$candidate"; break; fi
  done
  if [ -z "$CXX" ]; then
    echo "❌ NDK 中未找到 aarch64-linux-android31-clang++"
    exit 1
  fi
  $CXX -std=c++17 -O2 -Wall -Wextra -Wpedantic -fvisibility=hidden \
    -DMODULE_VERSION="\"$VERSION\"" -DMODULE_VERSION_CODE="$VERSION_CODE" \
    -DMODULE_RELEASE_CHANNEL="\"$RELEASE_CHANNEL\"" \
    -Wl,--gc-sections -ffunction-sections -fdata-sections -Wl,-s \
    -Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384 \
    -static-libstdc++ -o "$BIN" "$HERE"/src/*.cpp -lz -ldl
  python3 "$HERE/tests/validate_android_elf.py" "$BIN"
else
  # 本机静态 glibc 回退（体积优化构建，等价于已发布版本）。
  g++ -std=c++17 -Os -flto -fvisibility=hidden -ffunction-sections -fdata-sections \
    -Wl,--gc-sections -Wl,-s -pthread -I"$HERE/src" -DADK_MVP_DISABLE_LIBCURL \
    -DMODULE_VERSION="\"$VERSION\"" -DMODULE_VERSION_CODE="$VERSION_CODE" \
    -DMODULE_RELEASE_CHANNEL="\"$RELEASE_CHANNEL\"" \
    -static -o "$BIN" "$HERE"/src/*.cpp -lz -ldl -lpthread
fi
echo "    二进制: $(du -h "$BIN" | cut -f1)"

echo "[3/4] 组装模块..."
PKG="$HERE/build/module_stage"
rm -rf "$PKG"
mkdir -p "$PKG"
cp -a "$HERE/module/." "$PKG/"
cp "$BIN" "$PKG/adk_mvp"
cp "$HERE/README.md" "$HERE/LICENSE" "$PKG/"
python3 "$HERE/scripts/package_channel.py" "$PKG/module.prop" "$RELEASE_CHANNEL" "$VERSION_CODE"
chmod 755 "$PKG/adk_mvp" "$PKG"/*.sh
chmod 644 "$PKG/module.prop" "$PKG"/webroot/index.html "$PKG"/*.md "$PKG"/*.txt

echo "[4/4] 打包 zip + 更新元数据..."
ZIP="$DIST/ADK_MVP-v${VERSION}.zip"
SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-315532800}" \
  python3 "$HERE/scripts/package_module.py" "$PKG" "$ZIP"
python3 "$HERE/scripts/release_metadata.py" "$ZIP" "$HERE/CHANGELOG.md"
python3 "$HERE/tests/validate_manager_update.py" "$ZIP"

echo "✅ 完成: $ZIP"
echo "   校验: $ZIP.sha256 / update.json / changelog.md"
echo "   发布资产: 将 dist/ 下这 4 个文件上传到 GitHub Release v$VERSION"
