# TYFZA1 2.5G 固件中文修复

## 问题根因

上游源码 `crysister/rtl9617c-immortalwrt` 在 **2026-12-07 16:07** 的提交 `9e0de77530`（"security/stability hardening, PR #14 sync…"）中重写了 `target/linux/rtl9617c/image/Makefile`，把原先内置在机型 `DEVICE_PACKAGES` 里的整套 LuCI 应用、argon 主题和 6 个 zh-cn 中文语言包**全部移除**，改为由用户自己在 `.config` 中声明。

本工程的 config seed 没同步补回，只剩一行 `luci-i18n-base-zh-cn`，而工作流每次都拉最新 master —— 昨天（12-08）的编译正好撞上这个改动，固件因此只有英文。

## 本次交付

| 文件 | 作用 |
|---|---|
| `configs/tyfza1-2p5g.config` | 修复版配置：补全 6 个中文语言包 + 3 个机型 LuCI 应用及汉化，并更新过时注释 |
| `.github/workflows/build-immortalwrt-tyfza1-2p5g.yml` | 修复版工作流：新增"中文包选中校验"和"预置默认语言为中文"两个步骤 |
| `patches/fix-all.patch` | 以上两处改动的合并补丁，可直接 `git apply` |

## 使用方法（二选一）

**方式 A：直接覆盖文件**

```bash
cp configs/tyfza1-2p5g.config <你的仓库>/configs/tyfza1-2p5g.config
cp .github/workflows/build-immortalwrt-tyfza1-2p5g.yml <你的仓库>/.github/workflows/
```

**方式 B：应用补丁**（在你的仓库根目录执行）

```bash
git apply /workspace/tyfza1-chinese-fix/patches/fix-all.patch
```

然后重新触发 Actions 编译，下载新固件刷入。

## 两个修复点的说明

1. **config 补全（根本修复）**：显式声明所有中文包，这样无论上游 Makefile 怎么改都不影响汉化。多补的 `luci-app-rtl9617c-pon/qos-v2/pe` 是汉化包所依赖的机型应用，之前由源码内置，现在必须一起声明。

2. **预置默认语言（体验修复）**：向 `source/files/etc/config/luci` 写入 `option lang 'zh-cn'`，编译时会打进 rootfs，使首次打开管理页即为中文，无需手动切换。若你希望保留手动选择语言的自由，可删掉工作流里的"预置 LuCI 默认语言为中文"步骤，只保留 config 补全即可。

## 刷机提醒

升级时用 `sysupgrade -n` 清空旧配置，否则旧的英文语言设置会残留。刷机前务必备份原厂分区。

## 校验记录

- 补丁经 `git apply --check` 验证可干净应用 ✅
- 工作流 YAML 经解析验证语法正确（15 个步骤）✅
