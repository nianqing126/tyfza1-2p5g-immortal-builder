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
| `configs/tyfza1-2p5g.config` | 补全 6 个中文语言包 + 3 个机型 LuCI 应用（PON / QoS v2 / PE）及其汉化，并更新过时注释 |
| `.github/workflows/build-immortalwrt-tyfza1-2p5g.yml` | 新增「中文包选中校验」和「预置默认语言为中文」两个步骤 |

### 使用方法

手动把上述两个文件覆盖到仓库对应路径（工作流文件位于 `.github/workflows/` 下），提交后重新触发 Actions 编译即可。也可使用提供的 `patches/fix-all.patch` 执行 `git apply` 一次性应用。

两个修复点：

1. **config 补全（根本修复）**：显式声明所有中文包，这样上游 Makefile 再怎么改都不影响汉化。多补的 `luci-app-rtl9617c-pon/qos-v2/pe` 是汉化包依赖的机型应用，之前由源码内置、现在必须一起声明。
2. **预置默认语言（体验修复）**：向 `source/files/etc/config/luci` 写入 `option lang 'zh-cn'` 打进 rootfs，首次打开管理页即为中文，无需手动切换。若希望保留手动选语言的自由，删掉工作流里的「预置 LuCI 默认语言为中文」步骤即可。

> 本次修改**不影响 OpenWrt 编译链路**：那条链路使用独立的 `build-openwrt-tyfza1-2p5g.yml`、`configs/tyfza1-2p5g-openwrt.config`、`source-openwrt` 目录和缓存，均未改动。

刷机时请用 `sysupgrade -n` 清空旧配置，避免残留的英文语言设置；刷机前务必备份原厂分区（见「四、刷机须知」）。

## 许可

GPL-2.0-only。上游 ImmortalWrt、OpenWrt 及各软件包保留各自许可协议。
