# Recovery Plan — Xiaomi Redmi Pad Pro Wi-Fi (`dizi`)

> **Status:** Milestone 1 Template — complete sections marked `TBD` using verified output from `make inventory` and stock firmware inspection before unlocking or testing any boot images.

## 1. Golden Rules

1. **Preserve stock HyperOS:** Never erase or overwrite Android partitions during Stage 1/2 bring-up.
2. **RAM-only first:** Early Linux boot tests must use `fastboot boot <image>` (non-persistent). Rebooting returns the tablet to stock HyperOS.
3. **Never touch protected partitions:** `xbl*`, `abl*`, `tz*`, `hyp*`, `devcfg*`, `keymaster*`, `persist`, `modem*`, `fsg`, `fsc`, `modemst1`, `modemst2`, `efs`, `gpt`, `super`, `userdata` are strictly denied in [config/partitions.json](../config/partitions.json).
4. **Virtual A/B awareness:** Virtual A/B slots share dynamic/snapshot state (`super`, `userdata`, metadata). Never assume slot `_a` and `_b` are isolated operating systems.

## 2. Verified Stock Baseline (Fill in during Milestone 1.1 & 1.4–1.5)

| Field | Value |
| --- | --- |
| Codename | `dizi` (verify via `make inventory`) |
| HyperOS / Android Version | `TBD` |
| Build Fingerprint | `TBD` |
| Active Slot at Baseline | `TBD` (`_a` or `_b`) |
| Stock Firmware Archive | `firmware/TBD.zip` (outside Git) |
| Stock Archive SHA-256 | `TBD` |
| Stock `boot.img` SHA-256 | `TBD` |
| Stock `vendor_boot.img` SHA-256 | `TBD` |
| Boot Image Header Version | `4` (verify) |
| Separate `init_boot` | `false` (verify) |

## 3. Recovery Procedures

### Case A: Temporary `fastboot boot` hang or kernel panic (Stage 1)
1. Hold **Power** (10–15 seconds) until the tablet hard-reboots.
2. Because `fastboot boot` is RAM-only, the tablet boots back into unmodified stock HyperOS.
3. If `ramoops` / `pstore` persisted, run `make collect-logs` from HyperOS/ADB to capture crash diagnostics.

### Case B: Bootloop or active slot mismatch after later persistent test
1. Force reboot into **Fastboot** (hold **Volume Down + Power**).
2. Confirm device state on macOS host (or Windows PC fallback) via `scripts/device-ctl.sh` / verified fastboot commands:
   - Check active slot (`current-slot`).
   - Restore active slot to the verified HyperOS slot if changed.
   - Re-flash verified stock `boot` and `vendor_boot` images matching the exact baseline SHA-256s recorded in Section 2 (only after explicit owner approval).

### Case C: Virtual A/B snapshot merge failure or full stock restore
1. Boot into Fastboot (or Mi Assistant / recovery mode if accessible).
2. Use the verified matching fastboot ROM on macOS or the **Windows PC** fallback (MiFlash / official fastboot scripts, excluding commands that wipe unintended state unless full recovery is approved).
3. Verify HyperOS boots cleanly and re-confirm slot status before resuming Linux work.
