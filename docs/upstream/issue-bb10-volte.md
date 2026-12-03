# 提供给 Octo-o-o-o/bb10-volte 的实测反馈

标题建议：
**Field report: SQW100-1 + China Telecom 460-11 on macOS r43 — calls OK, two doc/gate issues**

正文：

First, thanks — the iOS-style "retain provider until reboot" design is what made this usable on a Passport at all.

## Environment

| | |
|---|---|
| Device | Passport `SQW100-1`, board `WINDERMEREEMEA` |
| OS | `10.3.3.2163` → `10.3.3.3216` (in-app upgrade path) |
| Host | macOS 27 / Apple M2, app r43 (mobile payload `0.1.0.43`) |
| SIM | China Telecom `460-11`, USIM without ISIM |
| Result | Root verified; VoLTE registered; outgoing/incoming calls connect with two-way audio; **SMS known-broken as documented** |

## Issue 1 — the `provider_lifecycle` gate is applied on the wrong entry point

On a rooted Passport, the **「连接检查」** entry reports:

```
provider_lifecycle  adapt  passport_provider_lifecycle_unvalidated
```

with `can_install = false`, and the UI states that experimental opt-in cannot bypass it. That reads as "Passport is unsupported".

But `docs/AUTO-CARRIERS.md` says r42+ opened all 16 catalog variants including Passport, and that rooted phones should use **「三网自动适配」**. That entry does accept the device (`SQW100-1 · telecom`) and installs successfully.

Suggestion: in the preflight result, when the device is a Passport and the *Automatic carrier setup* path is available, surface that instead of a bare `adapt` blocker — the current wording leads users to believe the device is excluded.

## Issue 2 — macOS r43 is behind the mobile payload

Two visible consequences of the frozen macOS build:

- No status-bar BlackBerry icon (added in mobile `0.1.0.46`).
- `operator_display.worker_alive = false`, `table_overlay_owned = false` in the preflight JSON.

Not a bug, but worth stating on the download page that the Mac build intentionally lags and what is missing, since the Windows build is at r64.

## Data point you may want for the Passport record

`SQW100-1` + `460-11`: after install, one extra normal reboot was required exactly as your UI predicted ("Passport 改变电信入网策略时可能还需一次正常重启"). After that, IMS registered and calls connected. The phone's Wi-Fi toggle was dead once after the first adaptation and recovered after a normal reboot.

If useful, my macOS-side tooling notes (libusb/lzo build for `bb10mt`, PPS-job BAR install without Java/Sachesi) are here:
https://github.com/july504756759-beep/bb10-macos-revive
