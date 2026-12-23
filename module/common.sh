# 公共变量和函数，由各阶段脚本 source
MODDIR=${MODDIR:-${0%/*}}
CONF=$MODDIR/conf
LOG=/data/adb/cn_features.log
CSC=/optics/configs/carriers/BRI/conf/system/cscfeature.xml
FF=/system/etc/floating_feature.xml
CSC_ORIG=bfed19387066a413fd939804e64115a39cc860666d59f65ee0fb97245c6f0f03
# 靠模块放进系统、需要看到模块文件的应用
ALL_APPS="Firewall:com.sec.android.app.firewall OneTouch:com.samsung.android.onetouch EarthquakeWarning:com.samsung.android.earthquakewarning Subtitles:com.samsung.android.subtitles"
LOCK=/data/adb/cn_features.lock
# 只算模块里实际带了的应用（组装时固件里没有的会被跳过）
APPS=""; for a in $ALL_APPS; do [ -d "$MODDIR/system/priv-app/${a%%:*}" ] && APPS="$APPS ${a#*:}"; done
log() { echo "$(date '+%F %T') $*" >> $LOG; echo "$*"; }
mounted() { grep -q " $1 " /proc/mounts; }
uid_of() { pm list packages -U "$1" 2>/dev/null | grep -F "package:$1 " | sed 's/.*uid://; s/,.*//' | head -n 1; }
# 模块带的应用是否都已被系统识别
all_loaded() { [ -n "$APPS" ] || return 1; for p in $APPS; do [ -n "$(uid_of $p)" ] || return 1; done; }

# 挂载国行开关；原文件与预期不符（固件更新过）就放弃，不写系统分区。两个文件要么都挂上，要么都不挂
load_conf() {
  csc_new=0
  if ! mounted $CSC; then
    [ "$(sha256sum $CSC | cut -d' ' -f1)" = "$CSC_ORIG" ] || { log "cscfeature 原文件与预期不符，放弃"; return 1; }
    mount --bind $CONF/cscfeature.xml $CSC || { log "cscfeature 挂载失败"; return 1; }
    csc_new=1; log "cscfeature 已挂载"
  fi
  if ! mounted $FF; then
    if cmp -s $FF $CONF/floating_feature.orig.xml && mount --bind $CONF/floating_feature.xml $FF; then
      log "floating_feature 已挂载"
    else
      log "floating_feature 与备份不符或挂载失败，放弃"
      [ $csc_new = 1 ] && umount $CSC && log "已撤回本次的 cscfeature 挂载"
      return 1
    fi
  fi
}

# 给已被系统识别的模块应用关闭「卸载模块」，改动过的应用重启一次
fix_apps() {
  mgr=$(uid_of me.weishu.kernelsu); [ -n "$mgr" ] || { log "找不到 KernelSU 管理器"; return 1; }
  args=""
  for p in $APPS; do u=$(uid_of $p); [ -n "$u" ] && [ "$u" -ge 10000 ] && args="$args $p $u"; done
  [ -n "$args" ] || { log "系统还没识别到模块应用，需要软重启"; return 2; }
  out=$($MODDIR/ksuprof $mgr $args 2>&1); rc=$?; log "$out"
  echo "$out" | grep '已设置' | cut -d: -f1 | while read p; do am force-stop $p; done
  F=com.sec.android.app.firewall
  if [ -n "$(uid_of $F)" ]; then
    for m in POST_NOTIFICATIONS READ_CALL_LOG WRITE_CALL_LOG READ_CONTACTS READ_SMS; do pm grant $F android.permission.$m 2>/dev/null; done
  fi
  [ $rc = 0 ] || { log "ksuprof 失败（返回 ${rc}）：请在 KernelSU 管理器里手动给这些应用关闭「卸载模块」"; return 1; }
}

# 台版通话设置在电话进程启动时会把 spam_call_enable 清空（它只认国行销售代码）；骚扰拦截开着时把它设回 1，来电界面才显示骚扰标记
fix_spam() {
  [ "$(settings get global spam_filter_enable)" = 1 ] || return 0
  [ "$(settings get global spam_call_enable)" = 1 ] && return 0
  settings put global spam_call_enable 1 && log "spam_call_enable 已恢复为 1"
}
