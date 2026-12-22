# 2.4 (63) public packaging revision 1 — 2026-12-21

Based on 41f1cd2. The launcher now preserves and checks three Wine fallback DLLs during installation. They are excluded from the app. Upgrading an older runtime can require a fresh setup. Exit Steam and games and back up saves before upgrading. Existing 2.4 users must manually update. This revision uses ad hoc signing, without Apple notarization. Individual games and upgrades on other Macs remain unverified.

Use the Finder ZIP for installation. Publish the Inputs ZIP next to it and keep both available together. The GitHub ZIP contains launcher source and patch files only. For builds see README.md. Do not publish raw logs, caches or private Actions artifacts.
