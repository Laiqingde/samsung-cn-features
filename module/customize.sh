# 在 KernelSU 管理器里「从本地安装」本压缩包时执行。只适用于压缩包文件名里写明的那一版固件。
. $MODPATH/common.sh 2>/dev/null
K=SEC_FLOATING_FEATURE_COMMON_SUPPORT_BIXBY_TOUCH
OLD=/data/adb/modules/cn_features/conf
[ -f $MODPATH/conf/cscfeature.xml ] || abort "! 这个压缩包里没有地区配置，请下载 Release 里的完整安装包"
[ -d $MODPATH/system/priv-app/Firewall ] || abort "! 这个压缩包里没有国行应用，请下载 Release 里的完整安装包"
ui_print "- 检查固件：$(getprop ro.product.model) $(getprop ro.build.PDA) 销售代码 $(getprop ro.csc.sales_code)"
[ -d /data/adb/metamodule/ ] || abort "! 没有装元模块 Hybrid Mount，国行应用挂不进系统。请先安装它再来"
mounted() { grep -q " $1 " /proc/mounts; }
if mounted $CSC; then
  ui_print "- 检测到旧版正在运行，按覆盖安装处理"
else
  [ -f $CSC ] || abort "! 找不到 $CSC：这个安装包只适用于销售代码 BRI 的固件"
  [ "$(sha256sum $CSC | cut -d' ' -f1)" = "$CSC_ORIG" ] || abort "! 地区配置与本安装包对应的固件版本不一致，装上也不会生效。请按 README「自己组装」一节操作"
fi
if mounted $FF; then
  [ -f $OLD/floating_feature.orig.xml ] || abort "! floating_feature 已被挂载，但找不到旧版留下的备份"
  cp $OLD/floating_feature.orig.xml $OLD/floating_feature.xml $MODPATH/conf/
else
  cp $FF $MODPATH/conf/floating_feature.orig.xml
  if grep -q "<$K>" $FF; then
    sed "s#<$K>[^<]*</$K>#<$K>TRUE</$K>#" $FF > $MODPATH/conf/floating_feature.xml
  else
    sed "s#^\\(.*\\)</SecFloatingFeatureSet>#    <$K>TRUE</$K>\\n\\1</SecFloatingFeatureSet>#" $FF > $MODPATH/conf/floating_feature.xml
  fi
fi
[ "$(grep -c "<$K>TRUE</$K>" $MODPATH/conf/floating_feature.xml)" = 1 ] || abort "! floating_feature 修改失败"
set_perm_recursive $MODPATH 0 0 0755 0644 u:object_r:system_file:s0
set_perm $MODPATH/ksuprof 0 0 0755 u:object_r:system_file:s0
chcon u:object_r:vendor_configs_file:s0 $MODPATH/conf/cscfeature.xml
ui_print "- 安装完成。"
ui_print "- 下一步：不要点完整「重启」（临时 root 会丢）。"
ui_print "- 请在 KernelSU 里选择「软重启」；黑屏约 1 分钟，期间接不到电话。"
ui_print "- 软重启后模块自动完成其余设置，日志在 /data/adb/cn_features.log"
