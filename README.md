# TYFZA1 2.5G 固件在线编译工程

利用 **GitHub Actions** 免费云端算力，在线编译 **天翼 / 铂顿 TYFZA1 2.5G 网口版** 的 ImmortalWrt 固件，无需本地搭建编译环境。

本工程本身**不含固件源码**，只在编译时拉取上游源码并套用本工程的配置。所有代码遵循 **GPL-2.0** 开源协议。

## 相关项目

| 资源 | 地址 |
| --- | --- |
| 固件源码（ImmortalWrt / Linux 6.18，master 分支） | <https://github.com/crysister/rtl9617c-immortalwrt> |
| 硬件软件包源（PON 控制 / Wi-Fi / PE 加速 / QoS v2） | <https://github.com/crysister/rtl9617c-packages> |
| 上游 OpenWrt 主树（lyq1996 维护，refactor 分支） | <https://github.com/lyq1996/rtl9617c-openwrt> |
| 免拆刷机三件套（U-Boot / 迁移工具 / factory 打包） | <https://github.com/lyq1996> |
| 恩山总帖（架构说明 + 保姆级刷机教程） | <https://www.right.com.cn/forum/thread-8500456-1-1.html> |
| 玩家交流 QQ 群 | 1135293003 |

## 目标机型硬件规格

| 项目 | 规格 |
| --- | --- |
| SoC | Realtek RTL9617C（Taurus），四核 Cortex-A55 |
| 网口 | 1× RTL8221B 2.5G + 3× 1G |
| 无线 | Wi-Fi 6：RTL8852CE（5G 160MHz）+ RTL8192XBE（2.4G） |
| 其他 | USB 3.0、FTTR 下行光（Cane FPGA） |
| 内核 | Linux 6.18（原生主线移植） |
| target / subtarget / profile | `rtl9617c` / `generic` / `tianyi_tyfza1_2p5g` |

> 同工程的编译配置也兼容友华 PT1500-H10/H01 2.5G（在 Actions 里切换 profile 即可）。

## 一、在线编译（推荐）

### 1. Fork 本仓库

点击本仓库右上角的 **Fork**，复制一份到你自己的 GitHub 账号。

### 2. 启用 Actions

进入你 Fork 后的仓库 → **Actions** 标签页 → 点击 **I understand my workflows, go ahead and enable them**。

### 3. 触发编译

两种方式任选其一：

**方式 A：手动触发（可自定义）**

1. 进入 **Actions** → 左侧选择 **在线编译 TYFZA1 2.5G 固件** → 右侧 **Run workflow**。
2. 填写参数：

| 参数 | 说明 |
| --- | --- |
| `profile` | 机型，默认 `tianyi_tyfza1_2p5g`；可切换 PT1500-H10/H01 |
| `config_file` | 配置 seed 文件路径，默认 `configs/tyfza1-2p5g.config` |
| `extra_packages` | 附加软件包（空格分隔，如 `luci-app-ttyd htop`），留空不加 |
| `release_tag` | 填 `v1.0.0` 会同时发布到 Release；留空只上传 Artifacts |

**方式 B：打标签自动触发**

```bash
git tag v1.0.0 && git push origin v1.0.0
```

推送 `v*` 标签会自动编译并发布同名 Release。

### 4. 下载固件

- **Artifacts**：编译结束后，在本次 Run 页面底部下载 `tyfza1-firmware` 压缩包。
- **Release**：若填了 `release_tag`，在仓库 **Releases** 页下载 `*-sysupgrade.itb` 和 `SHA256SUMS`。

> 首次编译约 1–3 小时；`dl` 目录已做缓存，后续编译会快很多。

## 二、本地 / 服务器编译

环境要求：Ubuntu 22.04/24.04，AMD64，≥4GB 内存（建议 8GB+），≥25GB 可用磁盘，可访问 GitHub。

> ⚠️ **务必用普通用户编译，不要用 root**（`tar` 等工具的 configure 会直接拒绝 root，且可能产生权限问题）。以下命令均以普通用户执行，仅在 `setup-deps.sh` 安装依赖时用 sudo。

```bash
# 1. 安装依赖（需要 sudo）
sudo bash scripts/setup-deps.sh

# 2. 安装 Rust 交叉编译目标（pon-omcid / openwrt-fttr 需要）
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal
source "$HOME/.cargo/env"
rustup target add aarch64-unknown-linux-musl

# 3. 一键编译
bash scripts/build.sh

# 自定义线程数 / 机型
JOBS=4 PROFILE=youhua_pt1500_h10_2p5g bash scripts/build.sh
```

产物路径：`source/bin/targets/rtl9617c/generic/*-sysupgrade.itb`。

## 三、固件定制

编辑 `configs/tyfza1-2p5g.config`：

- **增删软件包**：按 `CONFIG_PACKAGE_<包名>=y` 格式添加。PON 控制、QoS v2、PE/WFO 硬件加速、Wi-Fi 驱动等仍在源码 `image/Makefile` 的 `DEVICE_PACKAGES` 中预置；但 **LuCI 应用 / 主题 / 中文语言包自 2026-12-07 起已不再内置，必须在本 seed 中显式声明**，详见「六、中文语言包修复」。
- **固件格式**：该 target 使用 FIT + squashfs 固定分区布局（`sysupgrade.itb`），无需调整分区大小符号。
- **更换机型**：在 Actions 里选 `profile`，或本地用 `PROFILE=` 环境变量。

> 注意：新增 Rust 编写的包（如 openwrt-fttr）依赖 `aarch64-unknown-linux-musl` target，云端已自动安装。

## 四、刷机须知（重要）

> ⚠️ **刷机有风险，操作前请先备份原厂分区！** 以下内容摘自恩山总帖，完整教程请以原帖为准。

### 两条铁律

1. **先备份再刷机**：原厂分区里有 MAC、PON SN、Wi-Fi / BOSA 校准，以及 TYFZA1 的 FTTR FPGA 密钥，一旦丢失难以恢复。
2. **进 U-Boot 恢复页必须插普通千兆 LAN 口**：当前 U-Boot 暂不支持 RTL8221B 2.5G 口，网线切勿插 2.5G 口。

### 简要流程

1. **开启原厂 Telnet**，上传运行 `rtl9617c-migration-tools`，浏览器访问 `http://<光猫IP>:3333/`，先备份分区，再刷入对应机型的完整 `*.boot.bin`（TYFZA1 2.5G 用 `tianyi-tyfza1-2p5g.boot.bin`）。
2. **生成本机专属 factory.bin**（含校准与密钥）：
   ```bash
   rtl9617c-factory build --model tianyi-tyfza1-2p5g \
     --device mtd4-ubi_device.bin -o tyfza1-factory.bin
   ```
3. **进 U-Boot Web Failsafe**：网线插千兆口，断电后按住 Reset 通电，待 LED 流水灯后松开，访问 `http://192.168.0.1/`。先刷 `factory.bin`，再刷本工程编译的 `*-sysupgrade.itb`。
4. **升级/互刷**：进系统后 LuCI「系统 → 备份与升级」上传新 itb；OpenWrt ↔ ImmortalWrt 互刷建议加 `-n` 清空配置。
   ```bash
   sysupgrade -n /tmp/immortalwrt-...-sysupgrade.itb
   ```

### 首次上线

- 登录 `http://192.168.1.1/`（root，首次建议改密码）。
- **ONU → 线路与认证**：按运营商选 `10G EPON（非对称）` 或 `XG-PON`，填 LOID / SN（MAC、SN 留空自动用 factory 值）。
- **ONU → 上网配置**：配置 WAN VLAN（如 `pon0.41`）与 PPPoE 拨号/桥接。
- 系统默认 **1000MHz 定频** 保稳，体质好的机器可在「系统 → CPU 频率」自行调高。

## 五、工程结构

```
.
├── .github/workflows/build.yml      # 在线编译工作流（核心）
├── configs/tyfza1-2p5g.config       # 机型编译配置 seed
├── scripts/
│   ├── setup-deps.sh                # 依赖安装
│   └── build.sh                     # 本地一键编译
└── README.md
```

## 六、中文语言包修复（2026-12-09 更新）

> 2026-12-08 编译的固件界面只有英文。本章记录原因与修复方式，供遇到同样问题的用户参考。

### 问题根因

上游源码 `crysister/rtl9617c-immortalwrt` 在 **2026-12-07 16:07** 的提交 `9e0de77530`（"security/stability hardening, PR #14 sync…"）中重写了 `target/linux/rtl9617c/image/Makefile`，把原先内置在机型 `DEVICE_PACKAGES` 里的整套 LuCI 应用、argon 主题和 6 个 zh-cn 中文语言包**全部移除**，改为由用户自己在 `.config` 中声明。

本工程的 config seed 没同步补回，只剩一行 `luci-i18n-base-zh-cn`，而工作流每次都拉最新 master —— 12-08 的编译正好撞上这个改动，固件因此只有英文。

### 修复内容

| 文件 | 改动 |
| --- | --- |
| `configs/tyfza1-2p5g.config` | 用 `CONFIG_LUCI_LANG_zh_Hans=y` 打开中文，并保留机型 LuCI 应用 |
| `.github/workflows/build-immortalwrt-tyfza1-2p5g.yml` | 校验改为检查 `CONFIG_LUCI_LANG_zh_Hans`，并保留「预置默认语言为中文」步骤 |

### 使用方法

手动把上述两个文件覆盖到仓库对应路径（工作流文件位于 `.github/workflows/` 下），提交后重新触发 Actions 编译即可。也可使用提供的 `patches/fix-all.patch` 执行 `git apply` 一次性应用。

两个修复点：

1. **中文开关（根本修复）**：在 config seed 写 `CONFIG_LUCI_LANG_zh_Hans=y`。简体中文包（`luci-i18n-*-zh-cn`）是 HIDDEN 包，直接写 `CONFIG_PACKAGE_luci-i18n-base-zh-cn=y` 或 `...-zh_Hans=y` 都会被 `make defconfig` 丢弃；它们由语言开关统一控制（经 Actions 同款源码实测确认）。打开后 base / firewall / package-manager 及机型应用（pon / qos-v2 / pe）的中文包自动纳入。机型应用本体 `luci-app-rtl9617c-pon/qos-v2/pe` 也一并声明。

   上游 `default-settings/Makefile` 依赖旧名 `luci-i18n-base-zh-cn` 产生的 `does not exist` 警告属上游瑕疵，可忽略。
2. **预置默认语言（体验修复）**：编译时就写入一份**完整的** `/etc/config/luci`（`files/etc/config/luci`），`lang` 设为 `zh-cn`、`mediaurlbase` 指向 argon，其余字段与系统默认一致，刷机后管理页直接是中文，无需 SSH 手动修复。**注意**：配置必须完整——2026-12-09 曾因只写 `lang` 两行覆盖默认配置、丢掉 `resourcebase` / `ubuspath` / `sauth` 等字段导致 LuCI 卡在「加载视图中」，现已写入完整版并本地验证。若希望保留手动选语言的自由，删掉工作流里的「预置 LuCI 默认语言为中文」步骤即可。

> 上面这些**中文语言包修复只针对 ImmortalWrt 链路**；OpenWrt 链路使用独立的 `build-openwrt-tyfza1-2p5g.yml`、`configs/tyfza1-2p5g-openwrt.config`、`source-openwrt` 目录和缓存，中文部分不受影响。本次另按需给 OpenWrt 链路补充了定时编译与温度显示，详见「七、OpenWrt 链路同步修改」。

### 附：本工作流相对原版的其他改动

除中文修复外，当前工作流还包含（均在 `.github/workflows/build-immortalwrt-tyfza1-2p5g.yml`）：

- **apk 软件源**：编译时写入南京大学镜像的 `/etc/apk/repositories.d/distfeeds.list`（base / luci / packages / routing / telephony），去掉官方源中 404 的机型源与 video 源，修复 `apk update` 失败。
- **每日自动编译**：cron `0 22 * * *`（UTC）= 每天 06:00 北京时间，拉取最新源码编译。
- **版本号累加**：定时构建自动读取已有 Release 的最大语义版本 `vX.Y.Z`，patch 位 +1 后发版；无 Release 则从 `v1.0.0` 起。
- **去掉 SoC 温度校准补偿（+12°C / +7°C）**：DTS 给温度传感器设了负 `deviation`，驱动算 `temp = raw - deviation`，等效在裸片读数上叠加一个正补偿，补偿值随上游版本变化：
  - 旧版 master：`deviation = 0xffffd120`（-12000 m°C）→ 显示 = 裸片 **+12°C**。
  - **2026-12-09 新版 master（commit `803c27b`）**：`deviation = 0xffffe4a8`（-7000 m°C）→ 显示 = 裸片 **+7°C**。曾因工作流只匹配旧值 `0xffffd120`，新版上匹配失败、补偿没去掉，页面仍偏高（如显示 63.6°C，实际裸片约 56.6°C）。
  - 现工作流用正则匹配 TYFZA1 两份 DTS 里的任意负值 deviation 并统一改为 `<0>`，两种版本都能去掉补偿，页面显示传感器原始裸片温度。PT1570 的正值 `5000` 不受影响。想恢复官方带补偿数值，删掉「去掉 SoC 温度校准补偿」步骤即可。
- **状态页温度行改为 CPU / PON 双温度（2026-12-09 晚新增）**：把「状态 → 概览」的「Temperature」行显示为 `CPU: 56.1°C, PON: 47.4°C`（标签: 值、逗号分隔，与截图风格一致）。编译时以 base64 内嵌写入完整 `10_system.js`（覆盖 luci-mod-status 状态视图）+ rpcd ACL（`luci-mod-status-temperature-row.json`）。CPU 温度取 `luci.rtl9617c-system.status.temperature_mC`÷1000；PON 温度取 `luci.rtl9617c-pon.status.transceiver.temperature_raw`（有符号 16 位÷256，依赖光模块 DDMI，不支持时显示 `—`）。**没有 Wi-Fi 温度**：本机 Wi-Fi 是 PCIe 外挂 Realtek rtw89（8852CE + 8192XBE），无 thermal zone / 温度 sysfs，读不到；截图里的 Wi-Fi 温度来自另一款 Airoha/an7581 机型。只改这一行，其余字段保持原版；不需要可删掉「状态页增加温度行」步骤。本地已用 `node --check` 校验 JS 语法并验证内嵌 base64 解码与源文件逐字节一致。

## 七、OpenWrt 链路同步修改（2026-12-10 新增）

参照 ImmortalWrt 版，给 OpenWrt 编译链路（`build-openwrt-tyfza1-2p5g.yml`）补齐两项功能。经核对 OpenWrt 源码（`lyq1996/rtl9617c-openwrt`，refactor 分支）与 ImmortalWrt 使用**相同的温度数据源**（DTS deviation `0xffffe4a8`、rpcd 后端 `luci.rtl9617c-system` / `luci.rtl9617c-pon`），故直接移植：

| 改动 | 说明 |
| --- | --- |
| **每日定时编译** | 新增 `schedule`，cron `15 22 * * *`（UTC）= 每天 **06:15 北京时间**。刻意与 ImmortalWrt 版（06:00）错开 15 分钟，避免两个编译任务同时抢占 runner 资源。 |
| **版本号累加** | 定时构建读取已有 **`ow-vX.Y.Z`** 前缀 Release 的最大语义版本，patch 位 +1 作为新版本（`ow-v1.0.3`→`ow-v1.0.4`）；无 Release 则从 `ow-v1.0.0` 起。与 ImmortalWrt 的 `v*` 系列互不影响。 |
| **去温度校准补偿** | 拉取源码后把 TYFZA1 两份 DTS 的负值 deviation（`0xffffd120` / `0xffffe4a8`）用正则统一改为 `<0>`，页面显示真实裸片温度（低约 7~12°C）。路径为 `source-openwrt`，PT1570 正值 `5000` 不受影响。 |
| **状态页 CPU / PON 温度行** | 复用与 ImmortalWrt 版完全相同的内嵌 `10_system.js` + rpcd ACL（base64），显示 `CPU: xx°C, PON: xx°C`。无 Wi-Fi 温度原因同上。 |

**两条链路仍然相互隔离**：源码目录（`source` vs `source-openwrt`）、缓存 key、并发组、产物名、Release 标签前缀（`v*` vs `ow-v*`）、触发时刻（06:00 vs 06:15）均不同，互不干扰。

**需要替换的文件**：仅 `.github/workflows/build-openwrt-tyfza1-2p5g.yml`（OpenWrt 的 config 未改）。也可用 `patches/03-openwrt-schedule-temp.patch` 执行 `git apply` 一次性应用。本地已校验 YAML 可解析、内嵌 JS 语法正确、base64 解码与源文件逐字节一致、patch 应用后与原文件完全一致。

> 关于 GitHub 定时任务：configured 的 cron 不保证准点，平台高负载时会延迟甚至跳过首个周期；新配置推送后通常要 1–2 天稳定。若长时间不触发，去 Actions 页面确认工作流未被暂停（免费账号 60 天无 commit 会自动暂停定时任务）。

刷机时请用 `sysupgrade -n` 清空旧配置，避免残留的英文语言设置；刷机前务必备份原厂分区（见「四、刷机须知」）。

## 许可

GPL-2.0-only。上游 ImmortalWrt、OpenWrt 及各软件包保留各自许可协议。
