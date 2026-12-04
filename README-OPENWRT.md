# TYFZA1 2.5G 固件在线编译（OpenWrt 版）

> 本工程包含**两套独立的云编译方案**，共存于同一仓库、互不影响：
>
> | 方案 | 工作流 | 源码 | 分支 | 产物名 |
> |---|---|---|---|---|
> | **ImmortalWrt 版**（旧版） | `build.yml` | `crysister/rtl9617c-immortalwrt` | `master` | `tyfza1-firmware` |
> | **OpenWrt 版**（本文） | `build-openwrt.yml` | `lyq1996/rtl9617c-openwrt` | `refactor` | `tyfza1-openwrt-firmware` |
>
> 两套方案的源码目录、缓存 key、并发组、产物名、Release tag 前缀均已隔离。本文只讲 **OpenWrt 版**，旧版请看 [`README.md`](README.md)。

## 一、这个方案是什么

用 **GitHub Actions** 在线编译天翼 TYFZA1 **2.5G 网口版**的 OpenWrt 固件，无需本地环境。

- **源码**：[lyq1996/rtl9617c-openwrt](https://github.com/lyq1996/rtl9617c-openwrt)（`refactor` 分支，Linux 6.18）
- **机型**：`tianyi_tyfza1_2p5g`（1×2.5G + 3×1G 网口、Wi-Fi 6、USB 3.0）
- **架构**：`rtl9617c` / `generic`，aarch64（Cortex-A53）
- **产物**：`sysupgrade.itb`（FIT 镜像）

### 固件内置功能

源码的 `DEVICE_PACKAGES` 已为该机型预置以下功能，无需手动添加：

- **PON 控制 + LuCI**：10G EPON/XG-PON、DDMI 光功率、CPU 调频
- **PE0/PE1 协处理器看板**：双核硬件卸载状态
- **QoS v2**：首包 DPI + 硬件流控
- **Wi-Fi 6**：`kmod-rtw89-8852ce` + `kmod-rtw89-8192xbe` + WFO 硬件卸载
- **中文 LuCI**：argon 主题 + 常用中文语言包
- **网络工具**：iperf3、ethtool、ip-full、tc、curl、htop、mtr、socat 等

编译配置 seed（`configs/tyfza1-2p5g-openwrt.config`）在此基础上补充了 vim/nano/tmux/sftp-server/parted 等小工具。

> **FTTR 全光组网驾驶舱**（TYFZA1 特色功能）默认**未编译**。如需加入，见第五节。

## 二、在线编译步骤

1. **Fork 本仓库**到你自己的 GitHub 账号。

2. 进入你 fork 的仓库 → **Actions** 标签页 → 左侧选择工作流 **「在线编译 TYFZA1 2.5G 固件 (OpenWrt / RTL9617C)」**。

3. 点击 **Run workflow**，填写参数：

   | 参数 | 说明 |
   |---|---|
   | `profile` | 机型，默认 `tianyi_tyfza1_2p5g`（可选两个 PT1500 机型） |
   | `config_file` | 配置 seed，默认 `configs/tyfza1-2p5g-openwrt.config` |
   | `extra_packages` | 附加软件包，空格分隔，如 `luci-app-ttyd htop`，留空不加 |
   | `release_tag` | 填 `ow-v1.0.0` 会发布 Release；留空则只上传 Artifacts |

4. 点击绿色 **Run workflow** 按钮，等待 **1~3 小时**编译完成。

5. 下载固件：
   - **Artifacts**：工作流页面底部 `tyfza1-openwrt-firmware`
   - **Release**：若填了 `ow-v*` 标签，在 Releases 页下载

### 另一种触发方式

`git push` 一个 **`ow-v*` 前缀**的标签会自动编译并发布 Release：

```bash
git tag ow-v1.0.0 && git push origin ow-v1.0.0
```

> 注意：旧版用 `v*` 前缀，新版用 `ow-v*` 前缀，**刻意错开**，避免同一个 tag 同时触发两套编译。

## 三、本地编译（可选）

环境要求：Ubuntu 22.04/24.04，AMD64，≥4GB 内存（建议 8GB+），≥25GB 可用磁盘，可访问 GitHub。

> ⚠️ **必须用普通用户编译，切勿用 root**。OpenWrt 的 tar/configure 会拒绝 root 身份（报 `you should not run configure as root`）。若在无 sudo 的容器里强制编译，可设 `FORCE_UNSAFE_CONFIGURE=1`，但不推荐。

```bash
# 1. 安装依赖
bash scripts/setup-deps-openwrt.sh

# 2. Rust 工具链（如要加 FTTR 等 Rust 包）
rustup toolchain install stable --profile minimal
rustup target add aarch64-unknown-linux-musl

# 3. 一键编译（源码会克隆到 source-openwrt/ 目录）
bash scripts/build-openwrt.sh

# 自定义
JOBS=4 bash scripts/build-openwrt.sh
PROFILE=youhua_pt1500_h10_2p5g bash scripts/build-openwrt.sh
```

编译产物在 `source-openwrt/bin/targets/rtl9617c/generic/`。

## 四、刷机步骤与注意事项

> ⚠️ **刷机有风险，操作前务必备份原厂分区！**

1. **备份原厂分区**（MAC 地址、PON SN、Wi-Fi/BOSA 校准数据、FTTR FPGA 密钥）——这些是每台机器独有的，刷机后无法恢复。
2. 先用 lyq1996 提供的迁移工具刷入对应 U-Boot。
3. 用 `rtl9617c-factory` 工具结合你的备份，生成**本机专属**的 `factory.bin`。
4. 进 U-Boot 恢复页时**必须插普通千兆 LAN 口**（当前 U-Boot 不支持 2.5G 口）。
5. 先刷 `factory.bin`，再刷本工程编译的 `sysupgrade.itb`。

详见恩山总帖：[RTL9617C 原生 Linux 6.18 全开源发布](https://www.right.com.cn/forum/thread-8500456-1-1.html)。

## 五、常见问题

**Q：如何加入 FTTR 全光组网驾驶舱？**
在 `configs/tyfza1-2p5g-openwrt.config` 末尾追加，或在 Run workflow 的 `extra_packages` 里填：

```
openwrt-fttr luci-app-fttr
```

（`FTTR_PLATFORM_TIANYI_TYFZA1` 在 `TARGET_rtl9617c` 下默认为 y；`kmod-tyfza1-cane-fpga` 会作为依赖自动拉入。会显著增加编译时间和固件体积。）

**Q：编译报错机型不对 / 变成了 PT1500？**
确认 seed 里机型符号是 `CONFIG_TARGET_rtl9617c_generic_DEVICE_tianyi_tyfza1_2p5g=y`（**不是** `CONFIG_TARGET_DEVICE_...`）。工作流已内置机型校验，选错会直接报错停止。

**Q：feeds 更新报 502 / 编译卡住？**
工作流已对 git.openwrt.org / GitHub 的偶发 502 做了逐 feed 重试。若仍失败，重跑一次工作流即可（下载目录有缓存）。

**Q：和旧版能同时用吗？**
可以。两套工作流独立，产物名、缓存、Release 标签互不冲突。想在 Actions 里区分，看工作流名称是否带 「(OpenWrt / RTL9617C)」 后缀。
