# 现场记录：BlackBerry Passport `SQW100-1`（2026-12）

一份真机流水，按时间顺序，包含失败与回头路。用于复现，也用于说明哪些步骤"看起来成功但实际没成"。

## 设备与目标

| 项 | 值 |
|---|---|
| 机型 | BlackBerry Passport `SQW100-1`，主板 `WINDERMEREEMEA` |
| 起始系统 | `10.3.3.2163` → 目标 `10.3.3.3216` |
| 运营商 | 中国电信 `460-11` |
| 主机 | macOS 27 / Apple M2 |
| 结果 | 系统升级、Root、VoLTE 通话均通过；短信存在上游已知缺陷 |

## 时间线

1. **升级**：用 BB10 VoLTE 桌面版（macOS `r43`）的「系统升级」把 2163 刷到 3216。
   - 刷写日志：`Passport_10.3.03.3216_SQW100-1-2-3-4.1.signed`，`Flash completed successfully`。
2. **卡在初始化**：重启后进入「连接至 Wi-Fi」，永远提示无网络。
   - 已确认路由器、热点均正常（同一网络 Mac 可上网）。
   - 根因：向导的联网校验指向已停机的黑莓服务器。
3. **屏幕阅读器跳过失败**：三连按电源键开阅读器 → 只念 Wi-Fi 名称，念不到「跳过」。
   - 事后确认：**先连过 Wi-Fi 会让该法失效**，必须重刷后不连 Wi-Fi 再做。
4. **改固件跳过初始化（成功）**：
   - 用 `bb10mt unpack` 解开 `*.0.signed` 得到 `.ufs/.ifs/.mbr/.rcfs`；
   - 十六进制把 `.ufs` 里的 `autorun::1` 改成 `autorun::0`（同一偏移只出现一次）；
   - `bb10mt pack` 重打包后用 `bb10mt flash` 刷入；
   - 开机**直接进桌面**，不再出现初始化。
5. **Root**：改用「三网自动适配」路径之外的首次 Root 流程刷入 root 镜像。
   - 关键：root 镜像里同样已带 `autorun::0`，所以刷完也直接进桌面。
   - 刷完打开一次 BlackBerry World 触发 root，工具显示「手机身份和有效 Root 权限均已核验」。
6. **VoLTE**：
   - 注意：「连接检查」入口对 Passport 有保守闸（`provider_lifecycle`），显示"需适配"；
   - 正确入口是**「三网自动适配」**，它列出 `SQW100-1 · telecom` 并允许安装；
   - 安装 → 正常重启 → 提示"还需一次正常重启" → 再重启 → IMS 注册成功；
   - 拔线拨号，通话可接通。
7. **装应用**：
   - 定位到工具生成的 root 私钥（`root-kit-*/q10_root_rsa`），SSH 打通 `root@169.254.0.1`；
   - 用 PPS job 方式安装了：`org.bq.barstore`、`PassportSSH`、`PassportReader`、
     `com.octoooo.octobbtools`、`com.octoooo.bb10browser`。

## 失败与坑（按代价排序）

1. **差点刷错型号**：固件下拉框误选成 Q10 的 `SQN100-1`，工具立刻开始下载 1.5 GB 的错误固件。
   刷任何东西之前，先核对"目标固件"那一行的文件名里是 `SQW100`。
2. **SSH 一律 `Connection closed`**：现代 OpenSSH 默认算法被 BB10 的 OpenSSH 6.2 拒绝。
   需要显式指定 `KexAlgorithms=diffie-hellman-group14-sha1` 等老算法。
3. **私钥不对**：AutoRoot 默认的 `id_rsa4x` 在这台机器上被拒；
   实际生效的是桌面工具在 root-kit 里生成的 `q10_root_rsa`。
4. **PPS job 权限**：不 `chmod 666` 时 installer 报
   `result::failure 500 IOError ... Permission denied`。
5. **下载截断**：`PassportSSH` 的 release 包只下到 2.6 MB（实际 6.2 MB），
   安装器报 `File is not a zip file`。用仓库 `SHA256SUMS` 校验后重下才通过。
6. **工具路径含空格**：`/Users/.../Application Support/...` 会让 `bb10mt -i a,b` 解析失败。
7. **Wi-Fi 打不开**：VoLTE 装完后出现过一次，正常重启后恢复。

## 未解决

- 中国电信短信：发送卡"发送中"、可能重复接收（上游已知，非本机配置问题）；
- `r46+` 才有的状态栏莓标，macOS 版（r43）没有；
- BarStore 需要自建 `barstored` 助手并每次开机启动，未采用；
  直接用 `02-install-bar.sh` 更省事。
