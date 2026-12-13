# Syrgrid Open Transparent Specifications (`open-specs/`)

> Licensed under the **MIT License** (see [../LICENSE](../LICENSE), Section A).

This directory is part of Syrgrid's **Plan C ("Closed-Source Product + Open Verification Layer")** architecture: while proprietary scheduling heuristics and calibrated hardware tables remain closed-source commercial IP, **every Windows registry/power/policy tweak Syrgrid Lite is allowed to apply — and every hazardous tweak permanently blocked by Syrgrid — is published transparently in machine-readable JSON**.

## Files

- [`lite-safe-tweaks-manifest.json`](./lite-safe-tweaks-manifest.json): Auto-exported directly from the compiled `CoreForge.Core` `TuneCatalog` and `LiteRpcAllowlist` for the current release. Lists:
  - Exact tweak ID, category, risk level, and rollback capability
  - Exact Windows registry path / value / power GUID / policy target
  - Laptop exclusion guards (e.g., Ultimate Performance / ASPM / USB selective suspend / `disabledynamictick` excluded on laptops)
  - The full list of `Forbidden` / `HighRisk` tweaks permanently refused by Syrgrid Lite

## Independent Cross-Verification

Auditors can pair this manifest with Sysinternals Process Monitor (`ProcMon.exe`) and [`../tools/Verify-SyrgridTrust.ps1`](../tools/Verify-SyrgridTrust.ps1) to confirm that every OS tweak written by Syrgrid Lite stays strictly within the declared allowlist and restores cleanly on snapshot rollback.
