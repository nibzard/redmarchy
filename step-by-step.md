# Step-by-Step Execution Plan — Omarchy on Redmi Pad Pro (`dizi`)

This document is the actionable execution plan for bringing up a native **Android (HyperOS) + Omarchy Linux** dual boot on the Xiaomi Redmi Pad Pro Wi-Fi (`dizi`).

> **Hard Safety Rules**
> - Bootloader starts **locked**. **Zero flashing and zero unlocking** during Phase 0 and Phase 1.
> - All deployment commands default to `DRY_RUN=1`.
> - All hardware interactions must run through `scripts/device-ctl.sh` (via `Makefile` targets) so `.locks/device.lock` prevents concurrent `adb`/`fastboot` access.
> - Never commit `private/`, `backups/`, `firmware/`, `blobs/`, `credentials/`, `logs/`, or `build/` into Git.

---

## Milestone Progress Tracker

- [ ] **Phase 0:** Host tools installed & ARM64 build environment verified
- [ ] **Phase 1 (Milestone 1 — Bootloader Locked):**
  - [ ] 1.1 Hardware & firmware inventoried via ADB (`make inventory`)
  - [ ] 1.2 ARM64 Linux build container built & smoke-tested (`make env-build`)
  - [ ] 1.3 Official Xiaomi unlock eligibility researched & Android backup plan ready
  - [ ] 1.4 Matching stock HyperOS firmware downloaded & SHA-256 verified
  - [ ] 1.5 Stock `boot.img` & `vendor_boot.img` unpacked and inspected
  - [ ] 1.6 Reusable kernel modules & firmware blobs cataloged
  - [ ] 1.7 Minimal Linux boot image (header v4, no `init_boot`) designed
  - [ ] 1.8 microSD and USB external rootfs mounting strategy verified
  - [ ] 1.9 Recovery plan completed in [docs/recovery-plan.md](docs/recovery-plan.md)
  - [ ] 1.10 First boot-test proposal (`docs/proposals/001-first-boot-test.md`) approved by owner
- [ ] **Phase 2:** Bootloader unlocked & Stage 1 temporary Linux boot (`fastboot boot` + external rootfs)
- [ ] **Phase 3:** P0 hardware enablement (Adreno 710 / DRM display, NT36532 touch, USB HID, WCN6750 Wi-Fi/SSH, charging/thermals, Hyprland + Omarchy)
- [ ] **Phase 4:** Stage 2 persistent dual boot (Linux on microSD) & host-free OS switching + OTA strategy
- [ ] **Phase 5:** P1 coding workstation & optional Stage 3 internal UFS (~96 GB) migration (owner approval required)

---

## Phase 0: Host & Repository Readiness

1. **Inspect host diagnostics and repository checks:**
   ```sh
   make doctor
   make validate
   ```
2. **Install missing macOS host tools** reported by `make doctor`:
   ```sh
   brew install android-platform-tools dtc gnu-sed grep
   ```
   Confirm `adb --version`, `fastboot --version`, `dtc --version`, `gsed --version`, and `ggrep --version` work, then re-run `make doctor STRICT=1`.
3. **Verify ARM64 container runtime:**
   - Ensure OrbStack (`orb`) or Docker (`docker`) is running with `linux/arm64` support, or prepare an ARM64 Linux VM (e.g., UTM) as an alternative.
   - Keep `adb` and `fastboot` on native macOS rather than relying on VM USB passthrough.

---

## Phase 1: First Milestone (Bootloader Locked — No Flashing / No Unlocking)

### 1.1 Inventory hardware and installed firmware
1. On the tablet: enable **Developer options** and **USB debugging**; connect via USB-C to the MacBook and accept the RSA debugging prompt.
2. Run the read-only inventory target:
   ```sh
   make inventory
   ```
3. Inspect the timestamped report under `private/inventory/<timestamp>/` (gitignored) and verify every claim from `note.md`:
   - Codename is `dizi` (`ro.product.device` / `ro.build.product`).
   - Exact HyperOS / MIUI / Android version and build fingerprint.
   - Kernel version (`uname -a`, expected Linux 5.10 GKI).
   - Virtual A/B enabled (`ro.virtual_ab.enabled`) and active slot (`ro.boot.slot_suffix`).
   - Partition layout (`/proc/partitions` / `ls -la /dev/block/by-name`) confirming boot header v4 assumptions and **absence of `init_boot`**.
   - Hardware drivers/nodes: Novatek NT36532 touch, Qualcomm WCN6750 Wi-Fi, Adreno 710 GPU, DRM display modules, `/sys/fs/pstore` / ramoops support.

### 1.2 Establish the ARM64 build environment
1. Build the reproducible ARM64 container defined in [env/Dockerfile.arm64](env/Dockerfile.arm64):
   ```sh
   make env-build
   ```
2. Verify `uname -m` inside the container reports `aarch64` and `clang`, `dtc`, `python3`, `lz4`, `zstd`, `cpio`, `e2fsprogs` are present without x86 emulation.

### 1.3 Research official Xiaomi unlock eligibility (Wi-Fi tablet)
1. Review Xiaomi's official HyperOS bootloader unlock rules and Mi Community application requirements for a **Wi-Fi-only** tablet (`dizi`), specifically clarifying how SIM/mobile-data binding rules apply when there is no cellular modem.
2. Verify Mi Unlock tool compatibility on the available **Windows PC** (USB drivers, fastboot recognition).
3. Prepare a full Android user data backup plan — **unlocking the bootloader forces a factory reset** of `userdata`.
4. Strictly avoid unofficial paid unlocking services or exploits.

### 1.4 Obtain matching stock firmware
1. Fetch the official Xiaomi stock recovery/fastboot firmware package matching the **exact** HyperOS version/region/build fingerprint captured in step 1.1.
2. Store the archive inside `firmware/` (gitignored) and record its SHA-256 checksum in `private/` and in [docs/recovery-plan.md](docs/recovery-plan.md) (without committing private identifiers).

### 1.5 Inspect stock `boot` and `vendor_boot` images
1. Extract `boot.img` and `vendor_boot.img` (or `payload.bin` -> images) from the stock firmware package inside `work/` (gitignored).
2. Unpack using Android boot image tools (`unpack_bootimg` / `magiskboot` / Python tools in the ARM64 container) and verify:
   - Boot image header version (`v4`).
   - Kernel `cmdline`, page size, OS version/patch level, `dtb` / `dtbo` layout.
   - Ramdisk contents and absence of `init_boot`.
   - Kernel config (`/proc/config.gz` or `extract-ikconfig` if available) for namespace, cgroup, overlayfs, ext4/f2fs/btrfs, USB, and microSD options.

### 1.6 Identify reusable kernel modules and firmware
1. Inspect `vendor_boot` ramdisk and vendor partitions/images from the stock package.
2. Catalog `.ko` kernel modules and `/vendor/firmware` blobs needed for:
   - Display panel & DRM pipeline
   - Novatek NT36532 touchscreen
   - Qualcomm WCN6750 Wi-Fi / Bluetooth
   - Adreno 710 GPU (`a7xx` / `zap` firmware)
   - Battery charging, PMIC, thermal zones, USB-C OTG/host mode, and microSD card reader.

### 1.7 Fetch reference sources and design a minimal Linux boot image
1. Preview and clone the upstream references listed in [config/sources.json](config/sources.json):
   ```sh
   make fetch-sources              # dry-run preview
   DRY_RUN=0 make fetch-sources    # clones into gitignored sources/
   ```
2. Study `sources/dizi-bringup` (primary), `sources/omarchy-on-xiaomi-pad-9-pro` (architecture reference only — remember Pad 9 Pro uses `init_boot` while `dizi` does not), `pipa` multiboot docs, `sources/mesa-for-android-container`, and `sources/omarchy`.
3. Design a `dizi`-specific boot image layout (header v4, kernel + initramfs + DTB/vendor_boot integration) without reusing another tablet's binaries.

### 1.8 Investigate microSD and USB external root filesystem support
1. Verify kernel drivers and initramfs block/USB/MMC modules needed to detect and mount a root filesystem from:
   - An external **microSD** card (primary Stage 1/2 target), and/or
   - A **USB-C flash drive / NVMe enclosure** (fallback).
2. Confirm that even if the bootloader cannot read ext4/btrfs on microSD directly, the Linux initramfs launched via `fastboot boot` can wait for `mmcblk*` / `sd*` and `switch_root` into it.

### 1.9 Produce a documented recovery plan
1. Fill out [docs/recovery-plan.md](docs/recovery-plan.md) with:
   - Exact stock firmware build ID and checksums.
   - Verified Virtual A/B slot state and snapshot rules.
   - Step-by-step fastboot recovery commands for both macOS and Windows PC.
   - Emergency recovery boundaries (what is never touched, what can always be restored).

### 1.10 Submit the first boot-test proposal for owner review
1. Create `docs/proposals/001-first-boot-test.md` specifying:
   - Exact image path and SHA-256 hash.
   - Confirmation that the first test is **RAM-only** (`fastboot boot`), writing **zero** bytes to flash partitions.
   - Expected boot flow, serial/pstore/USB-networking/SSH log capture plan, and rollback steps (force reboot back to stock HyperOS).
2. Obtain explicit owner approval before unlocking the bootloader or running any `fastboot` command.

---

## Phase 2: Bootloader Unlock & Stage 1 — Temporary Native Linux Boot

1. **Back up Android completely**, then perform official Xiaomi bootloader unlock (after eligibility approval & wait period).
2. **Verify stock HyperOS** boots normally after the unlock factory reset and re-enable USB debugging.
3. **Build kernel, minimal rootfs, and boot image** inside the ARM64 container:
   ```sh
   make kernel
   make rootfs
   make image
   make validate
   ```
4. **Stage 1 non-persistent boot test (external rootfs on microSD/USB):**
   ```sh
   # Always preview dry-run first:
   make boot-test IMAGE=build/boot-dizi-test.img CONFIRM_HASH=<sha256>

   # Only after owner approval of the exact hash and proposal:
   DRY_RUN=0 APPLY=1 make boot-test IMAGE=build/boot-dizi-test.img CONFIRM_HASH=<sha256>
   ```
5. **Collect diagnostics** (`make collect-logs`) including kernel `dmesg`, systemd/init logs, and `/sys/fs/pstore` after reboot if a panic occurs.

---

## Phase 3: P0 Hardware Enablement & Omarchy Bring-Up

Work through P0 priorities in order, verifying each with `make hardware-test`:

1. **Reliable storage & clean shutdown** on external microSD/USB rootfs.
2. **USB keyboard and mouse** (USB-C hub / HID).
3. **Wi-Fi (WCN6750) and SSH** for headless debugging and log capture.
4. **Display & DRM + Novatek NT36532 touchscreen.**
5. **Adreno 710 GPU hardware acceleration** (Mesa / Freedreno / Turnip) + **hardware-accelerated Hyprland**.
6. **Safe charging & thermal management** (battery limits, thermal throttling, preventing runaway heat).
7. **Omarchy desktop integration** running smoothly from external storage.

---

## Phase 4: Stage 2 — Persistent Dual Boot (Linux on microSD) & Host-Free Switching

1. **Investigate HyperOS Virtual A/B & OTA snapshot behavior** thoroughly so an Android OTA never bricks dual boot or orphans Linux boot slots.
2. **Implement persistent boot mechanism** (preserving stock HyperOS as the default OS during development) and **validate `make rollback`** back to pure stock HyperOS.
3. **Build a host-free OS switching workflow** (e.g., boot-slot / boot-selector / quick-reboot helper usable directly from Android and Omarchy without needing the MacBook).

---

## Phase 5: P1 Coding Workstation & Optional Stage 3 Internal UFS Migration

1. **Install and verify P1 developer stack:** Git, Neovim, terminal emulator, ARM64 VS Code (or equivalent), Chromium, Node.js, Python, Rust, Go, GCC/Clang, Claude Code, Codex CLI, `tmux`, `mise`.
2. **Enable remaining P1 system features:** Bluetooth keyboard/mouse, suspend/resume, container support (verify required kernel namespaces/cgroups), LUKS encryption & secure credential handling.
3. **Optional Stage 3 — Internal UFS migration (~96 GB target for Omarchy):**
   - **Preconditions:** P0 + P1 proven stable on microSD, exact UFS partition table measured, Virtual A/B OTA compatibility verified, recovery plan tested, and **explicit owner approval** obtained for the exact repartitioning plan.
4. **P2 enhancements (as time/support allow):** Audio, stylus, auto-rotation, on-screen keyboard, cameras, advanced power management.
