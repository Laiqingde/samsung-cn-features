# 三星国行特性激活

在刷了**台版（BRI）系统**的三星手机上，用一个 KernelSU 模块找回国行（CHC）系统才有的功能：骚扰拦截、来电归属地、通话录音、中国节假日、智能收藏等。不改系统分区，不改销售地区；删掉模块后国行应用和开关消失（应用里的数据不保留，见「卸载」）。

> **⚠️ 仅在三星 Galaxy Fold8 Ultra（SM-F9760）上测试通过。**
> 测试环境只有这一台：台版固件 `F9760ZSS4AZK5`（Android 17 / One UI 9.0，销售代码 BRI），国行文件取自 `F9760ZCS2AZH8`，KernelSU 3.3.0，Hybrid Mount 6.2.6。
> 其他机型、其他固件版本、其他 root 方案**都没有测试过**，照做可能无效，也可能导致应用闪退。请先读完「风险与限制」。

**想直接用：看下面「直接安装（不用电脑）」，下载一个压缩包，在手机上装就行。**

仓库的源码里不含三星或腾讯的文件；[Releases](https://github.com/Laiqingde/samsung-cn-features/releases) 里的安装包为了开箱即用，带了从国行固件 `F9760ZCS2AZH8` 里取出的四个应用（骚扰拦截、智能收藏、地震预警、字幕助手），版权归三星和腾讯所有，仅供个人学习研究。

## 能得到什么

| 功能 | 来源 | 测试情况 |
|---|---|---|
| 来电归属地 | 国行「骚扰拦截」内置的腾讯号码库 | 接口实测可查（如 0755 → 广东深圳） |
| 骚扰号码标记 | 同上 | 接口实测可查（返回标记类型和标记人数） |
| 骚扰电话自动拦截、黑白名单 | 同上，接入系统来电流程 | 系统来电服务已启用国行拦截模式；**真实来电被拦下尚未充分验证** |
| 通话录音 | 地区配置开关 | 开关已生效；录音界面未逐项确认 |
| 日历显示中国节假日 | 地区配置开关 | 开关已生效；日历界面未逐项确认 |
| 智能拖放、智能收藏 3.0 | 国行「智能收藏」 | 智能拖放实测可用；智能收藏运行正常 |
| 字幕助手、地震预警 | 国行固件 | **国行固件里的这两个版本未验证** |

不包含：国行三星钱包、国行识屏、「首次响铃静音」菜单（它只认国行销售代码）。

## 原理

1. **国行应用**放进模块的 `system/priv-app`，由 Hybrid Mount 挂进系统。台版自带的电话、来电界面、通话设置里本来就有调用国行「骚扰拦截」的代码，只是要求它必须是系统应用。
2. **地区配置** `cscfeature.xml` 是编码文件。把它解码、改三项、再编码，然后用 bind mount 盖在原文件上。原文件的校验值写在脚本里，固件更新后对不上就拒绝挂载。
3. **KernelSU 默认对普通应用隐藏模块文件**，国行应用读不到自己的 APK 会闪退。模块里的小程序 `ksuprof` 会给这几个应用关掉「卸载模块」（不授予 root），效果等同于在 KernelSU 管理器里手动设置。
4. 台版通话设置会在电话进程启动时清掉骚扰识别开关，模块会把它设回去。

## 需要准备（自己组装时；直接安装只需要第一条）

- 已经有 root 的手机：**KernelSU 3.3.0**，并装好元模块 [Hybrid Mount](https://github.com/Hybrid-Mount/meta-hybrid_mount)，模式设为 `magic`（`/data/adb/hybrid-mount/config.toml` 里 `default_mode = "magic"`）。
- 同机型的**国行固件包**（自行下载）。
- 电脑：`adb`、`python3`、`lz4`、`fsck.erofs`（erofs-utils）。有 `zig` 会现场编译 `ksuprof`，没有就用仓库里的预编译文件。
- [OmcTextDecoder](https://github.com/fei-ke/OmcTextDecoder) 的源文件 `src/main/java/OmcTextDecoder.java`（脚本从里面读取编码表）。

## 直接安装（不用电脑）

**只适用于：SM-F9760，台版固件 `F9760ZSS4AZK5`（销售代码 BRI）。** 固件版本不一致时安装会自动中止并提示，不会改动手机；那种情况请看下一节「自己组装」。

前提：手机已有 KernelSU 3.3.0 的 root，并装好元模块 Hybrid Mount（模式 `magic`）。

1. 用手机浏览器打开 [Releases](https://github.com/Laiqingde/samsung-cn-features/releases)，下载 `cn_features-版本号-F9760-BRI-AZK5.zip`（约 120 MB）。
2. 打开 KernelSU → 模块 → 从本地安装，选刚下载的压缩包。屏幕上出现「安装完成」即可。
3. **不要点完整「重启」**（临时 root 会丢）。做一次**软重启**，两种办法任选：
   - KernelSU 管理器的重启菜单里选「软重启」（不同版本位置可能不同）；
   - 或者在任意有 root 的终端应用里执行 `su -c /data/adb/ksud soft-reboot`。

   软重启前先有 1~2 分钟准备，屏幕没有变化是正常的；之后黑屏约 1 分钟，期间接不到电话。
4. 软重启完成后，模块会自动给各应用关闭「卸载模块」、给骚扰拦截授权。然后到 设置 → 应用 → 骚扰拦截 里打开骚扰电话识别和需要的拦截类别，双卡分别设置。

以后每次完整重启：重新获取 root → 打开 KernelSU → 在「国行特性」上点「执行」，其余自动完成。

> 1.1 的这套「管理器里直接安装」流程只在电脑上模拟测试过，**还没有在真机上完整走一遍**；1.0 用电脑安装的流程已在真机验证。遇到问题请开 issue。

## 自己组装（其他固件版本，需要电脑）

以 macOS 为例，Linux 类似。需要的东西见上面「需要准备」。

### 1. 从国行固件里解出 system 分区

```sh
unzip 国行固件.zip 'AP_*'
tar xf AP_*.tar.md5 super.img.lz4
lz4 -d super.img.lz4 super.simg
python3 tools/lpx.py list super.simg                    # 看分区名
python3 tools/lpx.py extract super.simg parts system_a   # parts 目录会自动创建
fsck.erofs --extract=fw parts/system_a.img
```

完成后 `fw/system/priv-app/Firewall/Firewall.apk` 应该存在。

### 2. 从手机导出原版地区配置

```sh
adb exec-out "su -c 'cat /optics/configs/carriers/BRI/conf/system/cscfeature.xml'" > cscfeature.orig.xml
```

销售代码不是 BRI 的话，把路径和下一步的最后一个参数换成你的代码（`getprop ro.csc.sales_code`）。**非 BRI 未测试。**

### 3. 组装模块

```sh
sh tools/build.sh fw/system cscfeature.orig.xml /路径/OmcTextDecoder.java BRI
```

脚本会打印它对地区配置做的三处修改，产物在 `build/cn_features/`，同时生成 `build/cn_features.zip`。这个压缩包可以直接传到手机上，按「直接安装」第 2 步起操作，不必再做下面的第 4 步。

### 4. 装到手机

```sh
adb push build/cn_features /data/local/tmp/
adb shell "su -M -c 'sh /data/local/tmp/cn_features/install.sh'"
adb shell rm -rf /data/local/tmp/cn_features
```

### 5. 点「执行」

打开 KernelSU → 模块 →「国行特性」→ 点「执行」。

- 点完后**先有 1~2 分钟准备，屏幕没有任何变化，这是正常的，不要重复点**（5 分钟内重复点不会触发第二次软重启）。
- 然后手机软重启（黑屏约 1 分钟，期间接不到电话，root 保留）。
- 软重启完成后，模块自动给各应用关闭「卸载模块」、给骚扰拦截授权。日志在 `/data/adb/cn_features.log`。

### 6. 打开骚扰拦截

设置 → 应用 → 骚扰拦截，进入它的设置，打开骚扰电话识别和需要的拦截类别。双卡要分别设置。

### 以后每次完整重启

如果你的 root 是临时的（完整重启后要重新获取）：重新获取 root → 打开 KernelSU → 在「国行特性」上点「执行」。其余都是自动的。

## 卸载

不用电脑：KernelSU → 模块 →「国行特性」→ 卸载，然后做一次软重启。用电脑：

```sh
adb shell "su -M -c 'rm -rf /data/adb/modules/cn_features && /data/adb/ksud soft-reboot'"
```

国行应用和地区开关随之消失，系统分区从未被改过。下面这些**不会**自动还原：

- 国行应用里的数据（黑名单、拦截记录、智能收藏的内容）会被系统清掉，无法找回。
- 已写进系统设置的开关（如 `spam_filter_enable`、`spam_call_enable`）会留着，台版系统不读它们，没有影响。
- 日志 `/data/adb/cn_features.log` 需要自己删。

## 风险与限制

- **只在一台手机上测试过**，见页首。
- **模块会自动给骚扰拦截授予敏感权限**：通知、读写通话记录、读取联系人、读取短信。不接受就不要装。
- **完整重启会清空这些国行应用的数据**：系统发现它们的文件不见了，会按卸载处理。骚扰拦截的黑名单和拦截记录、智能收藏的内容都会丢；存在系统设置里的开关不受影响。
- **隐私**：骚扰识别使用腾讯的服务，陌生号码可能会被发送到腾讯查询。
- **可能被检测到 root**：地区配置的挂载对所有应用可见，银行、支付类应用可能据此判断设备被改过。
- **拨号界面会有变化**：`ConfigOpStyleVariation` 改成 CHC 后，拨号应用的部分界面走国行逻辑。
- **智能收藏会改写无障碍服务名单**，实测把其他应用（如自动点击类）的无障碍服务挤掉过，需要重新开启。
- **骚扰短信拦截**：默认短信应用是 Google 信息时大概率不生效（未验证）。
- `ksuprof` 依赖 KernelSU 3.3.0 的内部接口，换版本后可能失效；失效时可以在管理器里手动给各应用关闭「卸载模块」。
- 国行新版应用**无法当普通应用安装**，会被系统的安装安全策略拒绝。本项目不绕过这个策略，所以只能走模块。

更多细节见 [docs/known-issues.md](docs/known-issues.md)。

## 文件说明

| 路径 | 作用 |
|---|---|
| `module/` | 模块脚本：`customize.sh` 在管理器里安装时执行，`post-mount.sh` 挂载开关，`boot-completed.sh` 恢复设置，`action.sh` 是「执行」按钮 |
| `src/ksuprof.c` | 给指定应用关闭「卸载模块」的小程序；`prebuilt/ksuprof` 是它的 arm64 静态编译产物 |
| `tools/lpx.py` | 从稀疏镜像 / super 里取分区 |
| `tools/omcdec.py`、`omcenc.py` | 地区配置的解码和编码 |
| `tools/patch_csc.py` | 修改三项地区开关 |
| `tools/build.sh`、`install.sh` | 组装模块、装到手机 |

自己编译 `ksuprof`：

```sh
zig cc -target aarch64-linux-musl -static -O2 -s -o ksuprof src/ksuprof.c
```

## 致谢

- [Hybrid Mount](https://github.com/Hybrid-Mount/meta-hybrid_mount)：负责把模块文件挂进系统。
- [OmcTextDecoder](https://github.com/fei-ke/OmcTextDecoder)：地区配置的编码方式来自这里。
- [KernelSU](https://github.com/tiann/KernelSU)。
- OneUI_CSC_Features_Next（Mzdyl 等）：用模块携带国行应用的思路来自这个项目。

## 作者

**Laiqingde**（[github.com/Laiqingde](https://github.com/Laiqingde)）

作者的另外两个三星相关项目：

- [esim-local-manager](https://github.com/Laiqingde/esim-local-manager)：解除三星国行机 eSIM 的区域和数量限制，一键开关后用系统原生界面添加境外 eSIM。
- [fcm-keeper](https://github.com/Laiqingde/fcm-keeper)：让国行三星手机不开代理也能及时收到 Google 推送（FCM），附推送监控 App。

## 免责声明

本项目仅供在自己的设备上学习和研究使用。改动系统行为有风险，可能导致功能异常或数据丢失，后果由使用者自行承担。三星、Galaxy、One UI 是三星电子的商标，本项目与三星、腾讯没有任何关系。

## 许可

脚本和代码以 [MIT](LICENSE) 许可发布。
