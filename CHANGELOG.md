# Changelog

All notable changes to this guide are recorded here. The format follows Keep a Changelog, and versions follow Semantic Versioning. A guide change that alters a step order, a command, or a safety claim is always called out in plain words, with what readers who already followed the old text should check.

## [Unreleased]

Nothing yet.

## [0.1.0] - 2026-12-21

First public release.

### Added

- Seventeen chapters: the big picture and honest costs, three doors, before you buy, create the VPS, first login and hardening, the Tailscale corridor, locking it one way, one small app, Cloudflare Tunnel, Cloudflare Access, closing the public doors, tested backups, daily care, lockout recovery, optional Coolify, a Headscale appendix, and a glossary with checklists.
- Original diagrams for the core ideas, with alt text, stored with the chapters.
- Three placeholder examples in `examples/`: a one-way Tailscale grants policy with `tag:server` and policy tests, a Docker Compose hello app bound to `127.0.0.1:3000`, and a locally managed cloudflared config with a catch-all 404.
- `scripts/check-server.sh`, a read-only checker that reports listening ports, firewall state, SSH settings, Tailscale state, tunnel service state, automatic updates, pending reboots, disk space, failed services, and Docker published ports. It changes nothing, asks for no password, and prints no secrets.
- `tests/test-check-server.sh`, plain bash tests with stub tools and fixture configs, covering a real run, missing tools, a risky server, the guide end state, and read-only behaviour by construction.
- Contribution, security, and conduct files, issue and pull request templates, and a continuous integration workflow that runs the tests and shellcheck only. There is no deploy workflow, because this repository holds source only.

### Honest limits at this release

- Prices and free plan limits are dated in the chapters and must be confirmed on the official provider page before buying.
- Some Tailscale and Coolify details rest on secondary reporting of official documentation and are labelled as reported in the chapters, with what to confirm.
- The checker is proven by stub-based tests and ordinary machine runs. A fresh-server run of the full main path is still owed before any stronger claim.
