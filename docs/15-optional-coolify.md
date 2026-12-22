# Chapter 15: Optional, the Coolify dashboard

![Cloudflare Access checking identity at a door before a visitor reaches the app behind it. In this chapter the door protects the Coolify dashboard, which can control the whole server, so the dashboard stays private and is never open to the street.](images/10-the-bouncer.svg)

## The plain idea

Coolify is a dashboard for deploying apps, which means putting an app on a server and keeping it running. You click buttons to start apps, connect databases, and see logs, instead of typing Docker Compose commands. For one small app, chapter 8 already gave you everything you need. Coolify earns its place when you run several apps.

This chapter is optional, and skipping it is a complete and respectable choice. Nothing later in the guide needs Coolify. Read the warnings first, because Coolify is powerful in a way that cuts both ways. A dashboard that can deploy anything can also delete anything. Whoever controls Coolify effectively controls your server.

One honesty note before any steps. The official Coolify documentation was read on 22 December 2026, and the minimum size, the port list, the first administrator option, and the root SSH shape below now come from those official pages, each named where it is used. No fresh-server install test was done for this chapter, so the steps are still unproven on a real server. Test on a throwaway server first. A throwaway server is a cheap temporary server you can delete without losing anything. Check the official installation page yourself before you start, at https://coolify.io/docs/start-with-self-hosted .

## Why we do this

Why keep the dashboard private, behind Tailscale or Cloudflare Access, and never public? Because the dashboard is an admin tool, and chapter 2 set the rule: admin tools are Door 1 or Door 2, never Door 3. Secondary reports say the first person to reach the registration page becomes the administrator, with root level control of the server. Root is the all-powerful user on a Linux server. A public registration page is therefore a race you can lose to a stranger's scanner.

Create the administrator during installation, using the official `ROOT_USER_EMAIL` and `ROOT_USER_PASSWORD` values. The official install page, read on 22 December 2026, says that while those values are set, Coolify creates the root account only from those values and registration in the browser stays closed. Reports warn that whoever reaches an open registration page first becomes the administrator with root level control of the server. That warning is reported, not quoted from the official page, and it is reason enough to never leave registration open.

Why Ubuntu 24.04 LTS for this chapter? It is the main path of this whole guide. The official Coolify install page, read on 22 December 2026, lists Debian and Ubuntu and says Ubuntu non-LTS should use the manual install, but it publishes no per version list and does not name Ubuntu 26.04. A beginner guide should not send you onto a version where one chapter may fail.

## Before you start

Check the size of your server honestly. The official Coolify install page, read on 22 December 2026, gives minimums of 2 CPU cores, 2 GB of memory, and 10 GB of free disk, on amd64 or arm64, and says a fresh server is best. It also says Coolify can run on smaller servers but that is not recommended. Treat the minimums as a floor for Coolify itself, not a comfortable size for Coolify plus your apps. Our advice, labelled as advice: start with at least 4 GB of memory and generous disk if you plan to build and run several apps, because builds and databases eat both.

Know the two conflicts before you install, because both are real and both are now documented on official Coolify pages read on 22 December 2026. First, the official firewall page lists ports 80 and 443 for web traffic and certificate generation through the Coolify proxy, the program that receives web visits and passes them to apps. This guide's design keeps public inbound ports closed and brings visitors through a Cloudflare Tunnel instead. Those two shapes fight. Opening 80 and 443 to the public would undo chapter 11, so this guide does not tell you to do that. Expect some Coolify domain and certificate features, and incoming webhooks from code hosts, to need a different arrangement or to stay unused. A webhook is a message another service sends to your server when something happens, such as new code arriving.

Second, the root SSH conflict, named plainly. Chapter 5 told you to disable direct root login over SSH. The official Coolify OpenSSH page says Coolify uses SSH to manage its servers, the installer creates the localhost SSH key, and the documented setting is `PermitRootLogin prohibit-password`, which allows root to connect with an SSH key but prevents password based SSH login. Both rules cannot hold in their simple form at once. This chapter gives a clearly labelled candidate setting below. It is not proven. Test it on a throwaway server, and if Coolify cannot manage the server with it, choose with open eyes: keep Docker Compose from chapter 8, or accept a wider root login rule knowing exactly what it costs.

Decide now where the dashboard will live. The two allowed answers are its Tailscale address, or a hostname such as `coolify.example.com` behind Cloudflare Access created before the hostname is published, as in chapter 10. The public address with a port number is not allowed. Decide before installing, because the Tailscale answer needs a policy change in step 4, and a dashboard installed before its private road exists tempts you to open a public one just to look at it.

## Do it

### Step 1: Test on a throwaway server first

Create a small temporary Ubuntu 24.04 LTS server that holds nothing you care about, and follow this chapter there. Why: the installer changes Docker, ports, and SSH settings. Learning on a server you can delete is cheaper than learning on the one holding your real apps. Delete it when done, and note what you learned.

### Step 2: Read the installer before running it

Download the official install script to a file and read it, rather than piping it straight into a shell. The official page gives the current download address, so take it from there on the day. Why read first: the script runs as root and can change anything on the server. Reading it tells you which ports it touches, which keys it creates, and whether it matches what this chapter led you to expect. If the script surprises you, stop and think before running it.

This is a fenced trip outside the guide, so here is the fence. On the official page, find only these things: the current download address, the exact setting names that create the first administrator during installation, and the current minimum server size. Write those setting names in your notes exactly as the page spells them. Ignore any step on that page that tells you to open the dashboard to the public, register later at your leisure, or open ports 80 and 443 to the street. Those steps conflict with chapters 10 and 11, and this guide wins on your server. Come back here when you have the script file downloaded, read, and the administrator setting names written down. If the page does not show a way to create the administrator during installation, stop at the stop rule in step 3. Do not improvise around it.

### Step 3: Create the first admin during installation

Run the installer with the documented settings that create your administrator account as part of the install, using a strong unique password stored in your password manager. Why during, not after: the registration page must never sit open waiting for whoever arrives first.

Stop rule: if the official page does not show a way to create the admin during installation, do not install on your real server. Use the throwaway server only, with every dashboard port closed to the public, reach it only over Tailscale, and register immediately, in the same sitting, before doing anything else. A real server waits until the installer can close the race before it starts.

Rejoin check, before you go any further. The install is only finished when all of these are true, in this order:

1. The installer ended without an error you had to wave past. An error you ignored is a setting you do not understand, on a tool that controls the server.
2. You can reach the dashboard only by the private route you chose, Tailscale or the Access hostname from step 4, and you log in as the administrator you created during installation, with the password from your password manager.
3. You log out, then log back in. Why twice: the first login might be a session the installer left open. The second proves your password really works.
4. While logged out, you try to register a second new account. It must be refused, or registration must be closed. If a stranger could still register, stop. Close the dashboard ports at the provider firewall, and treat that server as untrusted. On a throwaway server, delete it and start again. Why so strict: the first registered account is reported to gain root level control, so an open registration page is an open root door.
5. Your notes record the exact administrator setting names you used, the server size, and the date. Why: the next install, or the rebuild in the undo section, should not depend on your memory of a page that may have changed.

### Step 4: Keep the dashboard ports private

The official Coolify firewall page, read on 22 December 2026, names port 8000 for direct dashboard access, 6001 for real-time dashboard updates when using direct IP access, and 6002 for the web terminal when using direct IP access. It also lists 22 for SSH, 80 for HTTP traffic and certificate generation through the proxy, and 443 for HTTPS traffic through the proxy, and says public access to 8000, 6001, and 6002 can be closed once the dashboard works through a domain using the proxy. In this guide none of 8000, 6001, or 6002 may be public, ever. Until a named feature you actually use needs one of them, 6001 and 6002 stay denied everywhere.

If you chose the Tailscale route, the dashboard will not load yet, and that is the chapter 7 policy doing its job. That policy allows your devices to reach tagged servers on `tcp:22` only, so port 8000 over Tailscale is denied until you grant it on purpose. Add exactly one port, as a second entry in the same grant, in the admin console policy editor:

```json
"grants": [
  {
    "src": ["group:admins"],
    "dst": ["tag:server"],
    "ip": ["tcp:22", "tcp:8000"]
  }
]
```

Change only the `ip` line inside your existing policy. Do not replace the whole policy with the block above. Your groups, tag owners, and tests must stay in the file, and deleting the grants section would bring back the allow-all default chapter 7 warned about.

Why only 8000: that is the dashboard login page, reached by your own devices, still protected by the administrator password. Ports 6001 and 6002 stay out of the grant. A web terminal behind a login is still a terminal, so it earns its own decision later, with its own reason written in your notes, or it stays denied.

Move the test with the grant, as chapter 7 requires whenever a port is added. In the policy tests, `tag:server:8000` moves from the deny list to the accept list for admins reaching the server. The reverse test stays as it is: the server still gets no grant to start connections back. Save the policy and read every warning. Then open the dashboard at the server Tailscale address on port 8000 and log in. If the tests fail, fix the grant or the test. Do not delete the test to make the save pass.

If you chose the Access route instead, do not add the `tcp:8000` grant at all. Create the Access application and Allow policy for `coolify.example.com` first, exactly as chapter 10 teaches, including its token check stop rule. Only then publish the tunnel route, with the service address set to the dashboard inside address:

```text
http://127.0.0.1:8000
```

Why that address: the tunnel delivers approved visitors to the dashboard on loopback, inside the server. One app, one hostname, as chapter 10 said. Never point a public hostname at port 8000 as well, or the public name becomes a way around the bouncer to the tool that controls the server.

Whichever route you chose, then check from outside, with Tailscale off on your laptop, that the public address and ports 8000, 6001, and 6002 refuse connection.

Why check from outside: Docker published ports can bypass the host firewall, as chapter 8 warned. Your firewall rules alone do not prove these ports are private. The outside test is the proof. Also list what is listening on the server and read it line by line, so you know what Coolify opened.

### Step 5: The candidate root SSH setting, clearly labelled

Warning: this setting is a candidate for your throwaway test. It is not a proven answer. Official Coolify pages read on 22 December 2026 prove the conflict and the key only root shape, but no official page proves Coolify still manages its own server when root login is restricted to the Tailscale interface, and no fresh-server test was done while this guide was prepared.

The idea is key-only root login, accepted only when the connection arrives on the Tailscale interface, and refused everywhere else. The setting needs a stated home, because SSH does not read its files in the order most people expect. SSH uses the first value it finds for most settings. The main settings file includes the folder `/etc/ssh/sshd_config.d/` near its top, and files in that folder are read in name order. So an early name wins, and a late name such as `99-` loses to anything earlier that set the same thing. That is the opposite of most config files, and it is why a pasted setting can look right and change nothing.

The candidate therefore lives in its own file with a name that sorts first:

```text
/etc/ssh/sshd_config.d/00-coolify-candidate.conf
```

The `00-` start puts it ahead of the chapter 5 hardening file and ahead of provider files with later names. Before writing it, list what is already there and read any file that mentions root or password login:

```bash
ls /etc/ssh/sshd_config.d/
sudo grep -R -i -E "permitrootlogin|passwordauthentication" /etc/ssh/sshd_config.d/ /etc/ssh/sshd_config
```

Why list first: if a file whose name sorts before `00-coolify-candidate.conf` already sets one of these values, that file still wins, and you must fix that file instead of adding another. A line starting with `#` is a comment and does nothing.

Write the whole candidate file in one go. Global settings come first, and the `Match` block comes last, because everything after a `Match` line belongs to that block. Replace the example Tailscale address `100.64.0.10` with your server's real Tailscale address. The example address is made up. Yours is the address shown for the server in `tailscale status`.

```bash
sudo tee /etc/ssh/sshd_config.d/00-coolify-candidate.conf >/dev/null <<'EOF'
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes

Match LocalAddress 100.64.0.10
    PermitRootLogin prohibit-password
EOF
```

The value `prohibit-password` means root may log in with a key, never with a password. The `Match` block applies its rule only to connections arriving at that one private address. `LocalAddress` means the address on the server that the connection arrived at, not the address it came from. That distinction is the whole candidate, and also its likely failure point, below.

Validate the file, then ask SSH what it will really enforce, for both arrival addresses, before reloading anything:

```bash
sudo sshd -t
sudo sshd -T -C user=root,host=my-server,addr=100.64.0.20,laddr=100.64.0.10 | grep -i permitrootlogin
sudo sshd -T -C user=root,host=my-server,addr=203.0.113.10,laddr=203.0.113.10 | grep -i permitrootlogin
sudo sshd -T -C user=youruser,host=my-server,addr=100.64.0.20,laddr=100.64.0.10 | grep -i passwordauthentication
```

Replace the example addresses with yours: `laddr` is the server address the connection arrives at, first the Tailscale address, then the public address. The first check should print `permitrootlogin without-password`, which is the older spelling of `prohibit-password` and means the same thing. The second check must print `permitrootlogin no`. The third must print `passwordauthentication no`, proving your normal user did not gain password login from this file. Why ask SSH instead of reading the file: the file is what you wrote, and these answers are what SSH will do after every file has had its say. If any answer differs, stop. Find the earlier file that set the value, using the grep above, and fix the order before reloading.

Only when all three answers are right, reload SSH. Reload, not restart, so your open sessions stay open. Keep a second terminal logged in as `youruser`, and keep the provider console from chapter 14 open in your browser. Why all three: an SSH mistake here locks you out, and these are your ways back in.

```bash
sudo systemctl reload ssh
```

Then prove a fresh login still works, in a new terminal, before closing anything:

```bash
ssh -i ~/.ssh/my-server youruser@my-server
```

Then test the honest question on the throwaway server: can Coolify still manage the server with this restriction? Reports describe Coolify connecting to its own server over SSH, and that connection may arrive at the server's local or public address, not through the Tailscale interface at all. If it arrives anywhere except the Tailscale address, this candidate refuses it by design. If it cannot work this way, do not quietly widen the rule to public root login. Stop, and choose between Docker Compose without Coolify, or a wider rule that you understand and accept in writing in your server notes.

### Step 6: Deploy one small app and watch the ports

Deploy one throwaway app through the dashboard. Then repeat the outside checks from step 4, and list what is listening again. Why: each deployed app can open new ports, and the moment after your first deploy is when you learn whether Coolify's defaults respect your closed-doors design or quietly step around it. If an app port is public that should not be, stop and fix the shape before deploying anything real.

## Check it worked

All of these checks are required. You can open the dashboard over Tailscale, or through its Access-protected hostname, and log in as the admin you created during installation, after logging out once. Registering a second new account while logged out is refused. From outside with Tailscale off, ports 8000, 6001, and 6002 on the public address refuse connection. A visitor who is not on your Access list is refused before seeing any Coolify page. If you added the `tcp:8000` grant, the policy tests pass with `tag:server:8000` in the accept list and the reverse direction still denied. If you used Access instead, no `tcp:8000` grant exists. The SSH checks in step 5 printed the three expected answers, and a fresh `youruser` login worked after the reload. Your notes record the server size, the ports Coolify opened, the administrator setting names you used, and the exact root SSH rule you settled on, with the reason.

## If it fails

**The dashboard answers on the public address.** Treat this as urgent. Close the port at the provider firewall first, then work out why it was open, remembering the Docker port trap from chapter 8. Why provider firewall first: it sits outside the server, so it stops visitors even while you investigate. If registration was ever open to the public, assume someone may have registered, and rebuild rather than trust that server.

**Coolify cannot manage its own server after the SSH restriction.** This is the known conflict from the start of the chapter, not a surprise failure. Do not fix it by opening root login to the world. Go back to the choice in step 5, on the throwaway server, and pick the shape you can defend.

**The server feels slow, or builds fail with memory errors.** You are likely at the reported minimums with real apps on top. Coolify plus builds plus databases needs headroom. Move to a larger server or drop back to Docker Compose, which chapter 8 runs happily on a small server. Why not push through: a dashboard that starves your apps has made your life worse, not easier.

## Undo it

Export anything you need, take a backup outside the server, then rebuild without Coolify by following chapters 4 to 11, and restore your apps with Docker Compose. Why rebuild instead of uninstalling piece by piece: Coolify touches Docker, ports, keys, and SSH settings, and a rebuild is the only undo you can fully trust. If you only tested on a throwaway server, delete it. That is the best outcome of all.

Next: chapter 16, the Headscale appendix. It answers the opposite temptation: running your own control server instead of using the hosted one.
