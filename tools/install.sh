#!/system/bin/sh
# 在手机上以 root 执行（su -M -c "sh /data/local/tmp/cn_features/install.sh"）：把模块装进 KernelSU。不会重启。
set -e
S=${0%/*}; M=${TARGET:-/data/adb/modules/cn_features}; FF=/system/etc/floating_feature.xml
[ "$(id -u)" = 0 ] || { echo "需要 root" >&2; exit 1; }
[ -d /data/adb/metamodule/ ] || echo "警告：没找到元模块（Hybrid Mount），模块里的应用不会被挂载" >&2
mkdir -p $M/conf
if grep -q " $FF " /proc/mounts; then
  # 已经装过并挂载着：沿用现有的两份文件
  [ -f $M/conf/floating_feature.orig.xml ] || { echo "floating_feature 已被挂载，但 $M 里没有它的备份，无法继续" >&2; exit 1; }
  cp $M/conf/floating_feature*.xml $S/conf/
else
  cp $FF $S/conf/floating_feature.orig.xml
  K=SEC_FLOATING_FEATURE_COMMON_SUPPORT_BIXBY_TOUCH
  if grep -q "<$K>" $FF; then
    # 原文件已有这一项：不管原值是什么都改成 TRUE
    sed "s#<$K>[^<]*</$K>#<$K>TRUE</$K>#" $FF > $S/conf/floating_feature.xml
  else
    sed "s#^\\(.*\\)</SecFloatingFeatureSet>#    <$K>TRUE</$K>\\n\\1</SecFloatingFeatureSet>#" $FF > $S/conf/floating_feature.xml
  fi
  [ "$(grep -c "<$K>TRUE</$K>" $S/conf/floating_feature.xml)" = 1 ] || { echo "floating_feature 修改失败" >&2; exit 1; }
fi
# 覆盖安装：先清掉上一版的应用和脚本，避免残留旧文件
rm -rf $M/system
cp -r $S/system $S/conf $M/
cp $S/module.prop $S/system.prop $S/common.sh $S/post-mount.sh $S/boot-completed.sh $S/action.sh $S/ksuprof $M/
chown -R 0:0 $M; find $M -type d -exec chmod 755 {} +; find $M -type f -exec chmod 644 {} +
chmod 755 $M/*.sh $M/ksuprof
chcon -R u:object_r:system_file:s0 $M/system
chcon u:object_r:vendor_configs_file:s0 $M/conf/cscfeature.xml; chcon u:object_r:system_file:s0 $M/conf/floating_feature*.xml
echo "已安装到 $M。现在打开 KernelSU，在「国行特性」上点「执行」。"
