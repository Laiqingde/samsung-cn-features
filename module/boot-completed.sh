#!/system/bin/sh
# 获取 root 和软重启完成后由 KernelSU 调用：恢复各应用的「卸载模块」设置
MODDIR=${0%/*}; . $MODDIR/common.sh
i=0; while [ $i -lt 30 ] && ! pm list packages >/dev/null 2>&1; do i=$((i+1)); sleep 2; done
rm -f $LOCK
fix_apps
# 清空动作发生在本脚本之后约 20 秒，所以后台再盯 2 分钟
(i=0; while [ $i -lt 24 ]; do fix_spam; i=$((i+1)); sleep 5; done) >/dev/null 2>&1 &
