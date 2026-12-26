#!/usr/bin/env bash
# 逸动智控项目清理脚本：只清理本项目生成的冗余文件，保留当前最新版与回退版 APK、源码与报告。
set -uo pipefail

ROOT="/root/pi-cwd/20261224"
KEEP_ROOT=("逸动智控-2.1.0.apk" "逸动智控-2.0.5.apk")
KEEP_DL=("yidong.apk" "yidong-2.1.0.apk" "yidong-2.0.5.apk")

echo "== 清理前磁盘 =="
df -h / | tail -1

# 1. 旧版本我们自己的 APK（根目录只留最新 + 回退）
for f in "$ROOT"/逸动智控-*.apk; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    skip=0
    for k in "${KEEP_ROOT[@]}"; do [ "$base" = "$k" ] && skip=1; done
    if [ "$skip" = "0" ]; then
        echo "删旧APK: $base"
        rm -f "$f"
    fi
done

# 2. webapp/downloads 旧 APK（只留 yidong.apk、最新版、回退版）
for f in "$ROOT"/webapp/downloads/yidong*.apk; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    skip=0
    for k in "${KEEP_DL[@]}"; do [ "$base" = "$k" ] && skip=1; done
    if [ "$skip" = "0" ]; then
        echo "删下载目录旧APK: $base"
        rm -f "$f"
    fi
done

# 3. 已逆向完成的外部 APK 原件（保留解压好的 ca_work / suisui_work / work/web 与报告）
rm -f "$ROOT/长安汽车_full.apk" "$ROOT/长安汽车.apk" "$ROOT/引力域.apk" "$ROOT/智慧云控.apk"
rm -f "$ROOT/work/origin.apk" "$ROOT/work/app.zip" "$ROOT/work/module.apk"
rm -rf "$ROOT/work/dexout" "$ROOT/work/modout"
# uni_work 是引力域解包目录（13MB，不再使用，报告已保存命令码）
rm -rf "$ROOT/uni_work"

# 4. Android 闲置模拟器 AVD（仅删未运行的 hondadash-ui30，绝不碰正在运行的 a34）
if [ -d /root/.android/avd/hondadash-ui30.avd ]; then
    if ! ps aux | grep -E 'qemu|emulator' | grep -v grep | grep -q 'hondadash-ui30'; then
        echo "删闲置 AVD: hondadash-ui30"
        rm -rf /root/.android/avd/hondadash-ui30.avd /root/.android/avd/hondadash-ui30.ini
    fi
fi

# 5. 无人使用的模拟器系统镜像（a34 用 android-34，保留 android-34）
rm -rf /opt/android-sdk/system-images/android-26
rm -rf /opt/android-sdk/system-images/android-30
rm -rf /opt/android-sdk/system-images/android-25   # 残留 .installer 空壳

# 6. 当前 App 编译中间产物（保留最终的 app-release.apk）
rm -rf "$ROOT/android-app/app/build/intermediates" \
       "$ROOT/android-app/app/build/tmp" \
       "$ROOT/android-app/app/build/kotlin" \
       "$ROOT/android-app/app/build/kotlinToolingMetadata.json"
rm -rf "$ROOT/android-app/app/build/reports" \
       "$ROOT/android-app/app/build/lint-intermediates" \
       "$ROOT/android-app/.gradle/8.14.3" 2>/dev/null

# 7. /tmp 下属于本项目的历史拆壳/重打包/截图临时文件（不碰其他任务与运行中日志）
for f in \
    /tmp/origin_v1_x64.apk /tmp/origin_mod_x64.apk \
    /tmp/wrapper_clean.apk /tmp/wrapper_clean2.apk /tmp/wrapper_nomod.apk \
    /tmp/ijiami.dat /tmp/frida-server /tmp/frida-server.xz \
    /tmp/arm64libs /tmp/dl_test.apk /tmp/jadx_suisui.log; do
    [ -e "$f" ] && rm -rf "$f"
done
# 本项目的 App 截图（不影响其他任务）
rm -f /tmp/app_*.png /tmp/proto_*.png /tmp/v2_*.png /tmp/v2[abc]_*.png /tmp/new_*.png \
      /tmp/next_*.png /tmp/v210_*.png /tmp/final_home.png /tmp/car_thumb.png

echo "== 清理后磁盘 =="
df -h / | tail -1
