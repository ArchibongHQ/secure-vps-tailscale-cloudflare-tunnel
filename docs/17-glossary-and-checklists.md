# Chapter 17: Glossary and checklists

![A calendar page with daily, weekly, and monthly jobs marked in different colours. The checklists in this chapter turn that calendar into boxes you can tick on paper.](images/14-care-calendar.svg)

*The checklists turn the care calendar into boxes you can tick.*

## The plain idea

This chapter is the one to print: every term in one line, then checklists for setup day, closing the public doors, and the monthly drill. Keep it with your server notes. Paper does not need a login.

## Glossary

- **Access policy:** the list of named people allowed through Cloudflare Access to a private hostname.
- **Admin user:** your named account on the server, used for daily work, with sudo for administrator tasks.
- **Allow-all policy:** the starting Tailscale policy where every device reaches every other device.
- **Backup:** a copy of your data stored somewhere the original disaster cannot reach.
- **Cloudflare Access:** the bouncer that checks identity before a visitor reaches a private app.
- **Cloudflare Tunnel:** the outbound connection your server opens to Cloudflare, so visitors arrive without open inbound ports.
- **cloudflared:** the small program on your server that keeps the tunnel connection open.
- **Config:** short for configuration, a settings file a program reads.
- **Console:** the screen and keyboard for your server inside your provider account, used when SSH fails.
- **Container:** a packaged app in its own fenced space, managed by Docker.
- **Control server:** the phone book that tells Tailscale devices about each other and shares policy.
- **DERP relay:** a helper that passes encrypted Tailscale traffic when devices cannot connect directly.
- **DNS:** the phone book that turns names like `app.example.com` into network addresses.
- **Docker:** the program that runs containers on your server.
- **Docker Compose:** the tool that starts your containers from one written file describing them.
- **Door 1, 2, and 3:** only you, named people in a browser, and the public.
- **Editor:** a program for changing a text file, such as `nano` in a terminal.
- **Environment variable:** a named value handed to a program when it starts, such as a storage address. Exported values last only while that terminal stays open.
- **Fingerprint:** a short identity code for a key, used to check you have the right one.
- **Firewall:** the guard that decides which network connections may pass, and which are refused.
- **Grants policy:** the current Tailscale policy style naming source, destination, and allowed access.
- **Headscale:** the open source program for running your own Tailscale control server.
- **Grant:** one allowed path in a Tailscale policy, naming source, destination, and ports.
- **Hostname:** a name like `app.example.com` that people type to reach a service.
- **HTTPS:** encrypted web traffic, shown by the padlock in a browser.
- **Image:** the packaged app Docker downloads and runs as a container.
- **Inbound:** connections started from outside, knocking on your server.
- **IP address:** the numeric address of a machine on a network, in IPv4 or IPv6 form.
- **Key expiry:** when a device key stops working and the device drops off the network.
- **Listening:** a program waiting for connections on an address and port.
- **Loopback:** the address `127.0.0.1`, meaning this machine only.
- **Localhost:** the server itself, usually `127.0.0.1`, reachable only from inside.
- **Lockout:** being unable to log in to your own server.
- **MagicDNS:** Tailscale device names, so you connect by name, not address.
- **Multi-factor authentication:** an extra code after your password, so a stolen password is not enough.
- **Nameserver:** a signpost that tells the internet which company holds your DNS phone book.
- **Outbound:** connections your server starts, such as calling Cloudflare or fetching updates.
- **Package repository:** a trusted shelf of programs your system can install and update from.
- **Passphrase:** a password that protects a private key file on your laptop.
- **Placeholder:** a stand-in value in an example, such as `example.com`, that you replace with your own.
- **Policy:** the written rules that decide which device may reach which other device, and on which ports.
- **Port:** a numbered door on a machine where one service listens, such as port 22 for SSH.
- **Private key:** the secret half of a key pair, which stays on your laptop and is never shared.
- **Provider firewall:** the firewall in your provider account, sitting outside the server itself.
- **Public key:** the shareable half of a key pair, placed on the server so it can recognise you.
- **Published port:** a Docker setting making a container port reachable from the host, which can bypass the host firewall.
- **Recovery codes:** one-time offline codes for account access when your phone is lost.
- **Restore drill:** practising a timed restore onto a throwaway server.
- **Reverse proxy:** a program that receives web visits and passes each one to the right app.
- **Root:** the all-powerful user on a Linux server, able to change or delete anything.
- **Service:** a program the system starts for you at boot and restarts if it crashes.
- **Snapshot:** a provider disk copy for quick rollback, not a backup by itself.
- **SSH:** the encrypted way you log in to a server terminal from your laptop.
- **SSH key pair:** your private key and the matching public key on the server.
- **sudo:** the command that runs one action with full administrator power, after proving you may.
- **Tag:** a role name for a server in Tailscale, such as `tag:server`, so policy follows the role.
- **Tailnet:** your private Tailscale network, made of your own devices and servers.
- **Tailscale:** the private corridor between your own devices, with its own names and access policy.
- **Tailscale SSH:** a separate SSH feature with its own policy section, unlike ordinary SSH over Tailscale.
- **Throwaway server:** a temporary server you can delete, used for tests and drills.
- **Terminal:** the window where you type commands.
- **Token:** a secret string proving a machine may run something, treated like a password.
- **Ubuntu LTS:** the long support version of Ubuntu. The main path in this guide is 24.04 LTS, not yet proven end to end on a fresh server.
- **Unattended upgrades:** Ubuntu automatic security updates, running daily for allowed sources.
- **VPS:** a virtual private server, your rented slice of a machine in a data centre.
- **Volume:** storage Docker manages outside the container box, so data survives the container.
- **Webhook:** a message another service sends your server when something happens.
- **WireGuard:** the encrypted protocol that carries traffic between your Tailscale devices.

## Checklist 1: Setup day

Tick each box only after its check passes.

- [ ] Door chosen for every app, written down, with names beside every Door 2 app.
- [ ] Accounts created, multi-factor authentication on, recovery codes offline.
- [ ] Domain added to Cloudflare and shown as active, if any app is Door 2 or Door 3.
- [ ] SSH key pair created, private key backed up encrypted offline, public key added at VPS creation.
- [ ] Provider console login proven, with the user and password recorded, before anything could break.
- [ ] Server updated, admin user `youruser` created, sudo checked.
- [ ] Password and direct root SSH login off, key login proven fresh, `sudo sshd -T` gate matching all four lines.
- [ ] Automatic security updates on, with a reboot window you chose on purpose in the `52` local file.
- [ ] Tailscale on server and devices, reached by MagicDNS name with `ssh -i ~/.ssh/my-server youruser@my-server`.
- [ ] One-way policy checked: saved tests pass in both directions, server cannot start connections back.
- [ ] Sample app running on `127.0.0.1` only, and back after a reboot test.
- [ ] Cloudflare Access created before any private hostname was published. One app, one hostname.
- [ ] Tunnel route published for the public sample only, public app answers with Tailscale off on your laptop.
- [ ] Backup outside the VPS, restore drill timed and dated.
- [ ] Notes complete: names, addresses, recovery code location, changes.

This list is setup day only. Closing the public doors is Checklist 2 below. Do not treat this list as the whole job.

## Checklist 2: Closing the public doors

Use this in chapter 11, and after any port, Docker, or dashboard change.

- [ ] Provider firewall blocks unsolicited public inbound traffic on IPv4 and IPv6.
- [ ] Host firewall blocks unsolicited public inbound traffic, with outbound kept open.
- [ ] Temporary setup rules removed, including your home address rule.
- [ ] Listening ports listed and read line by line.
- [ ] No Docker port on all interfaces unless chosen in writing.
- [ ] Public SSH attempt from outside fails, with Tailscale off.
- [ ] Public app port attempt from outside fails, while the tunnel address still answers.
- [ ] Dashboard and admin tool ports refuse connection from outside.
- [ ] Tailscale login works, server cannot connect back.
- [ ] Outbound updates still work, proven by a package list refresh.
- [ ] Private hostname refuses a visitor who is not on the Access list.
- [ ] Checker run, every line read, fixes dealt with or noted.

## Checklist 3: The monthly drill

Once a month, on a calendar you actually read.

- [ ] Fresh Tailscale login proven.
- [ ] Open the provider console and confirm you can still get in.
- [ ] Disk space checked, old logs and images checked. Let log rotation handle logs. Never delete files you cannot name.
- [ ] Updates and pending reboot checked, rebooted in your window.
- [ ] Confirm the app, Tailscale, and cloudflared all came back after that reboot.
- [ ] Failed logins and Access refusals reviewed for patterns.
- [ ] Key expiry dates checked and renewed in time.
- [ ] Fresh outside backup restored to a throwaway server, timed.
- [ ] Delete the throwaway server, and write the drill date and time taken in your notes.
- [ ] Review who is on each Access list, and remove anyone who no longer needs entry.
- [ ] Tokens and keys reviewed, leaks rotated, lost devices removed.
- [ ] Incident lessons turned into checklist lines.

## Sources and honesty note

This guide was prepared from official documentation and dated secondary reports, checked on 21 December 2026, with provider prices, Coolify, Headscale, and Cloudflare free plan facts rechecked on 22 December 2026. Tailscale facts remain reported, because official Tailscale pages refused direct reads on both days. Official pages read that day include Cloudflare documentation on tunnels, tunnel tokens, account limits, upload limits, and terms wording; Docker documentation on port publishing; Ubuntu documentation on automatic updates and support dates; and Headscale requirements, upgrade, and release pages. The exact links and checked dates sit in the chapters that use them.

Two limits are stated plainly, so you can judge the guide fairly. First, some official pages could not be read directly while the guide was prepared. Tailscale pages refused direct reads. The Coolify documentation page was blocked in that session. Facts resting on secondary reports are labelled secondary or reported in the chapters. That includes the Tailscale install shape, policy syntax, and console steps in chapters 6 and 7, and most of chapters 15 and 16. Check those pages yourself on the day you act. Dashboard labels, prices, and free plan limits move.

Second, no fresh server was bought for this guide. Its commands were not proven end to end on a fresh Ubuntu 24.04 server during preparation. Local checks covered script syntax and checker logic with fake output. They did not prove a dashboard label. They did not prove a firewall result. They did not prove a reboot result on real hardware.

Steps that remain unproven on a fresh server include account creation, first login and hardening, and the Tailscale policy replacement. They also include Docker and the sample app, tunnel and Access setup with a real account, and closing the firewalls. They also include the restore drill, the full recovery ladder, and the whole Coolify chapter.

That is why the guide keeps telling you to test in a second terminal. Practise the console while calm. Try risky chapters on a throwaway server first. Your careful test, on your server, with your notes, is part of the method.

Prices and plan limits, where the guide gives them, carry a checked date for the same reason. Confirm them on the provider page before you pay. Free tiers have limits and terms, and following them is your responsibility.

## Undo it

There is nothing to uninstall in this chapter. If a checklist line stops matching your setup, cross it out on paper and write the true line beside it, with the date. A checklist that lies is worse than no checklist, because you will trust it on a bad day.

That is the end of the guide. You have a server with no public inbound doors, a private corridor only your devices can use, a road for visitors that you control, and a ladder for the day something breaks. Keep the monthly drill, keep your notes honest, and the server will mostly look after itself.
