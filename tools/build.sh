#!/bin/sh
# 在电脑上组装模块目录。用法: build.sh <国行固件的 system 目录> <手机导出的原版 cscfeature.xml> <OmcTextDecoder.java> [销售代码，默认 BRI]
# 产物在 build/cn_features/，其中的 APK 来自你自己的固件，不要再分发。
set -e
FW=$1; CSC=$2; JAVA=$3; SC=${4:-BRI}; D=$(cd "$(dirname "$0")/.." && pwd); O=$D/build/cn_features
[ -d "$FW/priv-app/Firewall" ] && [ -f "$CSC" ] && [ -f "$JAVA" ] || { echo "用法见脚本开头；<固件 system 目录> 下应有 priv-app/Firewall" >&2; exit 1; }
rm -rf "$O"; mkdir -p "$O/conf" "$O/system/priv-app" "$O/system/etc/permissions" "$O/system/etc/sysconfig"
cp "$D"/module/* "$O/"
for a in Firewall OneTouch EarthquakeWarning Subtitles; do
  [ -d "$FW/priv-app/$a" ] || { echo "固件里没有 $a，跳过"; continue; }
  mkdir -p "$O/system/priv-app/$a"; cp "$FW/priv-app/$a/$a.apk" "$O/system/priv-app/$a/"
done
for p in com.sec.android.app.firewall com.samsung.android.onetouch com.samsung.android.earthquakewarning com.samsung.android.subtitles; do
  for k in privapp signature; do f="$FW/etc/permissions/$k-permissions-$p.xml"; [ -f "$f" ] && cp "$f" "$O/system/etc/permissions/"; done
done
[ -f "$FW/etc/sysconfig/onetouch.xml" ] && cp "$FW/etc/sysconfig/onetouch.xml" "$O/system/etc/sysconfig/"
T=$(mktemp -d)
python3 -I "$D/tools/omcdec.py" "$JAVA" "$CSC" > "$T/dec.xml"
python3 -I "$D/tools/patch_csc.py" "$T/dec.xml" "$T/new.xml"
python3 -I "$D/tools/omcenc.py" "$JAVA" "$T/new.xml" "$O/conf/cscfeature.xml"
diff "$T/dec.xml" "$T/new.xml" || true
H=$(shasum -a 256 "$CSC" | cut -d' ' -f1)
# 脚本里写死原文件的校验值和路径：固件更新后原文件变了就拒绝挂载
sed -i.bak -e "s|^CSC=.*|CSC=/optics/configs/carriers/$SC/conf/system/cscfeature.xml|" -e "s|^CSC_ORIG=.*|CSC_ORIG=$H|" "$O/common.sh"; rm "$O/common.sh.bak"
if command -v zig >/dev/null; then zig cc -target aarch64-linux-musl -static -O2 -s -o "$O/ksuprof" "$D/src/ksuprof.c"; else cp "$D/prebuilt/ksuprof" "$O/ksuprof"; fi
cp "$D/tools/install.sh" "$O/install.sh"; rm -rf "$T"
# 同时打一个可以在 KernelSU 管理器里「从本地安装」的压缩包（含你固件里的应用，自己用，不要再分发）
command -v zip >/dev/null && (cd "$O" && rm -f ../cn_features.zip && zip -qrX ../cn_features.zip . -x install.sh) && echo "压缩包: $D/build/cn_features.zip"
echo "完成: $O"; (cd "$O" && find . -type f | sort)
