# Project Configuration — Redmi Pad Pro Dual Boot

## Confirmed owner requirements

- Target: Xiaomi Redmi Pad Pro Wi-Fi, codename dizi.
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

Preserve a bootable stock HyperOS installation.

Do not replace Android with Linux.

Prefer Android as the default operating system during development.

Investigate temporary native Linux boot and external root filesystem storage before persistent installation.

Do not repartition internal storage until Linux functionality has been demonstrated and the owner explicitly approves the migration.

Target approximately 96 GB of internal Linux storage eventually, subject to verified partition constraints and owner approval.

Never assume virtual A/B slots are independent operating systems.

Investigate Android OTA snapshot behavior and implement an update compatibility strategy.

Provide a convenient operating system switching mechanism that eventually works without requiring a MacBook.

## Hardware-specific research

Primary reference:
https://github.com/g8row/dizi-bringup

Secondary references:
https://github.com/nervouna/omarchy-on-xiaomi-pad-9-pro
https://rr1111.github.io/pipa-linux-wiki/guides/5-linux-android-multiboot/
https://github.com/lfdevs/mesa-for-android-container
https://github.com/omacom/omarchy

Verify the following reported hardware configuration against the connected device:

- Linux 5.10 GKI kernel.
- Android boot image header v4.
- Virtual A/B partition architecture.
- No separate init_boot partition.
- Novatek NT36532 touchscreen.
- Qualcomm WCN6750 wireless chipset.
- Adreno 710 GPU.
- Device-specific DRM display modules.
- Ramoops and pstore crash logging.

Do not use another tablet's boot images, firmware or installer directly.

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

Prefer a reproducible ARM64 build environment.

Do not require x86 emulation unless a specific legacy tool makes it necessary.

## Development priorities

P0 — Essential:

- Reliable dual boot.
- Recovery to stock HyperOS.
- Hardware-accelerated Hyprland.
- Display and touch.
- USB keyboard and mouse.
- Wi-Fi and SSH.
- Safe charging and thermal management.
- Reliable storage and shutdown.

P1 — Coding workstation:

- Git.
- Neovim.
- Terminal emulator.
- ARM64 VS Code or equivalent.
- Chromium.
- Node.js.
- Python.
- Rust.
- Go.
- GCC and Clang.
- Claude Code.
- Codex CLI.
- tmux.
- mise.
- Bluetooth keyboard and mouse.
- Suspend and resume.
- Container support where supported by kernel configuration.
- Encrypted Linux storage and secure credential handling.

P2 — Additional tablet functionality:

- Audio.
- Stylus.
- Auto-rotation.
- On-screen keyboard.
- Cameras.
- Advanced power management.

## Build and deployment workflow

Implement reproducible commands equivalent to:

- make doctor
- make inventory
- make fetch-sources
- make kernel
- make rootfs
- make image
- make validate
- make boot-test
- make collect-logs
- make hardware-test
- make rollback

These are proposed project interfaces, not existing tools.

All deployment operations must default to dry-run.

Persistent writes require explicit approval for the exact image hash, destination partition, active slot, expected effects and rollback procedure.

Enforce partition restrictions independently of AI-agent instructions.

Use a single hardware controller to prevent concurrent access by Claude Code and Codex.

Keep private backups and credentials outside Git.

## First milestone

While the bootloader remains locked:

1. Inventory hardware and installed firmware.
2. Establish the ARM64 build environment.
3. Research official Xiaomi unlock eligibility for this Wi-Fi tablet.
4. Obtain matching stock firmware.
5. Inspect stock boot and vendor_boot images.
6. Identify reusable kernel modules and firmware.
7. Design a minimal Linux boot image.
8. Investigate microSD and USB root filesystem support.
9. Produce a documented recovery plan.
10. Submit the first boot-test proposal for owner review.

No device flashing or bootloader unlocking during this milestone.
