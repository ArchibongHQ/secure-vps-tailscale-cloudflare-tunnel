# Chapter 11: Close the public doors

## Picture first

![The same server shown twice. On the left, public doors stand open for SSH and web traffic. On the right, the public inbound doors are shut, while Tailscale and the outbound tunnel still work.](images/04-port-map-before-after.svg)

![Three layers protect the server. The provider firewall is the outer fence, the host firewall is the inner fence, and the app login is the lock on the room. Each layer catches what the others miss.](images/11-three-firewall-layers.svg)

## The plain idea

Your server has a public address, and until now some doors on it have been open. You needed one open door for the first login. That door has done its job. Now you close it and every other public inbound door.

Inbound means traffic that starts outside and knocks on your server. Outbound means traffic your server starts, such as asking for updates or calling Cloudflare. This chapter blocks unsolicited inbound traffic and keeps outbound open. Visitors reach your app through the tunnel your server opened. You reach the server through Tailscale.

You will build two fences. The provider firewall sits outside your server, in the hosting company network. The host firewall sits on the server itself. If you make a mistake in one fence, the other still stands.

IPv4 and IPv6 are two kinds of public address, and many servers have both. Closing IPv4 while leaving IPv6 open is like locking the front door and leaving the side door open. Every check here covers both.

## Why we do this

Why close doors that have strong locks behind them? A door nobody can knock on cannot be rattled all day by strangers. Attackers cannot reach your SSH key lock or app login to test them.

Why keep outbound open? Your server must start connections to fetch security updates, keep the tunnel line to Cloudflare open on outbound port 7844, and keep Tailscale talking out. Blocking outbound would break all three.

Why prove the result from outside? Because a firewall can look correct in a settings page and still be wrong. The only honest test is to stand on the street, with Tailscale off, and try the doors yourself.

## Do it

Warning: this chapter can lock you out. Keep your current SSH session open until every check passes. Prove login through Tailscale in a second terminal before changing any rule. Open your provider's recovery console in your browser and confirm you can sign in. The recovery console is a screen and keyboard from the hosting company, reached through their website, and it works even when network rules are wrong. Chapter 14 explains the full recovery ladder.

### Step 1: Prove your private way in, twice

In a second terminal on your laptop, log in to the server through its Tailscale name or address, the way you did in chapter 6:

```bash
ssh -i ~/.ssh/my-server youruser@my-server
```

The `-i` part names the key file you made in chapter 3. Without it, your laptop may not offer that key, and the login fails for a reason that has nothing to do with Tailscale. Why a second terminal: it proves you can still log in fresh through the private corridor. If it fails, fix Tailscale before touching any firewall.

Leave both terminals open for the rest of the chapter.

### Step 2: List what is listening, and hunt the Docker trap

On the server, list every program that is listening for connections:

```bash
sudo ss -tulpn
```

Why: this shows the truth about open doors, rather than what you intended. Read the address column for each line. An address of `127.0.0.1` means inside the server only, which is what you want for your app. An address of `0.0.0.0` or `[::]` means every network interface, including the public one. That is a door facing the street.

Now check Docker, because of the trap from chapter 8. Ports Docker publishes can step around host firewall rules and be reachable from the street even when the host firewall says no.

```bash
sudo docker ps --format '{{.Names}} {{.Ports}}'
```

Why `sudo`: chapter 8 told you not to join the `docker` group, so Docker commands need `sudo` in this guide. A permission error here means you forgot it, not that Docker is broken. You want your app bound inside, like `127.0.0.1:3000->8080/tcp`. Read that mapping left to right: server loopback address, server port 3000, then container port 8080, which is where the sample app listens inside its container. If you see `0.0.0.0:3000->8080/tcp` or `[::]:3000->8080/tcp`, fix the Compose port mapping so it starts with `127.0.0.1:`, then recreate the container as chapter 8 showed. A street-facing door behind a fence is one fence mistake away from exposure.

Services that only talk to each other should publish no port at all. Why: a port nobody needs is a door nobody should have.

### Step 3: Audit the rules that already exist, then set the host firewall

The host firewall tool on Ubuntu is `ufw`. Before you add anything, read the rules that are already there. A provider image or an earlier experiment can leave an allow rule behind, for example SSH allowed from everywhere. Setting a default later does not remove an old allow rule. The old rule would keep the door open while you believe it is closed.

```bash
sudo ufw status numbered
sudo ufw show added
```

Why two commands: the first lists the active rules with numbers. The second lists rules you have added even if the firewall is not switched on yet, when the first command may only say inactive. Read every line in both. You are hunting for any rule that allows inbound traffic from everywhere, shown as `Anywhere`, `0.0.0.0/0`, or `::/0`, especially on ports 22, 80, 443, or 3000. A rule that allows SSH only on the `tailscale0` interface is the one rule this guide wants. Keep that one if it is already there.

Warning: deleting a rule changes the numbers of the rules after it. Delete one public allow rule at a time, by its current number, then list the rules again before deleting the next one. Keep both SSH terminals open while you do this, and never delete the Tailscale SSH rule.

```bash
sudo ufw delete RULE-NUMBER
sudo ufw status numbered
```

Replace `RULE-NUMBER` with the number of the public allow rule you mean to delete, read from the list you just printed. Never copy a number from this guide. Your list is the only source. Why list again after each deletion: the numbers shift, so the number you read a minute ago may now point at a different rule. Deleting by a stale number is how the Tailscale rule gets removed by accident. Repeat until no inbound allow rule from everywhere remains. If there were no such rules, write that in your notes and move on. An empty list you have actually read is a good result. An empty list you assumed is not.

Order matters from here: allow SSH through Tailscale first, set defaults, then switch it on. Never switch it on first.

```bash
sudo ufw allow in on tailscale0 to any port 22 proto tcp
sudo ufw default deny incoming
sudo ufw default allow outgoing
```

Why each line: the first line allows SSH, port 22, only when it arrives through the Tailscale interface, which is your private corridor. The second line says unsolicited inbound traffic is refused unless a rule allows it. The third line keeps outbound traffic open, so updates, Tailscale, and the tunnel on outbound port 7844 keep working.

Check that the firewall covers IPv6 as well as IPv4:

```bash
grep IPV6 /etc/default/ufw
```

Why: you want to see `IPV6=yes`. If it says `no`, change it to `yes` before enabling the firewall, with this one command, then check again:

```bash
sudo sed -i 's/^IPV6=no/IPV6=yes/' /etc/default/ufw
grep IPV6 /etc/default/ufw
```

That command edits the one line in place. It says nothing when it works, which is why you run the check again and read `IPV6=yes` with your own eyes. Otherwise the IPv6 doors stay outside the fence.

Now switch the firewall on, and read its state back:

```bash
sudo ufw enable
sudo ufw status verbose
```

Why read it back: status should show the firewall active, incoming denied, outgoing allowed, and your Tailscale SSH rule present. It should also show no allow rule from everywhere. Present Tailscale rule plus a leftover public rule is still an open door, so read the whole list, not only the line you hoped to see. If the Tailscale rule is missing, add it now while your sessions protect you.

Do not add public rules for ports 80 or 443. Why: your visitors arrive through the tunnel, not through those doors. Opening them would undo the point of the chapter. Do not add a public SSH rule either. Your way in is Tailscale, and the recovery console is the spare key.

### Step 4: Prove Tailscale still works before going further

In the second terminal, log out and log in again through Tailscale, with the key file named as in step 1:

```bash
ssh -i ~/.ssh/my-server youruser@my-server
```

Then, on the server, confirm Tailscale and the tunnel are both healthy:

```bash
tailscale status
sudo systemctl status cloudflared --no-pager
```

Why now: if something broke, you learn it while only one fence has changed. You want the tunnel `active (running)` and your devices connected.

Load `https://app.example.com` too, using your real domain. The tunnel is outbound, so the host firewall should not have touched it.

If the app or the tunnel page fails right after enabling the firewall, while Tailscale SSH still works, use the named remedy before you change any rule: restart Docker once, then check again.

```bash
sudo systemctl restart docker
curl http://127.0.0.1:3000
sudo docker ps --format '{{.Names}} {{.Ports}}'
```

Why this remedy: switching `ufw` on while Docker is already running is a known way to disturb container networking until Docker restarts and rebuilds its own rules. The restart causes a short pause for your apps, which is why you do it once, on purpose, and then recheck the app on loopback and the public page. Do not fix this by opening inbound ports. If the page still fails after the Docker restart, go to the failure section below with the tunnel log.

### Step 5: Close the provider firewall

If your provider has no firewall feature, write that in your server notes now. Your host firewall is then your only fence, so the street tests at the end of this chapter matter even more, and the undo steps below that mention a provider fence do not apply to you. An empty rule list at a provider does not always mean deny, so the street tests remain the proof either way.

In your provider's dashboard, open the firewall attached to your server. Remove the temporary chapter 4 rule that allowed SSH from your home address, and any rule allowing inbound traffic from everywhere. That rule was setup scaffolding. Two fences only help if both are closed.

Check for separate IPv4 and IPv6 rule lists. Some providers hide IPv6 behind a tab. Both lists should end with no inbound allow rules, unless a rule has a reason you can say out loud.

Leave outbound rules alone. If the provider firewall filters outbound too, it must still allow DNS lookups, HTTPS on port 443, and the tunnel on port 7844 over UDP and TCP. Allow outbound generally rather than listing ports and forgetting one.

Save, then wait a minute. Provider rules can take a short time to apply, and testing too early shows the old state.

## Check it worked

Stand on the street for these tests: phone on mobile data with Wi-Fi off, or a laptop off your home network, with Tailscale off. Testing through Tailscale proves nothing about public doors.

1. **The app still answers.** Open `https://app.example.com`. The page should load. Why this should pass: visitors travel through Cloudflare and down the tunnel your server opened. No public inbound door is involved.
2. **Public SSH refuses you.** From a terminal outside Tailscale, try to log in to the server's public address:

   ```bash
   ssh -i ~/.ssh/my-server -o ConnectTimeout=5 youruser@203.0.113.10
   ```

   Replace `203.0.113.10` with the server's public IPv4 address. The `ConnectTimeout` part stops the test hanging for minutes, so a closed door gives you a clear failure in seconds. The attempt should fail, usually by timing out. Why a timeout is good news: it means the knock got no answer at all. A host key prompt or a password prompt would both mean the door answered and is still open. Repeat the test with the public IPv6 address if your server has one. For the app port test below, an IPv6 address in a web address needs square brackets around it, like `curl --connect-timeout 5 http://[2001:db8::10]:3000`, using your real IPv6 address in place of the example.
3. **The app port refuses you.** Try to reach the app port directly:

   ```bash
   curl --connect-timeout 5 http://203.0.113.10:3000
   ```

   This should fail to connect. Why test it: this is the Docker trap check from the street. If the app answers here, a published port is facing the public network and one of your fences is not doing its job.
4. **Your private way in still works.** Turn Tailscale back on and log in through the Tailscale name in a fresh terminal, with the key file named:

   ```bash
   ssh -i ~/.ssh/my-server youruser@my-server
   ```

   Then check that outbound work still flows:

   ```bash
   sudo apt-get update
   ```

   Why: a successful update proves the server can still reach out for security fixes. A server that cannot update is not safer. It is slowly going stale.

Write the date and results in your server notes.

## If it fails

**You cannot log in through Tailscale after enabling the host firewall.** Use the sessions you kept open. Check `sudo ufw status verbose` for the Tailscale SSH rule and add it from step 3 if missing. Usually the firewall was enabled before the rule existed, or the rule names the wrong interface. If both terminals are closed, use the recovery console, add the rule, and test Tailscale login before closing the console.

**The app or tunnel page stopped loading right after enabling the firewall.** If Tailscale SSH still works, restart Docker once with `sudo systemctl restart docker`, wait a few seconds, then run `curl http://127.0.0.1:3000` on the server and load the public page again. Why: enabling `ufw` after Docker was already running can disturb container networking until Docker restarts. This is the remedy named in step 4. If the loopback check works but the public page still fails, the outbound path is the suspect. Check the service and its log:

```bash
sudo systemctl status cloudflared --no-pager
sudo journalctl -u cloudflared -n 30 --no-pager
```

Why: the log says whether the Cloudflare connection is failing. Look for an outbound block, such as a provider rule filtering outbound or a changed outgoing default. The tunnel needs outbound port 7844. Do not fix this by opening inbound ports.

**A public test still answers.** One fence has a gap. Work out which test answered. If SSH answered, look for a leftover provider rule or a host rule allowing port 22 from everywhere. On the server, run `sudo ufw status numbered` and read every rule again, then delete the public allow rule by its current number with `sudo ufw delete` followed by that number, and list the rules again because the numbers shift. This is the audit from step 3, repeated with the street test telling you a rule survived. If the app port answered, recheck the Docker port list from step 2 for a `0.0.0.0` or `[::]` binding, and recheck the IPv6 rule lists at the provider. Why check IPv6 again: it is the most commonly forgotten half of this job.

## Undo it

Undo only as far as you need to, usually for a lockout or a repair.

1. To regain SSH access in an emergency, add a temporary provider firewall rule that allows port 22 from your current home address only, never from everywhere. Why your address only: a temporary door for one known address is a risk you can see and remove. A door open to the world is the thing this chapter closed.
2. If the host firewall itself is the problem, fix it from the recovery console or a surviving Tailscale session. As a last resort, `sudo ufw disable` turns the host fence off. Why last resort: if your provider has a firewall, that fence still stands, but you have removed a layer. If your provider has none, you have removed your only fence, so treat every minute in that state as exposed. Turn it back on, with the Tailscale rule in place, as soon as the fault is fixed.
3. When the emergency is over, remove the temporary provider rule, then repeat the street tests from the check section. Why repeat them: an undo that nobody rechecks has a habit of becoming permanent.

After a full undo, public doors are open again. Treat that state as a repair bench, not a home.

Next: chapter 12, backups that you have tested. Closed doors keep strangers out. Backups are how you survive your own mistakes and dead hardware.
