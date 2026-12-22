# Chapter 4: Create the VPS

![Two server drawings sit side by side. On the left, a new server has several public doors open, including SSH and web ports, and arrows from the street point at them. On the right, the same server has no public inbound doors open. A private corridor from a laptop and an outbound phone line to Cloudflare are the only paths shown. A small note says the right side is the goal by chapter 11, not the state on creation day.](images/04-port-map-before-after.svg)

*Left is day one. Right is the goal by chapter 11.*

## The plain idea

Creating the VPS means renting the small house and choosing its starting shape: system, size, region, name, and first login lock. A region is where the provider runs your server. The operating system is the base software that runs programs. This guide uses Ubuntu 24.04 LTS. Ubuntu is a popular Linux system. LTS means long term support, with security fixes for years.

Ubuntu 24.04 LTS was released in April 2024. Official material checked on 21 December 2026 listed standard support ending in May 2029. One official list gave June 2029, so plan around May. Ubuntu 26.04 LTS was released in April 2026, with standard support listed to May 2031. Docker Engine officially supports both, based on the official Docker page checked that day. Docker runs the sample app in chapter 8.

Why start with 24.04 LTS? The optional dashboard in chapter 15 is the reason. Its official install page, read on 22 December 2026, lists Debian and Ubuntu and says Ubuntu non-LTS should use the manual install, but it publishes no per version list and does not name Ubuntu 26.04. Some testers report 26.04 worked. A test is not official support. If you skip that dashboard and test Tailscale and cloudflared first, 26.04 may suit you. For a first server, choose fewer surprises.

The picture shows the goal, not day one. A new server has a public address, and strangers can knock. So this chapter adds your SSH key at creation, checks the recovery console, and limits the temporary firewall to your current address. A firewall is a guard for network traffic. A recovery console is the provider page that shows the server screen when login fails. Check that spare path before you change locks.

## Why we do this

Why add the SSH key at creation? Your first login should use the chapter 3 key. SSH is the secure login from your laptop. The public key is the lock on the server. The private key stays on your laptop. Root is the all-powerful admin account. A guessable root password is a weak front door, so chapter 5 disables password login.

Why name the server `my-server`? A clear name helps in provider pages, Tailscale lists, backup notes, and bills. A name like `test2` tells you nothing in six months.

> **Fixed names in this guide.** This guide uses two fixed names so commands can be copied exactly. The server is called `my-server`. The admin user is called `youruser`. Keep both names exactly as written for your first server. They are real names to create, not placeholders to replace. You can choose your own names on your second server. The only values you replace are marked as placeholders, such as the example address `203.0.113.10`.

Why check the console now? Chapter 5 changes login rules and chapter 11 closes public doors. If a rule is wrong, the console may be your way back.

Why limit the temporary firewall to your current address? You need SSH for chapter 5, before Tailscale is ready. Opening SSH to everyone invites constant guessing. Your public address is what your network shows to the internet. It can change. That is fine. The rule is temporary, and chapter 11 removes the need for it.

Warning: do not open all ports to all addresses to make setup easier. That lets every stranger try your login door.

## Do it

You need your note, public key, and provider login with multi-factor authentication ready. That means a second proof, such as a phone code, plus your password.

### Step 1: Start the order and choose the system

1. **Sign in and choose to create a server.** The button may say create, deploy, or launch. Why: you are renting one small VPS.
2. **Choose Ubuntu 24.04 LTS.** Avoid desktop images, marketplace images, and control panel images. A marketplace image is a ready-made system with extra software already installed. A control panel image adds a web dashboard for managing the server. Why: extra tools can open extra doors.
3. **Choose the region from your note.** Pick a region near you or near most visitors, where your plan is available. Why: distance adds delay, and some regions cost more or lack the plan you priced.
4. **Choose the size from your note.** Use 2 GB of memory, or 4 GB for several apps. Why: Docker, updates, and your app share memory.
5. **Confirm the address type.** Choose public IPv4 and note whether IPv6 is included. IPv4 is the older system. IPv6 is newer. Why: chapter 11 must close doors on both if both exist.

### Step 2: Add the key, name, and extras with care

1. **Add your public SSH key.** Paste the full line from `cat ~/.ssh/my-server.pub`, or choose the key if you already saved it in the provider account. Why: the server will trust your private key from the first login.
2. **Compare the key fingerprint if shown.** It should match chapter 3. A fingerprint is a short identity code. Why: the wrong key means you cannot log in.
3. **Name the server `my-server`, exactly as written.** Use the same name in your notes. Why: fixed names let you copy later commands exactly, and clear names prevent deleting or rebuilding the wrong server later.
4. **Read every extra.** Backups, snapshots, monitoring, and support may cost extra. A snapshot is a saved disk copy. Why: none replaces the tested backup in chapter 12.
5. **Read the final total.** Check currency, tax, region, address, and backup charges. Why: it must match your chapter 1 plan.

Warning: if asked for a root password, use a long unique one from your password manager. Until chapter 5, it may be a real door.

### Step 3: Create the server and record the facts

1. **Create the server.** Wait until the provider says it is running. Why: a server that is still building may not answer login attempts yet.
2. **Write down name, region, size, system, and public addresses.** Keep them in private notes. Why: chapter 5 needs the address. Chapter 11 needs to know about IPv6.
3. **Write down the creation date and the expected monthly cost.** Why: bills are easier to check when you know what you agreed to pay.
4. **Find power, rebuild, snapshot, firewall, and console controls.** Do not press rebuild or delete. Why: learn emergency controls before an emergency.

### Step 4: Prove the recovery console login

Seeing a login prompt is not enough. Prove you can log in there, while nothing is broken.

1. **Open the recovery console.** It may be called console, rescue, or VNC. VNC shows a remote screen. Why: this is your spare path.
2. **Log in on that screen.** Use the first user your provider created, such as `root` or `ubuntu`, with the password the provider set or asked you to set. If the provider set no password, follow its console instructions to set one now. Why: chapter 14 assumes this login works. Finding out it does not, during a lockout, is too late.
3. **Run `whoami`, then log out with `exit`.** Why: `whoami` proves the login worked, and logging out leaves no open session behind.
4. **Write down what worked.** Which user name, where the password is stored in your password manager, and how you opened the console, naming the page and button. Why: labels change, and a stressed reader needs the exact user, not a guess.
5. **Close the console when you are done.** Why: an open console session is powerful. Do not leave it open on a shared computer.

Warning: the console is as powerful as a keyboard at the server. Never share a console session with someone you do not fully trust.

### Step 5: Add the temporary firewall rule

Use the provider firewall if yours has one. If not, chapter 11 uses the host firewall on the server, so move through chapters 5 and 6 without delay. A provider firewall acts before traffic reaches the server.

1. **Find your current public address.** Many provider firewall pages have a button that fills in your current address, often worded like "my IP" or "use my current address". Use that button if you see it. Why: it reads the address the provider sees, which is the address the rule needs. Do not copy an address from a random search result. A wrong address locks you out, and a copied address could be someone else's.
2. **Create a firewall for `my-server`, or open the firewall already attached to it.** Why: rules must apply to this server, not sit unused in the account.
3. **Allow inbound TCP port 22 from your address only.** Use `/32` after an IPv4 address to mean that one address, for example `203.0.113.10/32` means only that one address. TCP is the delivery method SSH uses. Inbound means coming into the server. Why: one narrow path, not a public invitation.
4. **Do not open web ports yet.** Leave 80 and 443 closed. Why: the tunnel design does not need them.
5. **Check the default for both address families.** The firewall default for unsolicited inbound traffic should be deny on IPv4 and on IPv6. If your server has an IPv6 address and the IPv6 side allows traffic by default, SSH may be reachable from the whole IPv6 internet during setup. Set IPv6 to deny, or add no IPv6 allow rule and confirm the default is deny. Why: closing one family and leaving the other open is not closed.
6. **Attach the firewall to `my-server` and save the rule.** Why: an unattached firewall protects nothing.
7. **Note the rule as temporary, with date and address.** Why: chapter 11 removes it after Tailscale works.

Warning: if your address changes, SSH may stop. Update the rule or use the console. Do not allow SSH from everywhere.

## Check it worked

The provider should show `my-server` running with Ubuntu 24.04 LTS, your size and region, and a public address in your notes. Notes should include key fingerprint, monthly cost, console path, and temporary firewall rule.

Answer four questions: Which key did I add? How do I open the console, and which user and password logged in there? Which single address, with `/32`, may reach SSH? Is the IPv6 default deny, if IPv6 exists? Fix any missing answer before chapter 5.

If you lock yourself out at any point, [chapter 14](14-lockout-recovery.md) is the ladder. Print it or save it where you can find it stressed.

## If it fails

**The order page does not offer Ubuntu 24.04 LTS, your size, or your region.** Stop and compare another region or provider against your chapter 1 note. Do not accept a different system image just because it is available. A marketplace image may include extra software and open ports that this guide does not expect.

**You forgot to add the SSH key, or you pasted the wrong key.** If the server is new and holds no data, the clean fix is often to delete it and create it again with the right public key. Check billing rules first, because a deleted server may still have cost a small amount. If you keep the server, use the recovery console or provider key tools to fix access, then prove key login before chapter 5 changes any login rules.

**The firewall rule locks you out before you log in.** Check whether your public address changed, whether the rule is attached to `my-server`, and whether the rule allows TCP port 22 from your address with `/32`, for example `203.0.113.10/32` with your real address in place of the example. Use the recovery console if you need to see the server screen. Do not widen the rule to all addresses in a panic.

## Undo it

If you created the server by mistake, undo means delete, not merely power off. Many providers keep billing for a powered off server because the disk and address remain reserved. Reports and official pricing material checked on 21 December 2026 included that warning for at least one provider, so check your provider rules before you rely on power off as a saving.

Before deleting, confirm the name is `my-server`, confirm no needed data is on it, and remove or keep snapshots only if you understand their cost. Then delete the server in the provider page and check that it disappears from the server list. Also delete the temporary firewall if it is no longer attached to anything. Keep your SSH key pair on your laptop unless chapter 3 undo applies. The key can be reused for a fresh server, and deleting it too early can cause lockout elsewhere.

Next: [chapter 5, first login and hardening](05-first-login-hardening.md). You will log in with your key, update the system, make a named admin user, test in a second terminal, and only then turn off password and direct root login.
