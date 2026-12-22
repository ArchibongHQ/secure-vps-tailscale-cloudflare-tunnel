<!-- secure-vps: v0.2.0 | readme structure adopted from the master README template, 2026-12-21 -->

<div align="center">

# Secure VPS

**Secure VPS is a beginner guide for a first-time server owner. It helps you run web apps on a low-cost rented Linux server, with a private corridor for you and a tunnel front door for visitors, and no public doors left open.**

Words in that sentence, in plain form: a VPS (virtual private server) is a rented slice of a real computer in a data centre. Linux is the operating system, the base software that runs programs. Tailscale is the private corridor between your own devices and the server. Cloudflare Tunnel is the outbound phone line your server opens to Cloudflare, so visitors arrive without knocking on the server. A public inbound port is a numbered door other computers use to start a connection to yours. This guide keeps those doors shut.

[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)
[![Release: v0.2.0](https://img.shields.io/badge/release-v0.2.0-green.svg)](../../releases)
[![Chapters: 17](https://img.shields.io/badge/chapters-17-informational.svg)](#chapters)

[Start at chapter 1](docs/01-the-big-picture.md) · [Quick Start](#quick-start) · [Chapters](#chapters) · [Glossary](docs/17-glossary-and-checklists.md) · [Checker](#checker) · [Examples](examples/README.md) · [Contributing](CONTRIBUTING.md)

![A house stands for your server. The street door is the public internet address. A private corridor labelled Tailscale connects your laptop and phone to the house. A phone line labelled Cloudflare Tunnel runs out of the house to Cloudflare, and visitors reach your app through that line instead of knocking on the street door.](docs/images/02-the-house.svg)

*The house picture: corridor for you, phone line for visitors, street door shut.*

</div>

**Status:** v0.2.0. Seventeen chapters, three example configs (a config is a settings file), one read-only checker script with tests, a picture-first website live at [https://secure-vps-guide.pages.dev/](https://secure-vps-guide.pages.dev/) with source in [`website/`](website/README.md), and a fresh-server test script that is still unrun on a real server. Facts checked against official documentation and dated secondary reports on 21 and 22 December 2026.

**Honest limit, before you buy anything:** this release has not yet been run end to end on a fresh server. It was checked against official documentation, dated secondary reports, and local tests. Follow the check in each chapter. Keep a second terminal open during risky steps. Prices, free plan limits, and dashboard labels change, so the chapters date every number and tell you to check the official page before you pay or click.

| Surface | State |
|---|---|
| Chapters 1 to 14, the main path | Written to follow in order, not yet proven end to end on a fresh server |
| Chapter 15, optional Coolify | Optional, dashboard stays private, parts reported and unproven |
| Chapter 16, Headscale appendix | Concept and tradeoffs only, no install steps |
| Chapter 17, glossary and checklists | Glossary, checklists, and the full honesty note |
| Example configs in [`examples/`](examples/README.md) | Ready, placeholders only |
| Checker in [`scripts/check-server.sh`](scripts/check-server.sh) | Ready, read-only, tests in [`tests/`](tests/test-check-server.sh) |
| Website at [https://secure-vps-guide.pages.dev/](https://secure-vps-guide.pages.dev/), source in [`website/`](website/README.md) | Live on Cloudflare Pages, served bytes match the merged source |
| Fresh-server test in [`scripts/fresh-server-test.sh`](scripts/fresh-server-test.sh) | Draft, read-only default, unrun on a real server |

**Try it:** read [chapter 1](docs/01-the-big-picture.md) and [chapter 2](docs/02-three-doors.md) first. Decide who needs access. Then follow the chapters in order. You do not need to clone anything yet. A clone is a copy of this guide folder on your own machine. The checker runs on your server after setup, not on your laptop before you have a server. Running it on a laptop would report on the laptop, which teaches the wrong lesson. Chapter 13 gives the exact steps to get the checker onto the server. Keep the [glossary in chapter 17](docs/17-glossary-and-checklists.md) open while you read. It explains every term in one line.

## Contents

- [What It Does](#what-it-does)
- [Who It Is For, and Who It Is Not For](#who-it-is-for-and-who-it-is-not-for)
- [Why This Exists](#why-this-exists)
- [Honest Safety](#honest-safety)
- [Visual Workflow](#visual-workflow)
- [Architecture](#architecture)
- [Core Concepts](#core-concepts)
- [Chapters](#chapters)
- [Quick Start](#quick-start)
- [Standard Procedure](#standard-procedure)
- [Checker](#checker)
- [Website](#website)
- [Test It on a Fresh Server](#test-it-on-a-fresh-server)
- [Examples](#examples)
- [What It Will Not Do](#what-it-will-not-do)
- [Configuration and Privacy](#configuration-and-privacy)
- [Repository Map](#repository-map)
- [Development Commands](#development-commands)
- [Roadmap](#roadmap)
- [Contributing](#contributing)
- [Sources and Honest Limits](#sources-and-honest-limits)
- [Licence](#licence)
- [Maintainer Note](#maintainer-note)

## What It Does

This repository is a guide, not an app and not a hosting service. It walks you, one step at a time, with a check after each risky change, from buying one small Linux server to running your own web apps on it with no public inbound ports open. A VPS is a rented slice of a real computer in a data centre. Inbound ports are the doors other computers use to start a connection to yours. This guide keeps those doors shut and still lets you and your visitors in, through two safer paths.

By the end of the main path you will have:

1. One Ubuntu LTS server, updated, with a named admin user and key-only SSH login. An admin user is your named account with administrator power when you ask for it with `sudo`. SSH is the encrypted way you type commands on a server from your own computer. LTS means long-term support, so security fixes keep coming for years.
2. Tailscale on the server and on your devices, with a one-way policy. Your laptop and phone can reach the server. The server cannot start connections back to them.
3. One small app running on `127.0.0.1` only. That address means inside this server only, like a room with no street door. The app starts again after a reboot.
4. A Cloudflare Tunnel that publishes the app at a hostname like `app.example.com`. Your server calls out to Cloudflare and keeps the line open, so visitors arrive without any public inbound port.
5. Cloudflare Access in front of any private tool, created before the hostname is published, so the tool is never public for even one minute.
6. Provider and host firewalls blocking unsolicited public inbound traffic on IPv4 and IPv6, proven by tests you run from outside. A firewall is a guard that decides which connections may pass.
7. Backups outside the server, with one restore drill completed and timed.
8. A care calendar and a lockout recovery ladder you can follow when you are tired or stressed.

Chapters 1 to 16 follow the same shape. A picture first, the plain idea, why we do this, exact steps, a check that it worked, what to do if it fails, and how to undo it. Some chapters add a short "Before you start" part. Chapter 17 is different on purpose. It is the glossary and checklists, with no steps to run. No step appears without its reason.

## Who It Is For, and Who It Is Not For

**For:**

- A first-time server owner, 18 or older, who can use a terminal a little or is willing to copy commands one at a time.
- Anyone who wants to run one or a few web apps, a personal tool, or a small site, in any country, with any provider, in any currency.
- Anyone who does not want to pay platform prices, and does not want the whole internet knocking on their server.
- Anyone who has never set up SSH keys, a firewall, or DNS. DNS is the phone book that turns a name like `app.example.com` into an address. Every term is explained in one line the first time it appears.

**Not for:**

- A large or high-traffic production service. Scaling, load balancing, and multi-server setups are named as next steps, not taught.
- Email hosting, game servers, or voice and video calling servers. A tunnel fits those jobs poorly, and the guide says so.
- Windows Server. The guide is written for Ubuntu 24.04 LTS. That is the main path at this release. It has not yet been proven end to end on a fresh server.
- Anyone who wants a script to harden the server for them. There is no auto-hardening script here, on purpose. A script that closes ports for a beginner is a lockout machine. The guide teaches each step and proves it with a test login.

## Why This Exists

A rented server can be low cost, and that is the trap. The moment it starts, the whole internet can try its doors: password guessing on SSH, scans for open app ports, and probes for old software. Most beginner guides either open the doors and hope, or list hardening commands with no reasons and no way back when a step locks you out.

This guide takes the other route. Decide who needs access before you install anything. Give yourself a private corridor first, with Tailscale. Publish apps through an outbound tunnel, so no public door needs to open at all. Put an identity check in front of private tools. Close the public doors last, after the private paths are proven, and test from outside that they are really shut. Then back up, restore once for real, and write down how you will care for the server and get back in when you lock yourself out.

## Honest Safety

Read this before you start, because the claim matters and it is easy to oversell.

This setup reduces direct exposure. With no public inbound ports open, strangers cannot knock on your SSH or app ports at all, and that removes a whole class of guessing and scanning. That is a real gain, and it is the point of the guide.

It does not make a weak app strong. If your app has a weak password, an old library with a known hole, or a bug that leaks data, the tunnel will faithfully carry visitors to that weakness. Cloudflare Access adds an identity check in front of a private tool, and you still keep the app's own login switched on. Updates, backups, and strong passwords still matter. Chapters 1 and 10 say this again where you will meet it in practice.

Nothing here is a promise of safety. It is a smaller, clearer set of doors, each with a named guard, and a test that proves each guard is awake.

## Visual Workflow

The whole guide is one path, in this order, because order is where beginners get hurt:

```mermaid
flowchart TD
    A[Chapters 1 to 2: picture and three doors] --> B[Chapters 3 to 5: buy, create, harden]
    B --> C[Chapters 6 to 7: Tailscale corridor, locked one way]
    C --> D[Chapter 8: one small app on 127.0.0.1]
    D --> E[Chapter 10 first for private tools: Access bouncer]
    E --> F[Chapter 9: Tunnel publishes the hostname]
    F --> G[Chapter 11: close public doors, test from outside]
    G --> H[Chapters 12 to 14: backups, care, lockout ladder]
    H --> I[Run the checker, then monthly care]
```

In words: decide who needs access. Build the server. Open your private corridor. Run one app inside the house. For a private tool, put the bouncer in place before its hostname goes public. Then publish through the tunnel. Close the street doors. Then prove backups and recovery. Chapters 15 and 16 are optional reading after the main path works. Chapter 17 is the glossary and checklists to use during the whole guide.

## Architecture

Three paths, each with one job, and no path doing another path's job:

| Path | Who uses it | How it reaches the server | Public inbound port |
|---|---|---|---|
| Tailscale private corridor | You, for administration and SSH | Your devices join a private network with the server | None |
| Cloudflare Tunnel | Visitors to your apps | The server calls out to Cloudflare and keeps the line open | None |
| Cloudflare Access | Named people opening a private tool | An identity check in front of the tunnel hostname | None |

Inside the server, apps listen on `127.0.0.1` only, so only software on the same server, such as the tunnel connector, can reach them. Two firewall layers, the provider fence and the host fence, block unsolicited public inbound traffic on IPv4 and IPv6. The checker script reads the result and reports it in plain words. Nothing in this repository runs a service, holds your data, or phones home.

## Core Concepts

- **Three doors.** Only you: Tailscale alone. Named people in a browser: Tunnel plus Access. The public: Tunnel plus the app's own login. Chapter 2 helps you pick before you install anything.
- **One-way corridor.** Your devices may start connections to the server. The server may not start connections to your laptop or phone. A new tailnet starts with an allow-all policy, so chapter 7 replaces it with a short list. The exact policy syntax is reported from secondary sources, dated 21 December 2026, so confirm it on the official page on the day. Removing the rules section brings allow-all back, and the chapter warns about that trap.
- **Inside versus street.** `127.0.0.1` is a room inside the house. `0.0.0.0` is a window facing the street. Apps behind the tunnel belong inside, and chapter 8 shows the Docker port trap, where a published container port can step around the host firewall.
- **Bouncer before road.** For a private tool, create the Access application and its Allow policy before publishing the hostname. The tunnel is the road. Access is the bouncer standing on it.
- **Backups are restores.** A snapshot is not a backup, and a backup you have never restored is a hope. Chapter 12 makes you restore once, into a throwaway place, and time it.
- **Read-only checker.** The one script in this repo only reads and reports. It cannot lock you out, because it changes nothing.

## Chapters

| Chapter | Title | What you get |
|---|---|---|
| 1 | [The big picture](docs/01-the-big-picture.md) | What a VPS is, honest costs with dates, and the safety claim kept honest |
| 2 | [Three doors](docs/02-three-doors.md) | Decide who needs access before you install anything |
| 3 | [Before you buy](docs/03-before-you-buy.md) | Accounts, multi-factor authentication, recovery codes, SSH keys, size and region |
| 4 | [Create the VPS](docs/04-create-the-vps.md) | Ubuntu LTS choice, key added at creation, recovery console check |
| 5 | [First login and hardening](docs/05-first-login-hardening.md) | Updates, named admin user, key-only SSH, automatic security updates |
| 6 | [Tailscale, your private corridor](docs/06-tailscale-corridor.md) | Install, MagicDNS names, ordinary SSH over the private address |
| 7 | [Lock the corridor one way](docs/07-lock-the-corridor.md) | One-way grants policy (reported syntax, dated), tags, key expiry, what stays off and why |
| 8 | [Run one small app first](docs/08-run-one-small-app.md) | Sample app on `127.0.0.1` in Docker Compose, and the Docker port trap |
| 9 | [Cloudflare Tunnel, the outbound phone line](docs/09-cloudflare-tunnel.md) | Publish `app.example.com` with no public inbound ports |
| 10 | [Cloudflare Access, the bouncer](docs/10-cloudflare-access.md) | Identity check created before a private hostname is published |
| 11 | [Close the public doors](docs/11-close-the-public-doors.md) | Provider and host firewalls, IPv4 and IPv6, proven from outside |
| 12 | [Backups that you have tested](docs/12-tested-backups.md) | The 3-2-1 rule, one backup outside the server, one timed restore |
| 13 | [Daily care](docs/13-daily-care.md) | Daily, weekly, and monthly jobs on one calendar |
| 14 | [When you lock yourself out](docs/14-lockout-recovery.md) | Recovery ladder, easiest rung first |
| 15 | [Optional: Coolify](docs/15-optional-coolify.md) | A dashboard for many apps, kept private, never public |
| 16 | [Appendix: Headscale](docs/16-appendix-headscale.md) | Your own Tailscale control server, and why not to start here |
| 17 | [Glossary and checklists](docs/17-glossary-and-checklists.md) | Every term in one line, printable checklists |

## Quick Start

You need a laptop on Windows, macOS, or Linux, a phone, and about an afternoon for chapters 1 to 11. Go slowly. Speed is how people lock themselves out.

1. **Read chapters 1 and 2.** Decide which door each app needs: only you, named people, or the public. Write it down.
2. **Prepare accounts and keys in chapter 3.** Turn on multi-factor authentication everywhere, store recovery codes offline, and create your SSH key pair. The private key stays on your laptop. Only the public key goes to the server.
3. **Create the server in chapter 4, then harden it in chapter 5.** Keep a second terminal logged in while you change login settings, and prove a fresh key login works before you close password login.
4. **Build the corridor in chapters 6 and 7.** Install Tailscale, prove SSH over the private address, then replace the allow-all policy with the one-way policy in [`examples/tailscale-policy.hujson`](examples/tailscale-policy.hujson), with your own placeholders filled in.
5. **Run one small app in chapter 8.** Start from [`examples/docker-compose.yml`](examples/docker-compose.yml). It binds to `127.0.0.1:3000` only, runs as a non-root user, restarts after a reboot, and keeps its data in a named volume.
6. **For a private tool, do chapter 10 before chapter 9.** Create the Access application and Allow policy first. Then publish the hostname through the tunnel in chapter 9. The locally managed tunnel example is [`examples/cloudflared-config.yml`](examples/cloudflared-config.yml), placeholders only. Chapter 9 teaches the dashboard route. That file is reference only, for readers who later choose the locally managed route from the official documentation.
7. **Close the public doors in chapter 11 and test from outside.** Public SSH and public app ports must fail. Tailscale, the tunnel, and outbound updates must still work.
8. **Finish with chapters 12 to 14.** One backup outside the server, one timed restore, the care calendar, and the lockout ladder printed or saved where you can find it stressed.
9. **Run the checker on the server** and read every WARN and FAIL line. Each line names the chapter that explains it. Get the guide folder onto the server by the chapter 13 steps first, then run this inside that folder:

```bash
bash scripts/check-server.sh
echo "exit code: $?"
```

Each line starts with PASS, WARN, FAIL, or SKIP. PASS means that check looked right. WARN means look at this. FAIL means fix this. SKIP means the checker could not look, usually because a tool is missing or a check needs admin rights. SKIP does not mean the check passed. It is honest, not good news, and the line says how to check it yourself.

Exit code 0 means no FAIL and no WARN. Exit code 1 means at least one WARN. Exit code 2 means at least one FAIL.

## Standard Procedure

How to use this guide day to day, after setup day:

1. **One change at a time, with a test login open.** Any step that could lock you out gets a second terminal already logged in, and a fresh login test before you close the old one.
2. **Private before public, always.** A new private tool gets its Access policy before its hostname is published. A new admin tool stays behind Tailscale or Access, never on the public internet.
3. **Apps bind inside.** Every app port behind the tunnel is published as `127.0.0.1:PORT:PORT`, never as a bare `PORT:PORT`. After any Docker change, check what is actually listening.
4. **Run the checker after every change, and monthly.** It takes seconds, changes nothing, and catches drift: a firewall switched off, a container publishing on every address, a reboot waiting.
5. **Back up before big changes, restore on a schedule.** The monthly drill in chapter 13 is part of the system, not homework.
6. **Keep secrets out of files you share.** Tunnel tokens, private keys, and passwords never go in a repo, a screenshot, a ticket, or a chat. If a token leaks, rotate it at once and disconnect the old connector, as chapter 9 describes.

## Checker

[`scripts/check-server.sh`](scripts/check-server.sh) is a read-only checker for a server set up by this guide. Run it on the server, after setup, after a change, or once a month. Chapter 13 gives the exact steps to copy it onto the server. Do not run it on your laptop and read the result as a report on your server.

```bash
bash scripts/check-server.sh
```

It reports listening ports and bind addresses, host firewall state, SSH password and root login settings, Tailscale connection state, the cloudflared service state, automatic security updates, pending reboots, disk space, failed services, and Docker published ports. Every line starts with PASS, WARN, FAIL, or SKIP, then one plain sentence and the chapter that explains it. For SSH settings, the authoritative check is `sudo sshd -T` on the server, as chapter 5 shows. The checker reading config files is a second opinion, not the final word.

Its safety promise has four parts. It only reads, so it cannot lock you out. It never asks for sudo, and where a check needs admin rights it says SKIP and prints the command you can run yourself. It never prints secrets, tokens, private keys, config contents, or your device list. It always finishes, because a missing tool is a SKIP line, not a crash.

Honest limits, stated in the output too: it cannot prove public reachability, because it cannot see your provider firewall and makes no connections from outside. It cannot prove Tailscale isolation, because that policy lives in the Tailscale admin console. It does not test Cloudflare Access, judge your app, or check backups. The chapters pair it with human tests for each of those.

## Website

[`website/index.html`](website/index.html) is the picture-first front door to this guide in one file: the house picture, the three-doors picker, the tunnel and bouncer pictures, the port map, and a card for each chapter. It holds about thirteen hundred visible words against the full guide, and every card links into the chapters here, which stay the source of truth.

The public home is [https://secure-vps-guide.pages.dev/](https://secure-vps-guide.pages.dev/) on Cloudflare Pages. It serves the exact merged `website/index.html` bytes, so this repository stays the source of truth and corrections land here first. You can also open the file in a browser to review it locally.

## Test It on a Fresh Server

The guide has not yet been run end to end on a fresh server. The checker tests pass in continuous integration, and the example config files parse, but a real Ubuntu 24.04 VPS is the only place that can prove the chapter steps in order.

[`scripts/fresh-server-test.sh`](scripts/fresh-server-test.sh) is a read-only draft for that run, clearly labelled unrun on a real server. Copy it to a throwaway Ubuntu 24.04 VPS that you can delete afterwards, read it once, then run it before the guide setup and again after:

```bash
bash scripts/fresh-server-test.sh
```

It prints PASS, FAIL, WARN, and SKIP lines that mirror the chapters, then a summary. It does not harden the server, install anything, change any setting, or ask for a password. Two optional steps are marked OPTIONAL in the file and default to off. Leave both off unless you have read the marked block and the server is truly throwaway. A SKIP line is not a pass. Each SKIP names the human check that still proves that part, such as a real test login or a restore of one backed-up file.

## Examples

Three example configs live in [`examples/`](examples/README.md), with a README that explains each one, what to replace, and what never to commit:

| File | Chapter | What it shows |
|---|---|---|
| [`examples/tailscale-policy.hujson`](examples/tailscale-policy.hujson) | 7 | One-way grants policy with `tag:server`, placeholders, and policy tests |
| [`examples/docker-compose.yml`](examples/docker-compose.yml) | 8 | Hello app on `127.0.0.1:3000`, non-root, restart policy, named volume |
| [`examples/cloudflared-config.yml`](examples/cloudflared-config.yml) | 9 | Locally managed tunnel ingress, `app.example.com` to `http://127.0.0.1:3000`, catch-all 404 |

Every value in these files is a placeholder. Replace `example.com`, `you@example.com`, and the tunnel identifiers with your own, and keep real credentials files and tokens out of version control. The [`.gitignore`](.gitignore) already ignores the usual secret shapes.

## What It Will Not Do

- It will not buy a server, a domain, or any paid plan for you. It shows how to choose and what to check. You pay with your own account.
- It will not harden your server with a script. You make each change, with a reason and a test, so you can undo it.
- It will not make a weak app strong, patch your code, or watch your server for you. Care stays yours, on the calendar in chapter 13.
- It will not hide illegal activity, evade provider rules, or bypass service terms. Free tiers have limits and terms, the chapters name them with dates, and you must follow them.
- It will not teach scaling, Kubernetes, email hosting, or game and calling servers. Those are different jobs with different tools.

## Configuration and Privacy

There is nothing to configure in this repository and no data to handle. The guide is text, the examples are placeholders, and the checker reads local state and prints a report. It makes no network connections of its own, stores nothing, and sends nothing anywhere. There is no telemetry and no update check.

Your server is a different matter, and the guide treats it plainly. Tailscale and Cloudflare are companies whose services you choose to use, with accounts you control. The chapters explain what each service can and cannot see in plain words, keep your app data on your server, and show the self-hosted alternative in chapter 16 with its real costs. Keep tunnel tokens and private keys secret, keep recovery codes offline, and never commit a real config file with credentials in it.

## Repository Map

| Path | What it holds |
|---|---|
| [`README.md`](README.md) | This file: pitch, chapters, quick start, honest limits |
| [`LICENSE`](LICENSE) | MIT licence text |
| [`docs/`](docs/) | The seventeen chapters, plus original diagrams in `docs/images/` |
| [`examples/`](examples/README.md) | Three placeholder configs, explained |
| [`scripts/check-server.sh`](scripts/check-server.sh) | The read-only checker |
| [`scripts/fresh-server-test.sh`](scripts/fresh-server-test.sh) | Read-only fresh-server test draft, unrun on a real server |
| [`website/`](website/README.md) | Picture-first website source, live on Cloudflare Pages |
| [`tests/test-check-server.sh`](tests/test-check-server.sh) | Checker tests with stub tools and fixture configs |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | How to propose a fix or a chapter change |
| [`SECURITY.md`](SECURITY.md) | How to report a security problem in the guide or checker |
| [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) | Short conduct rules for issues and pull requests |
| [`CHANGELOG.md`](CHANGELOG.md) | Release history |

## Development Commands

The guide is Markdown plus one bash script, so development is mostly editorial discipline and shell tests:

```bash
# run the checker tests (plain bash, no framework)
bash tests/test-check-server.sh

# lint the shell scripts
shellcheck scripts/check-server.sh tests/test-check-server.sh

# writing scan: no em dash or en dash characters in the shipping text
LC_ALL=C.UTF-8 grep -rnP '\x{2014}|\x{2013}' README.md docs examples scripts tests *.md || echo "dash scan clean"
```

Rules for changing the guide itself:

- Commands are checked against official Tailscale, Cloudflare, Ubuntu, and Docker documentation where those pages could be read, and labelled as reported where they could not. A fresh-server run is still owed before any stronger claim. Every price carries a checked date and a link to the official page.
- A fact that rests on secondary reporting is labelled as reported, never printed as proven. If it cannot be verified, it is cut or clearly marked.
- Access order never changes: for a private tool, the bouncer is created before the road opens, in every chapter and example.
- Examples stay placeholders only. No real tokens, keys, addresses, hostnames, or account details, in files or in history.
- Plain language wins: short sentences, everyday words, jargon explained in one line, one action per numbered step, warnings before the risky step.

## Roadmap

| Item | State |
|---|---|
| Seventeen chapters, examples, checker, and tests | Done in v0.1.0 |
| Picture-first website source in this repo | Done in v0.2.0, live on Cloudflare Pages |
| Fresh-server test run of the full main path, gaps named | Next, before any stronger claim |
| Recheck Tailscale facts on official pages | Next, official pages refused reads on 21 and 22 December 2026 |
| Recheck Coolify and Headscale facts on official pages | Done 22 December 2026, dated in the chapters |
| Move the main path to a newer Ubuntu LTS when every tool supports it | Planned, evidence first |
| Public guide website | Live at https://secure-vps-guide.pages.dev/ |
| More sample apps beyond the hello app | As needed, beginner size only |

Roadmap items are intentions, not promises. The status table at the top of this file is the source of truth for what works today.

## Contributing

Contributions are welcome, especially corrections from people who followed a chapter and hit a snag. A snag you hit is evidence the chapter can be clearer.

1. Open an issue first for a chapter change, and say which chapter, what you did, and what happened. For a typo or a broken link, a pull request alone is fine.
2. Keep examples generic: placeholder domains, placeholder names, no real addresses or tokens, and no reference to any other project.
3. Check commands against the official documentation and date any price or limit you touch.
4. Run the checker tests and shellcheck before pushing. Both must pass.
5. Use small commits with conventional-commit messages, on a feature branch, merged by pull request.

Full detail is in [`CONTRIBUTING.md`](CONTRIBUTING.md). Security problems go through [`SECURITY.md`](SECURITY.md), never a public issue with exploit detail.

## Sources and Honest Limits

The guide rests on official documentation first: Tailscale, Cloudflare Tunnel and Access, Ubuntu Server, and Docker. Key starting points are the [Cloudflare Tunnel documentation](https://developers.cloudflare.com/tunnel/), the [Cloudflare Access documentation](https://developers.cloudflare.com/cloudflare-one/access-controls/), the [Docker port publishing page](https://docs.docker.com/engine/network/port-publishing/), and the [Ubuntu automatic updates page](https://ubuntu.com/server/docs/how-to/software/automatic-updates/). Chapters link the exact page behind each claim and date it.

Honest limits at this release, named plainly:

- Prices and free plan limits move fast. Chapter 1 dates every price, shows the catch beside headline figures such as IPv6-only or half-gigabyte plans, and tells you to confirm on the provider page before buying. Tax treatment differs by country, so no final bill is promised.
- Some Tailscale and Coolify details, such as exact console labels, key expiry defaults, and supported Ubuntu versions, were checked against secondary reporting of the official documentation at this release. Chapters label those facts as reported and tell you what to confirm on the official page or in your own account. The safety advice holds either way: replace allow-all, keep the dashboard private, and test before you trust.
- Dashboard labels change. Steps are described in words, not screenshots, and a label that has moved is a bug worth reporting.
- The checker is proven by tests with stub tools and fixture configs, and by runs on ordinary machines. It has not yet been proven on every provider and every Ubuntu variant, which is why SKIP lines exist and human test logins stay in the chapters.
- Cloudflare free plan terms restrict serving video and a disproportionate share of large files through its content delivery service. A normal website or web app is the intended use. A video library or download mirror is not a safe free plan use, large files belong in object storage, and you should read the current terms before relying on the free plan. This guide is not legal advice.
- Nothing here has been tested on your server, with your provider, in your country. The tests in each chapter are how you prove it on yours.

## Licence

This guide is released under the MIT Licence. In plain English: you may use, copy, modify, merge, publish, distribute, sublicense, and sell copies of it, provided the copyright and permission notices are kept. It comes with no warranty of any kind. The full text is in the [`LICENSE`](LICENSE) file at the root of this repository.

The MIT Licence covers this guide, its examples, and its checker script. It does not cover Tailscale, Cloudflare, Ubuntu, Docker, Coolify, or Headscale, which keep their own licences and terms. Following the guide does not transfer any rights in your server or your apps.

## Maintainer Note

Maintained by Peter Archibong (ArchibongHQ). Corrections from real follow-through help the next beginner a lot: if a step confused you, a label moved, or a price changed, open an issue with the chapter and the date you checked. The guide gets better when beginners report where it failed them, and every fix lands with its evidence and its date.
