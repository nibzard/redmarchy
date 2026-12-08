Your configuration is well suited to experimenting with a native Linux port. The 8 GB RAM and 256 GB storage should be sufficient for a portable coding workstation, and your Apple Silicon MacBook can build ARM64 Linux software without CPU architecture emulation.

The main change to our project specification is that **dual boot is now a mandatory requirement**, not an optional feature.

## **1. Confirmed project configuration**

| Component            | Your configuration                         |
| -------------------- | ------------------------------------------ |
| Target               | Redmi Pad Pro Wi-Fi                        |
| Codename             | `dizi` — verify through ADB                |
| CPU                  | Snapdragon 7s Gen 2                        |
| GPU                  | Adreno 710                                 |
| Architecture         | ARM64                                      |
| RAM                  | 8 GB                                       |
| Storage              | 256 GB                                     |
| Development host     | Apple Silicon MacBook                      |
| Bootloader           | Locked                                     |
| Windows PC available | Yes                                        |
| Installation         | Native dual boot                           |
| Risk tolerance       | Experimental device, accepts hardware loss |
| Primary purpose      | Coding and software development            |
| Agents               | Claude Code + Codex                        |

## **2. Important discovery: dual boot already exists on Xiaomi tablets**

I found two relevant working implementations that your coding agents should study.

[Xiaomi Pad 6 Keyboard | Xiaomi Indonesia | Semua Spesifikasi dan Fitur](https://images.openai.com/static-rsc-4/BXEMDWBDUDadxpgVbSxQooUAywX-lOlgPVp9YyYcxOhD6aXyl-0DgDRIYUBVDlKOPoLzZ_dBw8SmOYa7BOBSDuugFnk7wpCBVZltv1os3-XHMmGJQ0pdmzaalTyTObYvgpgl587WnS0pMZu9Qh9ekYnoCL4jkjwFMEKitppCNqs?purpose=inline)

**Xiaomi Pad 6**

Native Linux and Android dual boot using separate boot slots. The project documents switching between operating systems without reinstalling them.

[Multiboot documentation](https://rr1111.github.io/pipa-linux-wiki/guides/5-linux-android-multiboot/?utm_source=chatgpt.com)&#x20;

[image](https://www.google.com/s2/favicons?domain=https://rr1111.github.io\&sz=32)

Linux on Pipa Wiki



[Adam Honse: "Got a Xiaomi Pad 5 Pro so that I could install #p…" - Mastodon](https://images.openai.com/static-rsc-4/opMSiGZjo67dCQRpwoN6IpbhmxQ4eVKZNfax0BGtOtNW5DUF55HBZk6l8Kv-VgG5uqZSg9b725FGNaIyfIg0ZMwxlxcXCrYt7OXj1W2BbA6fU2tl_MydJtuWOcU7ynpEiQ9iYSbS3Ts90SMRZ1j_Wt9zlylsy79g34Jdm_9uI6M?purpose=inline)

**Xiaomi Pad 9 Pro**

Native Omarchy with hardware GPU acceleration, Wi-Fi, Bluetooth, audio, touchscreen, charging and on-demand Android boot.

[Omarchy port repository](https://github.com/nervouna/omarchy-on-xiaomi-pad-9-pro?utm_source=chatgpt.com)&#x20;

[image](https://www.google.com/s2/favicons?domain=https://github.com\&sz=32)

GitHub



The second project is especially relevant because its developer also uses Codex on the tablet itself.

Neither implementation can be flashed directly onto your Redmi Pad Pro, but both provide architectural references.

## **3. Recommended dual-boot architecture**

Your tablet supports microSD expansion up to 1.5 TB. That gives us an opportunity to develop and test Linux without immediately repartitioning the internal storage.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://www.mi.com\&sz=32)

Mi Global Home



I would implement installation in three stages:

| Stage | Method                                             | Relative risk |
| ----- | -------------------------------------------------- | ------------- |
| 1     | Temporary Linux boot with external root filesystem | Lower         |
| 2     | Persistent dual boot with Linux on microSD         | Medium        |
| 3     | Persistent dual boot entirely on internal UFS      | Higher        |

External storage boot support still needs to be verified. The bootloader does not necessarily need to support microSD directly if the Linux kernel can mount it after starting.

### **Eventual internal storage allocation**

Proposed nominal storage allocation

Android

# **144 GB**

Omarchy

# **96 GB**

● Android● Omarchy● 16 GB estimated system reserve

Linux storage allocation

32 GB

96 GB

192 GB

Illustrative capacity planning only. Actual partition sizes, reserved space and filesystem overhead must be measured before repartitioning.

For coding and development, I would eventually allocate around 96 GB to Omarchy.

## **4. Important hardware-specific findings**

The existing [dizi-bringup repository](https://github.com/g8row/dizi-bringup?utm_source=chatgpt.com) documents the following specifications for your exact tablet:

| Component                      | Implementation     |
| ------------------------------ | ------------------ |
| Boot partition                 | 128 MiB            |
| Vendor boot partition          | 96 MiB             |
| Recovery partition             | 100 MiB            |
| Boot image format              | Header version 4   |
| Partition architecture         | Virtual A/B        |
| Stock kernel reference         | Linux 5.10.246 GKI |
| Touch controller               | Novatek NT36532    |
| Wi-Fi chipset                  | Qualcomm WCN6750   |
| Kernel crash logging           | Ramoops / pstore   |
| Separate `init_boot` partition | Not present        |

[image](https://www.google.com/s2/favicons?domain=https://github.com\&sz=32)

GitHub

The last point is particularly important. The Xiaomi Pad 9 Pro Omarchy project uses `init_boot`, which your tablet reportedly does not have. Therefore, its installer cannot simply be reused. Our agents must adapt the boot image construction process.

Also, virtual A/B is not the same as two completely independent operating system installations. Android OTA updates use boot slots and shared snapshot infrastructure. An improperly designed dual-boot implementation could interfere with Android updates or boot recovery.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://source.android.com\&sz=32)

Android Open Source Project



## **5. Updated specification for your coding agents**

Append this to the existing `AGENTS.md`. These requirements override conflicting instructions in the original specification.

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

Primary reference:\
[https://github.com/g8row/dizi-bringup](https://github.com/g8row/dizi-bringup)

Secondary references:\
[https://github.com/nervouna/omarchy-on-xiaomi-pad-9-pro](https://github.com/nervouna/omarchy-on-xiaomi-pad-9-pro)\
[https://rr1111.github.io/pipa-linux-wiki/guides/5-linux-android-multiboot/](https://rr1111.github.io/pipa-linux-wiki/guides/5-linux-android-multiboot/)\
[https://github.com/lfdevs/mesa-for-android-container](https://github.com/lfdevs/mesa-for-android-container)\
[https://github.com/omacom/omarchy](https://github.com/omacom/omarchy)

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

## **6. Your first practical task: unlock eligibility**

Because your bootloader is locked, I would start the official eligibility process while the coding agents perform their research.

**Important distinction:** keeping Android installed is possible in principle, but preserving its existing data through bootloader unlocking is not. You should expect a factory reset.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://source.android.com\&sz=32)

Android Open Source Project



Xiaomi restricts HyperOS unlocking permissions, and its official documentation states that eligibility is subject to account and device approval. Its general instructions also mention SIM-related requirements, which need clarification for your Wi-Fi-only tablet.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://www.mi.com\&sz=32)

Mi Global Home



Official resources:

- [Xiaomi bootloader unlocking FAQ](https://www.mi.com/global/support/faq/details/KA-07238/?utm_source=chatgpt.com)
- [Official Mi Unlock utility](https://en.miui.com/unlock/?utm_source=chatgpt.com)
- [Android SDK Platform Tools](https://developer.android.com/tools/releases/platform-tools/?utm_source=chatgpt.com)

Do not use unofficial paid unlocking services or undocumented exploits.

## **7. Prepare your MacBook**

Install the initial tools:

```
brew install android-platform-tools \
  git python llvm cmake ninja \
  dtc jq zstd lz4 \
  gnu-sed grep coreutils
```

For the Linux build environment, an ARM64 virtual machine through UTM is a reasonable starting point. I would allocate:

| Resource     | Recommended                   |
| ------------ | ----------------------------- |
| CPU          | 4–8 cores                     |
| RAM          | 8–16 GB, depending on Mac RAM |
| Disk         | 100–150 GB                    |
| Guest OS     | ARM64 Linux                   |
| Build target | AArch64                       |

Keep ADB and Fastboot on macOS rather than depending on VM USB passthrough during flashing.

## **8. Coding workstation target**

Once Omarchy is running, your tablet could become a completely independent development device.

[Продление срока службы батареи ноутбука в Linux с помощью ограничения максимального уровня зарядки](https://images.openai.com/static-rsc-4/TBytu6S7o3DWNntluqgzueeKlYig2n4UAvW3tgrd-dppuIjA8_FrZtO0ieq36SOhuSWirmPzen8vBYuutSZYGUjNvsBRYoOkIXDgL_yxCDMCsY9xnhbypCadLvPbxdDey4wWl5V8kNky9FgUSPeW0VoJXK-_4ntC3umdgO84dtU?purpose=inline)

[Vercel - Omarchy Themes](https://images.openai.com/static-rsc-4/g9vbplW9BT_yl9-EskJsl3Vf27f6W5WZhBr5X9vsSYS5CNzx_LtNC2hnjJA9Hp5Fnl1k8d9Gtx8y7Dwhx57fJl31kI5q3sjG3SVN5eZJOp3qlvtzYmwMLFzOomXvQiX7--dhlXt-WPsRnZEHk2-d30W_v3bUplu_UpDMvU8Nb3o?purpose=inline)

[Is there a way that I can do programming on my phone? : r/learnprogramming](https://images.openai.com/static-rsc-4/x_8mp_o_rXkRQcG47MufGzVzLeo26AAubxYG6A0E_cX61F3MhegGXJ2O8sVJuaJUIUTWZfxoEncQS7kGNBSSV1E8nnxlRfSvnuNNlVXb_sBrI-TfnNduTkzRtffy6ezMpIQAonX36p2boGWDEMVGXF4QYnEHh48DUJNMUATiPAI?purpose=inline)

13

The intended workflow:

- Native Linux terminal and Neovim.
- Claude Code and Codex directly on the tablet.
- Local Git repositories and development tools.
- SSH into your MacBook or remote servers for heavy compilation.
- Browser-based testing.
- Bluetooth or USB keyboard and mouse.
- Android available whenever you need conventional tablet applications.

With 8 GB RAM, terminal-based AI coding agents and ordinary development should be practical. Large local AI models, heavy container workloads and extensive parallel compilation will be more limited.

Container support is worth investigating early because Android vendor kernels sometimes lack Linux features required for conventional developer tooling.

## **9. Final risk assessment for your particular setup**

| Risk                             | Assessment                      |
| -------------------------------- | ------------------------------- |
| Factory reset from unlocking     | Expected                        |
| Xiaomi refuses unlock permission | Possible project blocker        |
| Temporary boot failure           | Likely during development       |
| Permanent brick                  | Possible                        |
| Android OTA breaks dual boot     | Significant without safeguards  |
| Internal storage corruption      | Significant if repartitioning   |
| GPU incompatibility              | Major engineering challenge     |
| Incomplete Linux kernel features | Likely                          |
| Reduced Android security         | Expected after unlocking        |
| Incomplete peripheral support    | Likely during early development |

Your willingness to risk the tablet makes the project more practical, but I would still avoid unnecessary risks. In particular, I would not touch the partition table until Omarchy has successfully booted and demonstrated hardware acceleration.

## **10. Our development roadmap**

# **0 / 9**

Completed

**Prepare MacBook and Git project**

Development environment

**Back up Android and obtain unlock permission**

Security and recovery

**Inspect firmware and build minimal Linux**

Kernel development

**Boot Linux using external storage**

First major milestone

**Enable Adreno 710 graphics and touchscreen**

Hardware enablement

**Run Omarchy and development tools**

Usable workstation

**Implement reliable Android/Linux switching**

Dual boot

**Migrate Linux to internal storage**

Optional final installation

**Validate power management and stability**

Production readiness

**My recommendation:** name the project `Omarchy Dizi` and develop it as an open-source, reproducible native Linux port specifically for the Redmi Pad Pro Wi-Fi.

We now have enough information to begin development without any further preliminary questions. The remaining unknowns are the installed HyperOS version, actual partition state, unlocking eligibility, temporary boot support and native GPU compatibility. Your coding agents can investigate these directly once the tablet is connected.
