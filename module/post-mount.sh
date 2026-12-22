#!/system/bin/sh
# 获取 root 和软重启时由 KernelSU 调用：挂载国行开关
MODDIR=${0%/*}; . $MODDIR/common.sh
load_conf
