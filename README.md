# redmarchy

Native **Android (HyperOS) + Omarchy Linux** dual-boot bring-up for the **Xiaomi Redmi Pad Pro Wi-Fi (`dizi`)**.

## Hardware Target

| Component | Target Specification |
| --- | --- |
| Device | Xiaomi Redmi Pad Pro Wi-Fi (`dizi`) |
| SoC / GPU | Snapdragon 7s Gen 2 (`SM7435`) / Adreno 710 |
| Architecture | ARM64 (`aarch64`) |
| Memory / Storage | 8 GB RAM / 256 GB UFS + microSD |
| Stock Kernel / Boot | Linux 5.10 GKI, Boot Header v4, Virtual A/B, no separate `init_boot` |
| Touch / Wi-Fi | Novatek NT36532 / Qualcomm WCN6750 |

## Safety & Dual-Boot Guarantees

- **Bootloader locked during Milestone 1:** No unlocking or flashing occurs until hardware inventory, stock firmware acquisition, image inspection, recovery documentation, and owner sign-off are complete.
- **HyperOS preserved:** Android remains bootable and is the default OS during development. Internal storage is not repartitioned until Linux works reliably from external storage and the owner explicitly approves migration.
- **Dry-run by default:** Deployment targets default to `DRY_RUN=1`. Persistent writes require explicit `DRY_RUN=0 APPLY=1` along with verified SHA-256 hash, target partition, active slot, expected effects, and rollback procedure.
- **Programmatic guardrails:** Partition allow/deny lists are defined in [config/partitions.json](config/partitions.json) and enforced by [scripts/device-ctl.sh](scripts/device-ctl.sh), independent of agent instructions.
- **Single hardware controller:** All `adb` and `fastboot` commands serialize through [scripts/device-ctl.sh](scripts/device-ctl.sh) with atomic locking (`.locks/device.lock`) so concurrent agents cannot contend for the device.
- **No private data in Git:** Backups, stock firmware images, credentials, device-identifying inventories, and logs stay in gitignored directories (`private/`, `backups/`, `firmware/`, `logs/`).

## Repository Layout

- [step-by-step.md](step-by-step.md) — Actionable phase-by-phase execution plan and milestone checklist
- [AGENTS.md](AGENTS.md) — Authoritative agent rules, hardware specs, and workflow requirements
- [note.md](note.md) / [research.md](research.md) — Original project notes and reference research
- [Makefile](Makefile) — Reproducible host, build, validation, and guarded device targets
- [config/partitions.json](config/partitions.json) — Programmatic partition safety policy
- [config/sources.json](config/sources.json) — Upstream reference repositories and documentation links
- [env/Dockerfile.arm64](env/Dockerfile.arm64) — Reproducible `linux/arm64` build container definition
- [scripts/](scripts/) — Hardware controller, host diagnostics, validation, and build/test stubs
- [docs/recovery-plan.md](docs/recovery-plan.md) — Stock HyperOS recovery plan template

## Quickstart

```sh
make help
make doctor
make validate
```

Read [step-by-step.md](step-by-step.md) and [AGENTS.md](AGENTS.md) before connecting the tablet or running device commands.

## License

Licensed under the [MIT License](LICENSE).
