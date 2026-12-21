# Chapter 13: Daily care

![A care calendar with three rows. Daily jobs run by themselves, weekly jobs take a few minutes of checking, and monthly jobs include a restore drill and a review of keys and accounts.](images/14-care-calendar.svg)

*Daily jobs run themselves. Weekly and monthly jobs are yours.*

## The plain idea

A server is not a statue. Software gets security fixes. Disks fill slowly. Logs grow. Keys and accounts age. None of this is hard, and all of it is easy to forget.

Daily care is the small routine that keeps your server healthy. Most of it runs by itself. Your part is a short weekly check and a longer monthly check, like looking after a bicycle: pump the tyres, oil the chain, notice the squeaking brake before it fails.

Daily jobs are automatic. Weekly jobs take a few minutes. Monthly jobs include the restore drill from chapter 12, because a backup you stopped testing turns back into a hope.

## Why we do this

Why automate security updates? Because the gap between a fix being published and you installing it is the window an attacker needs. A machine that patches itself every day closes that window without depending on your memory or your mood.

Why plan a reboot window? Some fixes, such as a new kernel, only take effect after a restart. The kernel is the core of the operating system. A fix installed but not running protects nobody.

Why watch disk space? A full disk breaks things confusingly. Apps fail to save, databases refuse to write, logs stop. A monthly glance prevents a class of mystery faults.

Why review keys and accounts? Access granted last year may have no reason now: a sold device, a person who moved on. A monthly review keeps the guest list honest.

## Do it

### Step 1: Confirm automatic security updates are on

Ubuntu applies security updates automatically through a package called `unattended-upgrades`. It is installed by default and runs once per day. Confirm the service is running:

```bash
sudo systemctl status unattended-upgrades --no-pager
```

Why: a service that exists but is stopped patches nothing. You want to see it active.

Read the two settings files that control it:

```bash
cat /etc/apt/apt.conf.d/20auto-upgrades
grep -E 'Allowed-Origins' /etc/apt/apt.conf.d/50unattended-upgrades
grep -E 'Automatic-Reboot' /etc/apt/apt.conf.d/52unattended-upgrades-local
```

Why read them: the first turns the daily job on or off. The second says which sources are allowed. Adding a third party repository, such as Docker, Tailscale, or `cloudflared`, does not make automatic updates use it. Each extra source must be allowed on purpose, so the server only auto-installs from sources you chose. This guide does not print exact origin strings for those three tools, because a wrong string silently does nothing and the strings were not verified on official pages for this release. So choose the hand-update path unless you verify the exact strings yourself on the official page that day: once a week, in your weekly check, update Docker, Tailscale, and `cloudflared` by hand with your normal package update commands, then note the date in your care log. Write that choice in your notes. A named weekly habit beats an allowed list you only think is working.

Check the log after a day or two, to see the daily job doing its work:

```bash
sudo tail -n 20 /var/log/unattended-upgrades/unattended-upgrades.log
```

Recent dates prove the routine runs. Weeks of silence mean something is wrong.

### Step 2: Check the reboot window from chapter 5, and prove services return

Chapter 5 already set a reboot window in the file `/etc/apt/apt.conf.d/52unattended-upgrades-local`. This step checks that choice. It does not start again, and it does not edit a second file. Automatic reboot is off by default in Ubuntu, which is why chapter 5 turned it on in that local file. The shipped file `/etc/apt/apt.conf.d/50unattended-upgrades` is background reading. Your setting lives in the `52` local file, and that is the file to read and, if needed, change.

Read your setting back:

```bash
cat /etc/apt/apt.conf.d/52unattended-upgrades-local
```

You want the two lines chapter 5 wrote, with your chosen time:

```text
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-Time "04:30";
```

If the file is missing, or the first line says `"false"`, automatic reboot is off. Then a kernel fix can sit unused until you restart by hand. Either redo the chapter 5 step to turn it on at a quiet hour, or choose planned manual reboots and check weekly whether a reboot is pending:

```bash
ls /var/run/reboot-required 2>/dev/null && echo "Reboot pending" || echo "No reboot pending"
```

Ubuntu creates that file when an update needs a restart. Its presence is your reminder.

The reboot time uses the server's local time zone, which may not be yours. Check with `timedatectl` and set a time zone you think in, or do the arithmetic and write it down.

Whichever option you choose, prove the server survives a reboot before you trust the routine. Reboot once, on purpose, while you watch:

```bash
sudo reboot
```

Wait a few minutes, then log in through Tailscale and check the three things that must return by themselves: Tailscale, the tunnel, and your app.

```bash
tailscale status
sudo systemctl status cloudflared --no-pager
curl http://127.0.0.1:3000
```

Why prove it now: a quiet hour reboot is only safe if everything returns without you. Fix any restart setting from chapter 8 while awake, not after a reboot while you sleep.

### Step 3: Run the weekly check with the checker script

Once a week, run the guide's read-only checker on the server. Read-only means it reports and changes nothing, so it cannot lock you out. Log in first with `ssh -i ~/.ssh/my-server youruser@my-server`. The `-i` part names your custom-named key file.

First, get the guide folder onto the server, once. Pick one way:

Way A, clone the guide on the server. A clone is a copy of the guide folder. If you did this in chapter 8, the folder is already there. If the server says `git: command not found`, install it once with `sudo apt-get update && sudo apt-get install -y git`, then run the clone. Otherwise run:

```bash
git clone https://github.com/ArchibongHQ/secure-vps-tailscale-cloudflare-tunnel.git ~/secure-vps-guide
```

Way B, copy the checker from your laptop. If you cloned the guide on your laptop, run this on your laptop, in the guide folder: `scp -i ~/.ssh/my-server scripts/check-server.sh youruser@my-server:~/check-server.sh`. The `scp` command copies a file over SSH. Then, on the server, run `bash ~/check-server.sh` each week instead of the command below.

With Way A, run the checker from the guide folder on the server:

```bash
cd ~/secure-vps-guide
bash scripts/check-server.sh
```

Why that exact path: `scripts/check-server.sh` is inside the guide folder. Running it from your laptop would report on your laptop, not your server.

It inspects SSH settings, listening addresses, host firewall, Tailscale, the tunnel service, automatic updates, disk space, failed services, Docker published ports, and pending reboot. It does not report pending security updates or your Ubuntu version. Check those by hand in your weekly routine. Each line starts with PASS, WARN, FAIL, or SKIP, then one plain sentence and the chapter that explains it. PASS means that check looked right. WARN means look at this. FAIL means fix this. SKIP means the checker could not look. SKIP does not mean the check passed.

Read the whole output. PASS lines teach you what healthy looks like, so a changed line stands out. Act on every FAIL line, or note why you are leaving it. Note every WARN and SKIP line too, with the hand check you ran instead.

Then do the human checks: load your public page, load your private tool and confirm the bouncer asks who you are, and glance at the newest backup date from chapter 12.

### Step 4: Do the monthly jobs

Once a month, work through this list. It prevents the expensive surprises.

1. **Restore drill.** Repeat the timed restore from chapter 12 into a throwaway place, check the data, delete the throwaway copy, and record the time. Why monthly: backup tools, storage accounts, and passphrases all change over time, and the drill catches the break while it is still low cost.
2. **Disk space.** Look at how full the disk is, and what is growing:

   ```bash
   df -h /
   sudo docker system df
   sudo journalctl --disk-usage
   ```

   The first shows total space, the second Docker images and volumes, the third log size. If space is tight, remove old Docker images and let log rotation handle old logs. Never delete files you cannot name.
3. **Logs and failed logins.** Skim recent errors and failed sign-in attempts:

   ```bash
   sudo journalctl -p warning -n 50 --no-pager
   sudo journalctl -u ssh -n 50 --no-pager
   ```

   With public doors closed, failed SSH attempts from the street should be rare. A sudden pile means a door may be open. Chapter 11 is your next stop.
4. **Keys, devices, and guest lists.** In the Tailscale admin console, remove devices you no longer own and check whether the server key expires, and when. Expiry limits how long a stolen key stays useful. Some owners turn it off for the server, accepting that a stolen key then works until revoked by hand. Either choice can be right. Know which you made, and set a calendar reminder well before any expiry date, so it never cuts off your only way in during an emergency.
5. **Access and accounts.** Review each Access guest list from chapter 10 and remove people who no longer need entry. Review app accounts the same way. Check that multi-factor authentication is still on for your provider, domain, and storage accounts. Why monthly: people and devices change quietly, and lists only stay honest if someone reads them.
6. **Dates that can bite.** Check domain renewal, paid plan renewal, and your Ubuntu support end date. An expired domain takes your hostname away, and an unsupported system stops receiving security fixes. Set reminders now.

### Step 5: Write the calendar where you will see it

Put the weekly and monthly jobs in your real calendar, with commands or a link to this chapter in the notes. A routine in a finished guide gets forgotten. A calendar event survives busy months.

Keep a care log: date, checks, changes, drill time. When something breaks, it shows what changed recently.

## Check it worked

1. **Daily jobs run without you.** The automatic updates log shows recent activity, and a fresh backup snapshot appears each day.
2. **The reboot question has an answer.** Either a reboot window is set with the time zone understood, or your weekly check includes the reboot pending test. A deliberate reboot has been proven, with Tailscale, the tunnel, and the app all returning by themselves.
3. **The weekly checker runs clean, or its warnings have notes.** You can show the latest output and explain every line that is not PASS, including each SKIP and the hand check you ran instead.
4. **The monthly list is in your calendar,** with the restore drill, disk check, log skim, and key and guest list review inside it.
5. **No expiry date can surprise you.** Domain renewal, key expiry, and Ubuntu support end dates are written down with reminders set before them.

## If it fails

**Automatic updates are not running.** Check service status and the settings file from step 1. Common causes: the daily job was switched off during setup, or a source is missing from the allowed list. The log shows what was considered and skipped, so read it before changing settings.

**The disk keeps filling.** Find the growth before deleting anything:

```bash
df -h /
sudo du -sh /var/log /var/lib/docker 2>/dev/null
sudo docker system df
```

Logs, Docker images, uploads, and stray backup files are the usual suspects, each with a different remedy. Deleting the biggest unknown thing is how a full disk becomes a lost database.

**A reboot leaves the app down.** Log in through Tailscale. Check the app restart setting from chapter 8 and the tunnel service, since visitors meet the whole chain. Fix restart behaviour, repeat the reboot proof from step 2, and do not re-enable automatic reboot until it passes.

## Undo it

**Pausing care is allowed. Stopping automatic updates and backups is not.**

Care routines are safe to pause and dangerous to abandon, so undo in the open, with notes.

1. To stop automatic reboots, set `Automatic-Reboot` back to `"false"` in `/etc/apt/apt.conf.d/52unattended-upgrades-local`, the file chapter 5 created and step 2 checked. Do not edit the shipped `50unattended-upgrades` file for this. Editing the wrong file changes nothing and leaves you thinking reboot is off when it is on. Why you might: a busy season when even a quiet hour reboot is unwelcome. Your weekly reboot pending check then carries the whole duty, so do not skip it.
2. To pause the weekly or monthly checks, write the pause and its end date in your care log and calendar. Why an end date: a pause without one becomes abandonment by drift, and drift is how servers end up unpatched with full disks.
3. Leave automatic security updates and daily backups running even during a pause. Why: these two protect you while you are not looking, which is exactly when you need them.

After a full undo, nothing breaks that day. What you lose is warning. Faults a weekly glance would catch early will announce themselves later, louder.

Next: [chapter 14, when you lock yourself out](14-lockout-recovery.md). You will learn the recovery ladder in order, from the second terminal habit to rebuilding from backup.
