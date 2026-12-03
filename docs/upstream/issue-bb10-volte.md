Title: Field report: SQW100-1 + China Telecom 460-11 on macOS r43 — calls OK, two documentation issues

First, thanks — the "retain provider until reboot" design is what made this usable on a Passport at all.

Environment
Device: Passport SQW100-1, board WINDERMEREEMEA
OS: 10.3.3.2163 upgraded to 10.3.3.3216 from inside the app
Host: macOS 27 on Apple M2, desktop r43 (mobile payload 0.1.0.43)
SIM: China Telecom 460-11, USIM without ISIM
Result: root verified; VoLTE registered; outgoing and incoming calls connect with two-way audio. SMS is broken exactly as documented (stuck "sending", possible duplicate delivery).

Issue 1 — the provider_lifecycle gate appears on the wrong entry point
On a rooted Passport, the "连接检查" (connection check) entry reports provider_lifecycle = adapt with code passport_provider_lifecycle_unvalidated and can_install = false. The UI states that experimental opt-in cannot bypass it. Read literally, that says "Passport is not supported".

But docs/AUTO-CARRIERS.md says r42+ opened all 16 catalog variants including Passport, and that rooted phones should use "三网自动适配" (automatic carrier setup). That entry does accept the device (SQW100-1 · telecom) and installs successfully.

Suggestion: when the device family is passport and the automatic-carrier-setup path is available, the preflight result should point at that path instead of returning a bare adapt blocker. The current wording caused me to spend roughly half an hour on the wrong route.

Issue 2 — macOS r43 is silently behind the mobile payload
Two observable consequences of the frozen Mac build: no status-bar BlackBerry icon (that arrived with mobile 0.1.0.46), and operator_display.worker_alive = false / table_overlay_owned = false in the preflight JSON. Not a bug, but the download page could state what the Mac build is missing, since Windows is already at r64.

Data point for your Passport record
SQW100-1 with 460-11: after installation, one extra normal reboot was required, exactly as the UI predicted ("Passport 改变电信入网策略时可能还需一次正常重启"). After that, IMS registered and calls connected. The phone's Wi-Fi toggle was dead once after the first adaptation and recovered after a normal reboot.

My macOS-side notes (libusb/lzo build for bb10mt, PPS-job BAR install without Java or Sachesi) are here: https://github.com/july504756759-beep/bb10-macos-revive
