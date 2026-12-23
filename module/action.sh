#!/system/bin/sh
# KernelSU 里的「执行」按钮：需要时软重启，否则只做检查和修复
MODDIR=${0%/*}; . $MODDIR/common.sh
load_conf || { echo "国行开关加载失败，见 $LOG"; exit 1; }
if all_loaded; then
  fix_apps || { echo "应用设置没有全部恢复，见 $LOG"; exit 1; }
  fix_spam; echo "已是加载状态，不需要软重启。"; exit 0
fi
if dumpsys telephony.registry | grep -q 'mCallState=[12]'; then echo "正在通话，稍后再点。"; exit 1; fi
# 防连点：准备阶段屏幕没有变化，5 分钟内重复点不再触发第二次软重启
if [ -f $LOCK ] && [ $(( $(date +%s) - $(cat $LOCK) )) -lt 300 ]; then echo "已经在准备软重启了，请等待，不要重复点。"; exit 0; fi
date +%s > $LOCK
echo "开始软重启。先有 1~2 分钟准备，屏幕没有变化是正常的，不要重复点；之后黑屏重启约 1 分钟。"; sleep 3
log "action: 软重启"; /data/adb/ksud soft-reboot
