# AGENTS.md — Redmi Pad Pro Dual Boot (`redmarchy`)

This document is the authoritative specification for coding agents (Claude Code, Codex, Antigravity, etc.) working in this repository. It incorporates the project configuration in [note.md](note.md) and enforces repository-level safety controls.

## Confirmed owner requirements

- Target: Xiaomi Redmi Pad Pro Wi-Fi, codename `dizi`.
- SoC: Snapdragon 7s Gen 2, SM7435.
- GPU: Adreno 710.
- Architecture: ARM64.
- RAM: 8 GB.
- Storage: 256 GB.
- Host: Apple Silicon MacBook.
- Secondary host: Windows PC available.
- Bootloader: currently locked.
- Required installation: native Android and Omarchy dual boot.
- Primary use: coding and software development.
- Device is experimental; owner accepts the possibility of permanent hardware loss.
- Acceptance of hardware risk does not authorize destructive commands.

## Mandatory dual-boot requirements

- Preserve a bootable stock HyperOS installation.
- Do not replace Android with Linux.
- Prefer Android as the default operating system during development.
- Investigate temporary native Linux boot and external root filesystem storage before persistent installation.
- Do not repartition internal storage until Linux functionality has been demonstrated and the owner explicitly approves the migration.
- Target approximately 96 GB of internal Linux storage eventually, subject to verified partition constraints and owner approval.
- Never assume virtual A/B slots are independent operating systems.
- Investigate Android OTA snapshot behavior and implement an update compatibility strategy.
- Provide a convenient operating system switching mechanism that eventually works without requiring a MacBook.

## Hardware-specific research

Primary reference:
- `https://github.com/g8row/dizi-bringup`

Secondary references:
- `https://github.com/nervouna/omarchy-on-xiaomi-pad-9-pro`
- `https://rr1111.github.io/pipa-linux-wiki/guides/5-linux-android-multiboot/`
- `https://github.com/lfdevs/mesa-for-android-container`
- `https://github.com/omacom/omarchy`

Verify the following reported hardware configuration against the connected device:

- Linux 5.10 GKI kernel.
- Android boot image header v4.
- Virtual A/B partition architecture.
- No separate `init_boot` partition.
- Novatek NT36532 touchscreen.
- Qualcomm WCN6750 wireless chipset.
- Adreno 710 GPU.
- Device-specific DRM display modules.
- Ramoops and pstore crash logging.

Do not use another tablet's boot images, firmware, or installer directly.

## Development host

Use native macOS for:

- ADB and Fastboot.
- USB device management.
- Git and agent coordination.
- Image transfer.
- Device diagnostics.
- Deployment approval.

Use an ARM64 Linux VM or container for:

- Kernel compilation.
- Root filesystem construction.
- Arch Linux ARM package building.
- Linux-specific image tools.
- Automated build and integration tests.

Prefer a reproducible ARM64 build environment ([env/Dockerfile.arm64](env/Dockerfile.arm64)). Do not require x86 emulation unless a specific legacy tool makes it necessary.

## Development priorities

### P0 — Essential

- Reliable dual boot.
- Recovery to stock HyperOS.
- Hardware-accelerated Hyprland.
- Display and touch.
- USB keyboard and mouse.
- Wi-Fi and SSH.
- Safe charging and thermal management.
- Reliable storage and shutdown.

### P1 — Coding workstation

- Git, Neovim, terminal emulator, ARM64 VS Code or equivalent, Chromium.
- Node.js, Python, Rust, Go, GCC and Clang.
- Claude Code, Codex CLI, `tmux`, `mise`.
- Bluetooth keyboard and mouse.
- Suspend and resume.
- Container support where supported by kernel configuration.
- Encrypted Linux storage and secure credential handling.

### P2 — Additional tablet functionality

- Audio, stylus, auto-rotation, on-screen keyboard, cameras, advanced power management.

## Build and deployment workflow

Use the `Makefile` interfaces backed by `scripts/`:

- `make doctor`
- `make env-build`
- `make inventory`
- `make fetch-sources`
- `make kernel`
- `make rootfs`
- `make image`
- `make validate`
- `make boot-test`
- `make collect-logs`
- `make hardware-test`
- `make rollback`

## Repository enforcement rules

1. **Single hardware controller:** All `adb` and `fastboot` device operations MUST go through [scripts/device-ctl.sh](scripts/device-ctl.sh), which acquires an exclusive atomic lock at `.locks/device.lock` so Claude Code, Codex, and other tools cannot access hardware concurrently. Do not invoke raw `adb` or `fastboot` directly outside `scripts/device-ctl.sh`.
2. **Programmatic partition guardrails:** Partition policies live in [config/partitions.json](config/partitions.json) and are enforced in code by [scripts/device-ctl.sh](scripts/device-ctl.sh). Critical bootloader, radio, persist, `super`, `userdata`, and `gpt` partitions are permanently denied. During Milestone 1, `persistent_write_allowed_partitions` is empty (`[]`), blocking all persistent writes.
3. **Dry-run default and explicit approval:** All deployment operations default to `DRY_RUN=1`. Non-persistent `boot-test` requires `IMAGE=<path>` and `CONFIRM_HASH=<sha256>` plus `DRY_RUN=0 APPLY=1` to execute `fastboot boot`. Persistent writes additionally require `TARGET_PARTITION`, `TARGET_SLOT`, `EXPECTED_EFFECTS`, and `ROLLBACK_DOC`, and will only proceed for partitions explicitly allowlisted in [config/partitions.json](config/partitions.json) with owner approval.
4. **No private artifacts in Git:** Never commit backups, stock firmware archives, vendor blobs, credentials, device-identifying inventory dumps, or raw logs. Store them only in gitignored paths (`private/`, `backups/`, `firmware/`, `blobs/`, `credentials/`, `logs/`, `sources/`, `build/`).
5. **Commit hygiene:** Use Conventional Commits (`type(scope): summary`, imperative mood, <=72 characters). Do not amend, rebase, or rewrite shared history.

## First milestone (bootloader locked)

While the bootloader remains locked (no device flashing or bootloader unlocking during this milestone):

1. Inventory hardware and installed firmware.
2. Establish the ARM64 build environment.
3. Research official Xiaomi unlock eligibility for this Wi-Fi tablet.
4. Obtain matching stock firmware.
5. Inspect stock `boot` and `vendor_boot` images.
6. Identify reusable kernel modules and firmware.
7. Design a minimal Linux boot image.
8. Investigate microSD and USB root filesystem support.
9. Produce a documented recovery plan ([docs/recovery-plan.md](docs/recovery-plan.md)).
10. Submit the first boot-test proposal (`docs/proposals/001-first-boot-test.md`) for owner review.
