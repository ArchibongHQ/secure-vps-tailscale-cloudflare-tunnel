# Chapter 16: Appendix, Headscale and running your own control server

![A green arrow runs from a laptop to a server through a private corridor. A red blocked arrow shows the server cannot start connections back to the laptop. Headscale changes who runs the corridor phone book. It does not change the corridor itself.](images/06-one-way-corridor.svg)

*Headscale changes who runs the phone book. It does not change the corridor.*

## The plain idea

Tailscale has two parts, and it helps to separate them. The first part is the corridor itself: your devices talk to each other over encrypted connections, using a protocol called WireGuard. Encrypted means scrambled so that only the intended device can read the traffic. The second part is the control server, which is like a phone book and a reception desk. It tells your devices about each other, hands out their private addresses, shares their public keys, and distributes your access policy. A public key is the shareable half of a key pair. Devices use it to recognise each other, while the private half stays on each device.

In the main path of this guide, Tailscale runs that control server for you. Headscale is an open source program that lets you run the control server yourself. Open source means the code is public and free to use and inspect. Your devices still run the official Tailscale apps. They simply report to your control server instead of the hosted one, and traffic still flows device to device.

This appendix is concept only. It prints no install commands, on purpose. The scope, web interface, relay default, requirements, and backup facts below now come from official Headscale pages read on 21 and 22 December 2026. The feature gaps and the latest release wording still rest on secondary reports, because the official features page text read on 22 December 2026 did not show its tick marks, and no Headscale install was tested while this guide was prepared.

## Why we do this

Why would anyone run their own control server? One common reason is holding your own device list. With Headscale, the record of your devices, users, addresses, and policy sits on a server you control, instead of in a company's account. Some people value that enough to do the extra work. Others want to avoid per-user pricing as a team grows, or to learn how the pieces fit together.

Why should a beginner skip it? Because the hosted control server is the part of this setup that quietly works while you sleep. Running your own means you become the person who patches it, backs it up, renews its certificate, and fixes it at midnight when your devices can no longer find each other. A certificate here is the digital proof that lets devices trust the HTTPS connection to your control server. HTTPS is the encrypted form of web traffic. Every hour spent nursing the phone book is an hour not spent on the apps you bought the server for.

There is also a shape problem. The whole design of this guide closes public inbound ports. A control server, by its nature, must be reachable by your devices from wherever they are, including networks you do not control. That pulls a public HTTPS endpoint back into a design that worked hard to remove public endpoints. It can sit on a separate small server, so your app server stays closed. But then you own and pay for two servers, and you patch both.

## What Headscale needs, from official pages

The official Headscale requirements page, read on 21 December 2026, says Headscale needs a server with a public IP address. Public IPv4 and IPv6 together are recommended. An IP address is the numeric address of a machine on a network.

The ports, one by one:

- **Port 443, public.** Headscale is served through HTTPS on this port. Why: your devices must reach the control server from wherever they are.
- **Port 80, public only in one case.** It is exposed publicly only when the built-in Let's Encrypt client with the HTTP-01 challenge is used to get its certificate. Let's Encrypt is a free service that issues those certificates. HTTP-01 is one way it checks you control the name.
- **UDP port 3478, only if you enable the relay.** It is needed only when the embedded DERP relay server is enabled. A relay is a helper that passes encrypted traffic when two devices cannot connect directly.
- **Port 9090, never public.** This is the metrics and debug port. Metrics are numbers about how the program is running. It must not be exposed publicly.

The same page gives the standard layout. Headscale runs as a dedicated local user. Its configuration file, a settings file, lives at `/etc/headscale/config.yaml`. Its database is SQLite, a small database stored in one file. Its data directory is `/var/lib/headscale`. Source: https://headscale.net/stable/setup/requirements/ (read on 21 December 2026).

Backup is not optional, because the state is the product. The official upgrade page, read on 21 December 2026, gives this order. Read the release announcement. Stop Headscale. Create a backup. Update by the same install method. Compare configuration. Start again. Upgrades should move one stable minor version at a time, without skipping. For a standard installation, the backup must cover the configuration file `/etc/headscale/config.yaml` and the data directory `/var/lib/headscale`, which holds the SQLite database at `/var/lib/headscale/db.sqlite`. Lose those, and your devices lose their phone book. Source: https://headscale.net/stable/setup/upgrade/ (read on 21 December 2026).

One version fact, carefully labelled. The official release page for v0.29.8 was read on 21 December 2026. It states a minimum supported Tailscale client version of v1.80.0. Secondary reports, checked again on 22 December 2026, describe v0.29.8, released on 26 November 2026, as the latest stable release that month. That latest wording is secondary. Check the official releases page yourself before relying on it: https://github.com/juanfont/headscale/releases/tag/v0.29.8 (read on 21 December 2026).

## The tradeoffs, with secondary facts labelled

Official Headscale pages read on 22 December 2026 say Headscale implements a narrow scope, a single Tailscale network, suitable for personal use or a small open-source organisation. The official stable web interface page says Headscale does not provide a built-in web interface, and community interfaces are not maintained by the authors. The official stable DERP page says the embedded relay server is disabled by default, Tailscale relay servers are included by default, and removing them with `urls: []` creates a single point of failure. The official stable features page lists MagicDNS, tags, subnet routers, exit nodes, ACLs, grants, Tailscale SSH, and policy tests as supported.

Reports say the gaps against the hosted service include no Funnel, the hosted feature that publishes a device to the public internet, and no network flow logs. That gap wording is reported, because the official features page text read on 22 December 2026 listed those items with issue links but did not show whether they were ticked. Treat reported facts as leads to check, not as proven.

Notice what those reports mean for a beginner even if every detail shifts. One network, command line administration, and a feature list you must recheck each release are fine for a hobbyist who enjoys this work. They are a tax on a first-time server owner whose real goal is one app running safely. The hosted path in chapters 6 and 7 gives you a web console, a policy editor with tests, and a company whose job is keeping the phone book awake.

The honest case for Headscale, stated fairly: if holding your own device list matters more to you than simplicity, if your team outgrows hosted pricing, or if you simply want to learn, Headscale is a real option. It is a later project, after the main path works and your backups and recovery ladder are proven. It is not a first-week project.

## Do it

There are no install steps in this appendix. Instead, do the decision properly, in writing, in your server notes.

1. **Name your reason in one sentence.** Example: "I want the device list on my own server." Why: if the sentence is really "it sounds more advanced", that is not a reason that survives a midnight outage.
2. **Accept the public endpoint in writing.** Write where Headscale would live, ideally a separate small server, and which ports would be public: 443, plus 80 only if you use the built-in certificate route, plus 3478 only if you enable the embedded relay. Write that 9090 stays private. Why: this is the design cost, and it should be chosen, not discovered.
3. **Write the backup and upgrade duty into your calendar.** Backup of the configuration file and data directory, stored outside that server, with a restore test. Upgrades one stable minor version at a time. Why: an untested backup of the phone book is the same trap as chapter 12, with higher stakes, because every device depends on it.
4. **Check the current official feature list yourself.** Read the official documentation on the day you decide, and compare it against what you actually use, including policy, MagicDNS names, tags, and any publishing feature. Why: secondary reports age quickly, and one reported gap already had newer documentation moving the other way while this guide was prepared.
5. **Trial it away from your real setup.** If you still want it, run it on a throwaway server with throwaway devices first, and prove joining, policy, backup, restore, and upgrade there. Why: your working corridor is not the place to experiment. Keep the hosted path running until the trial has earned the switch.

## Check it worked

For most readers, success in this chapter is a written decision to stay on the hosted control server, with the reason recorded. That is the guide working as intended. For readers who trial Headscale, success means the throwaway trial proved five things: a device can join, your one-way policy from chapter 7 still holds, the server cannot start connections to your laptop, a backup restores onto a fresh machine, and an upgrade following the official steps keeps devices connected.

## If it fails

**Your devices cannot find each other after a Headscale problem.** This is the failure the appendix warns about: the corridor is fine, but the phone book is down, so nothing new can be arranged. Existing connections may carry on for a while, which can hide the problem until a device restarts. This is why the control server needs its own backup, monitoring, and recovery plan, separate from your app server.

**The certificate expires and clients refuse to connect.** HTTPS trust has a clock on it. If renewal fails quietly, the failure arrives as every device being unable to check in. Put expiry on your monthly checklist from chapter 17, and test renewal before it is urgent.

**You discover a feature you rely on is missing or different.** Go back to the official feature list and your written reason. If the gap matters, staying hosted is not a defeat. It is the trade working out the other way, with evidence instead of hope.

## Undo it

If you only read this appendix, there is nothing to undo, and your hosted setup is untouched. If you trialled Headscale on a throwaway server, delete that server and remove the trial devices from your notes. If you ever move your real devices to Headscale and later move back, plan it as a migration, not a switch you flip: each device must be pointed at the new control server and signed in again, your policy must be recreated and tested, and the one-way rule from chapter 7 must be proven again before you trust it.

Next: [chapter 17, the glossary and checklists](17-glossary-and-checklists.md). It collects every term in one line, and the three printable lists that keep the whole setup healthy.
