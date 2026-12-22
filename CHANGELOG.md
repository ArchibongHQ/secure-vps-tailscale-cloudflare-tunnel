# Changelog

All notable changes to this guide are recorded here. The format follows Keep a Changelog, and versions follow Semantic Versioning. A guide change that alters a step order, a command, or a safety claim is always called out in plain words, with what readers who already followed the old text should check.

## [Unreleased]

### Added

- Public website home at https://secure-vps-guide.pages.dev/ on Cloudflare Pages, serving the exact merged `website/index.html` bytes. README, website note, and roadmap now state the live address. Guide chapters, checker, and examples are unchanged, so release v0.2.0 still stands as the current guide pack.

## [0.2.0] - 2026-12-22

### Added

- Picture-first website source in `website/`, one self-contained file matching the reviewed copy byte for byte, with a short note on local review. Nothing deploys from this repository, and no public website home is published yet.
- `scripts/fresh-server-test.sh`, a read-only test draft for a throwaway Ubuntu 24.04 server, clearly labelled unrun on a real server, with optional changing steps defaulting to off.
- README website and fresh-server sections, current status table, and roadmap.

### Changed

- Provider prices rechecked on 22 December 2026. Vultr, Linode, and Hetzner rows now state what official feeds and pages showed that day, with reported figures still labelled reported.
- Coolify minimum size, ports, first administrator option, and root SSH shape now cite official Coolify pages read on 22 December 2026. The candidate root SSH setting stays labelled unproven.
- Headscale scope, web interface, and relay default now cite official Headscale pages. Feature gaps and latest release wording stay labelled reported.
- Tailscale facts stay labelled reported. Official Tailscale pages refused direct reads on 21 and 22 December 2026, and the chapters now say so with dates.
- Cloudflare Zero Trust free plan limits read again on 22 December 2026, with the checked date updated.

### Honest limits at this release

- The guide path has still not been run end to end on a fresh server. The fresh-server script is ready for that run and claims no result.
- Tailscale policy syntax, console labels, key expiry, port lists, and free plan limits rest on dated secondary reporting until an official page can be read or a throwaway tailnet test proves them.
- Prices, free plan limits, and dashboard labels change. Every dated claim names its checked date. Confirm on the official page before you pay or click.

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
