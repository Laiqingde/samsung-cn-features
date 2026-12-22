#!/system/bin/sh
# 在手机上以 root 执行（su -M -c "sh /data/local/tmp/cn_features/install.sh"）：把模块装进 KernelSU。不会重启。
set -e
S=${0%/*}; M=${TARGET:-/data/adb/modules/cn_features}; FF=/system/etc/floating_feature.xml
[ "$(id -u)" = 0 ] || { echo "需要 root" >&2; exit 1; }
[ -d /data/adb/metamodule/ ] || echo "警告：没找到元模块（Hybrid Mount），模块里的应用不会被挂载" >&2
mkdir -p $M/conf
if grep -q " $FF " /proc/mounts; then
  # 已经装过并挂载着：沿用现有的两份文件
  cp /data/adb/modules/cn_features/conf/floating_feature*.xml $S/conf/
else
  cp $FF $S/conf/floating_feature.orig.xml
  if grep -q SUPPORT_BIXBY_TOUCH $FF; then cp $FF $S/conf/floating_feature.xml; else
    sed 's#^\(.*\)</SecFloatingFeatureSet>#    <SEC_FLOATING_FEATURE_COMMON_SUPPORT_BIXBY_TOUCH>TRUE</SEC_FLOATING_FEATURE_COMMON_SUPPORT_BIXBY_TOUCH>\n\1</SecFloatingFeatureSet>#' $FF > $S/conf/floating_feature.xml
  fi
  [ "$(grep -c SUPPORT_BIXBY_TOUCH $S/conf/floating_feature.xml)" = 1 ]
fi
cp -r $S/system $S/conf $M/
cp $S/module.prop $S/system.prop $S/common.sh $S/post-mount.sh $S/boot-completed.sh $S/action.sh $S/ksuprof $M/
chown -R 0:0 $M; find $M -type d -exec chmod 755 {} +; find $M -type f -exec chmod 644 {} +
chmod 755 $M/*.sh $M/ksuprof
chcon -R u:object_r:system_file:s0 $M/system
chcon u:object_r:vendor_configs_file:s0 $M/conf/cscfeature.xml; chcon u:object_r:system_file:s0 $M/conf/floating_feature*.xml
echo "已安装到 $M。现在打开 KernelSU，在「国行特性」上点「执行」。"
