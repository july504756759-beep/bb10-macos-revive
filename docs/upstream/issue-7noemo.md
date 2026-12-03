# 提供给 7noemo/bb10-macos-guide 的验证记录

标题建议：
**Field report: Passport SQW100-1 — BAR install via PPS job on macOS, with SSH/SCP compatibility notes**

正文：

Hi, thanks for the guide — the `autorun` / PPS job parts were the two things I could not find anywhere else.

I ran your flow end-to-end on a **BlackBerry Passport SQW100-1 (WINDERMEREEMEA), 10.3.3.3216**, host macOS 27 / Apple M2, and hit a few issues that are worth adding to `docs/09-install-bar.md`:

## Additional compatibility notes

1. **`scp` must use `-O`.** Modern OpenSSH defaults to the SFTP subsystem, which BB10's sshd does not provide. `scp -O` (legacy SCP protocol) works.

2. **BB10's sshd is OpenSSH 6.2**, so a current client fails with `Connection closed` during KEX unless you pin legacy algorithms:

   ```
   -o PubkeyAcceptedAlgorithms=+ssh-rsa
   -o HostKeyAlgorithms=+ssh-rsa
   -o KexAlgorithms=diffie-hellman-group14-sha1
   -o Ciphers=aes128-ctr
   -o MACs=hmac-sha1
   ```

   Without these the failure looks like a network problem rather than an algorithm mismatch.

3. **The job file needs `chmod 666`.** Writing the job as root with default permissions produces
   `result::failure 500 IOError ... Permission denied` because the installer service cannot write the result back. Your `bbinstall` already does this; worth calling out explicitly for anyone writing their own script.

4. **Key selection matters on images built by other tools.** On a device rooted by the BB10 VoLTE desktop app, AutoRoot's default `id_rsa4x` is rejected; the working key is the one the app generated in its `root-kit-*/` directory. Your guide assumes `id_rsa4x`, which is correct for images built with `bb10mt batch` but not for third-party images — a one-line note would save people an hour.

## Verification

- `org.bq.barstore 0.1.0.0`, `PassportSSH 1.1.0.20`, `PassportReader 0.1.0.14`,
  `com.octoooo.octobbtools 1.0.0.13`, `com.octoooo.bb10browser 2.0.0.6`, `org.bq.tube 0.3.2.0`
  all installed with `progress::100 / result::success`.
- One package download from a GitHub release arrived truncated (2.6 MB vs 6.2 MB expected) and the installer reported `File is not a zip file`. Verifying against the release `SHA256SUMS` is what caught it — recommend adding that check to the guide.

I wrote up the Mac-side scripts (libusb/lzo build for `bb10mt`, flash wrapper, the PPS installer) here:
https://github.com/july504756759-beep/bb10-macos-revive

Happy to send a PR against `docs/09-install-bar.md` if you want the wording.
