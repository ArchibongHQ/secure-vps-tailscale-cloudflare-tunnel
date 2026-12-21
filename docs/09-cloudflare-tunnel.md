# Chapter 9: Cloudflare Tunnel, the outbound phone line

![A visitor opens app.example.com and reaches Cloudflare. The server has already opened an outbound connection to Cloudflare, so Cloudflare sends the visit down that connection to the app running on 127.0.0.1 port 3000. The server has no public inbound ports open.](images/09-tunnel-sequence.svg)

*Visitors reach Cloudflare. The visit travels down the line your server opened.*

## The plain idea

In chapter 8, your app started listening on `127.0.0.1:3000`. That address means "inside this server only". Your laptop cannot open it. A browser cannot open it. That was on purpose.

Now we give the app a web address without opening a door in the server's wall. The trick is direction. Normally, a visitor knocks on your server, so you must leave a door open for knocking. A Cloudflare Tunnel reverses this. A small program on your server, called `cloudflared`, calls out to Cloudflare and keeps that call open, like a phone line you dialled and never hung up. When a visitor opens `app.example.com`, Cloudflare answers, then sends the visit down the phone line your server already opened. Your server never accepts a call from the street.

That is why this chapter opens no firewall ports. Outbound calls are allowed. Inbound knocking stays blocked, and chapter 11 proves it.

> **Stop. Read this gate before any step in this chapter.**
>
> If your real app is private (Door 2, named people only), do [chapter 10, Cloudflare Access](10-cloudflare-access.md), **first**, then come back here. Chapter 9 alone makes an app reachable by anyone who knows the address. In this chapter, publish only the public sample hello page.
>
> One app, one hostname. The sample lives at `app.example.com` pointing at `127.0.0.1:3000`. If a private tool ever takes over port 3000, delete this public route first. Prove the public address is dead. Only then let the tool hold real data. Access on one hostname does not protect the same app on another hostname.

Remember chapter 2: the tunnel is the road, not the lock. After this chapter, anyone who knows the address can reach the app. That is fine for the sample hello page and for Door 3 public apps. For a Door 2 private tool, do not publish the real app yet. Chapter 10 adds the bouncer first, and only then do you point the road at the private app.

## Why we do this

Why use a tunnel instead of opening ports 80 and 443, the normal web doors? Because an open door is scanned by strangers within minutes, every day, forever. A tunnel gives visitors a road in while your server's public address stays quiet and unlisted in DNS. Fewer knocks, fewer attacks to absorb, and no certificate files for you to renew by hand. Cloudflare serves the public HTTPS side for the hostname, so there is no public certificate file on your server to renew by hand for this route.

Why install `cloudflared` from Cloudflare's own package repository? Because the package is signed, so your server can check it really came from Cloudflare, and updates can arrive through the package manager. Honest limit: automatic security updates do not use a third-party source until you allow that source on purpose. Chapter 13 makes you choose: allow the extra sources, or update Docker, Tailscale, and `cloudflared` by hand each week and note it on your calendar. Do not assume this install updates itself.

Why run it as a service? A service is a program the system starts for you and restarts if it crashes. Your tunnel must come back after a reboot at 3 in the morning without you.

## Before you start

You need three things from earlier chapters.

First, your domain is added to Cloudflare, Cloudflare controls its DNS, and Cloudflare shows the domain as **active**. DNS is the phone book that turns names like `app.example.com` into addresses. Nameservers are the signposts that tell the internet which company holds that phone book. If you skipped the domain step, go back to chapter 3, Step 2b, now. It covers buying or finding the domain, adding it to Cloudflare, copying the two nameserver addresses Cloudflare gives you, pasting them at your registrar, waiting, and checking the domain shows active. Do not start the steps below until Cloudflare shows active. A pending domain will stop this chapter cold, and that is a DNS wait, not a tunnel fault.

Second, your sample app from chapter 8 answers on the server itself. Third, you can log in to the server over Tailscale, with `ssh -i ~/.ssh/my-server youruser@my-server`.

Check the app first, on the server:

```bash
curl http://127.0.0.1:3000
```

Why: if the app does not answer inside the house, the tunnel cannot fix that. You should see your hello page text. If you see an error, go back to chapter 8 before continuing.

## Do it

### Step 1: Install cloudflared

Run these commands on the server, one block at a time. They add Cloudflare's signing key, add its package repository, then install the program.

```bash
sudo mkdir -p --mode=0755 /usr/share/keyrings
curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg | sudo tee /usr/share/keyrings/cloudflare-main.gpg >/dev/null
echo 'deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main' | sudo tee /etc/apt/sources.list.d/cloudflared.list
sudo apt-get update && sudo apt-get install cloudflared
cloudflared --version
```

Why each line: the first makes a folder for signing keys. The second downloads Cloudflare's key, which lets your server verify packages. The third tells the package manager where Cloudflare's packages live. The fourth refreshes the package list and installs `cloudflared`. The last line proves the program is installed and prints its version. Write the version in your server notes.

### Step 2: Create the tunnel in the dashboard

In the Cloudflare dashboard, go to **Networking**, then **Tunnels**, then create a tunnel. Dashboard labels change over time, so if your screen differs, follow the current official tunnel guide linked at the end of this chapter. Labels checked 21 December 2026. Name it after the server, for example `my-server`. Why: in six months, a clear name tells you which machine this tunnel belongs to. A name like `test2` tells you nothing.

The dashboard then shows install commands with a long token inside. A token is a secret string that proves this server may run your tunnel. Treat it like a password. Anyone holding it can run your tunnel from another machine.

Warning: paste the token only on your server. Never put it in a screenshot, a chat, a ticket, or a code repo. Know two places it can linger. The command you type is saved in your shell history on the server, so anyone who later becomes `youruser` on that server may read it there. The installed service also stores it so it can start at boot. Keep the server login rules from chapter 5 in place, and check who can read the service files if you share the machine.

If the token ever leaks, rotate it at once. Rotate means replace it with a fresh token and retire the old one. Steps, checked against official Cloudflare docs on 21 December 2026: in the dashboard open **Networking**, then **Tunnels**, select the tunnel, and use **Rotate token** on the Overview tab. Then reinstall the service with the new token, using `sudo cloudflared service uninstall` followed by the install command in Step 3 with the new token in place of the placeholder.

### Step 3: Install the tunnel as a service

Copy the Linux service command from the dashboard and run it on the server. It looks like this, with your real token in place of the placeholder. Warning: replace the words inside the quotes with your real token before you press Enter. Keep the quotes. Do not paste a placeholder with angle brackets around it, such as `<TUNNEL_TOKEN>`, because the shell reads those brackets as instructions and gives a syntax error.

```bash
sudo cloudflared service install "PASTE_YOUR_TOKEN_HERE"
```

Why: this registers `cloudflared` as a system service, so it starts at boot and restarts after a crash. The token tells it which tunnel to run. You run this once. You do not need to save the token in your notes. The dashboard can show you a fresh one if you ever rebuild the server.

### Step 4: Check the tunnel is healthy

```bash
sudo systemctl status cloudflared --no-pager
```

Why: this asks the system whether the service is running. You want to see `active (running)`. Press `q` if a pager opens. Then look at the dashboard. The tunnel should show a healthy or connected state, which means your server's outbound call reached Cloudflare. The exact label may differ on your screen.

### Step 5: Publish the sample app

Back in the dashboard, open your tunnel and add a published application route. Label wording may differ slightly on your screen. Set the subdomain to `app`, choose your domain, and set the service URL to:

```text
http://127.0.0.1:3000
```

Why this exact address: `127.0.0.1` means "this server", and `3000` is the port your sample app listens on. The tunnel delivers visitors to that inside address. Cloudflare creates the DNS record for `app.example.com` for you, pointing at the tunnel, not at your server's public address.

Warning, one more time because it matters: the moment you save this route, the app is reachable by anyone who knows the address. Publish the sample hello page now. Publish a private tool only after chapter 10 has created its Access application and guest list. One app, one hostname: never leave this public route pointing at a port a private tool later takes over.

## Check it worked

Three checks, in order.

1. **From your laptop or phone**, with Tailscale off, open `https://app.example.com`. Why with Tailscale off: you are testing the public road, not your private corridor. You should see the hello page. The padlock in the browser means the public side uses HTTPS.
2. **On the server**, confirm the service survives a restart of itself:

   ```bash
   sudo systemctl restart cloudflared
   sudo systemctl status cloudflared --no-pager
   ```

   Why: a tunnel that only works until its first restart is not finished. Reload the page after a few seconds. It should answer again.
3. **Check what DNS says about you:**

   ```bash
   dig +short app.example.com
   ```

   Why: the answer should point at Cloudflare, not at your server's public address. Your server's address staying out of public DNS is part of the point. If `dig` is not found, skip this check. The padlock and page load in check 1 are the main proof.

## If it fails

**The page shows error 502.** Cloudflare reached your server, but the app did not answer. The road works, the room is empty. On the server, run `curl http://127.0.0.1:3000` again. If that fails, fix the app in chapter 8. If it works, check the route's service URL for a wrong port. A common slip is publishing `localhost:8080` while the app listens on `3000`.

**The tunnel shows as down or inactive.** The outbound call is not getting through. Check the service log:

```bash
sudo journalctl -u cloudflared -n 30 --no-pager
```

Why: the last 30 log lines usually name the problem in plain terms. If the log complains about connecting, your outbound traffic may be blocked. The tunnel needs outbound connections to Cloudflare, including port 7844, checked against official Cloudflare docs on 21 December 2026. Chapter 11 keeps outbound open for exactly this reason. Do not fix this by opening inbound ports. That is the opposite of the design.

**The dashboard refuses the hostname, or the page goes to an old site.** An old DNS record for `app` probably exists, pointing at a previous host. In Cloudflare DNS settings, find the record for `app` and read it before deleting anything. Why read first: that record might serve something you still need. If it is a leftover, delete it, then add the tunnel route again.

## Undo it

Undo in reverse order, so the address stops working before the machinery goes away.

1. In the dashboard, delete the published application route for `app.example.com`. Why first: visitors stop arriving while you take the road apart. Check that the page no longer loads.
2. On the server, remove the service:

   ```bash
   sudo cloudflared service uninstall
   ```

   Why: this stops `cloudflared` and removes it from boot. Your app keeps running on `127.0.0.1:3000`, reachable only from inside the server itself, as in chapter 8. It is not reachable through Tailscale at that address, because loopback means this machine only and the chapter 7 policy denies port 3000. The optional SSH forward in chapter 8 is the way to view it in a browser.
3. In the dashboard, delete the tunnel. Why: a tunnel nobody runs should not sit in your account with a live token. Deleting it retires the token.
4. Optional, only if you are done with tunnels for good: remove the package and its repository.

   ```bash
   sudo apt-get remove cloudflared
   sudo rm /etc/apt/sources.list.d/cloudflared.list
   ```

   Why optional: leaving the package installed harms nothing, and you may want the road back. Remove it when you are sure.

Next: [chapter 10, Cloudflare Access, the bouncer](10-cloudflare-access.md). You will put identity checks in front of private tools, and only then publish them. If you arrived here with a private tool and skipped the gate at the top of this chapter, stop now. Do chapter 10 before you point any route at that tool, and delete any public route that already reaches it.
