# Chapter 14: When you lock yourself out

![A ladder with four rungs. The bottom rung is a second terminal that is already logged in. The next rung is the provider console in a browser. The next rung is the Tailscale admin console. The top rung is rebuilding the server from a backup you have restored in a drill. Each rung is harder than the one below it, so you start at the bottom.](images/13-recovery-ladder.svg)

> **Locked out now? Start here.**
>
> One, do not close any terminal that is still logged in.
> Two, try the provider console (Step 3).
> Three, check the Tailscale admin console (Step 4).
> Four, rebuild from backup only if the server is gone (Step 6).
>
> Full steps are below. Do not open the server to the whole internet.

## The plain idea

A lockout means you can no longer log in to your own server. It feels like an emergency. It usually is not one. Your apps may still be running, your data may still be safe, and the problem is often one wrong setting, such as a firewall rule, an expired key, or a policy change that cut your own path.

This chapter gives you a ladder. You climb one rung at a time, starting with the easiest. Rung one is a second terminal that is already logged in. Rung two is the provider console, which is a screen and keyboard for your server inside your provider account in a browser. Rung three is the Tailscale admin console, where you can fix device and policy problems. Rung four is rebuilding the server from your backup from chapter 12, the one you restored in a drill.

One rule covers the whole chapter. Do not fix a lockout by opening your server to the whole internet. Panic makes people open every port and turn password login back on. That trades a small problem for a large one. Every temporary opening in this chapter is narrow, timed, and closed again before you finish.

## Why we do this

Why a ladder, in a fixed order? Because a stressed person makes poor choices, and the order does the thinking for you. The lower rungs change nothing and risk nothing. The higher rungs change more, so you only climb when the rung below has truly failed.

Why prepare before anything breaks? Because some rungs only exist if you set them up early. The provider console works only if you can still log in to your provider account, with its multi-factor authentication, which is the extra code or approval step after your password. Your recovery codes, the one-time codes you saved offline in chapter 3, are what save you when your phone is lost. A backup you have never restored is a hope, not a rung.

## Before you start

Write these five things in your server notes now, while everything works. First, your provider account login method and where your recovery codes are stored offline. Second, where the console button lives in your provider dashboard, in your own words. Third, your server name in Tailscale and its private address. Fourth, the date of your last successful restore drill and how long it took. Fifth, the name of your admin user, written here as `youruser`, exactly as written. Fixed names in this guide: the server is `my-server` and the admin user is `youruser`. Also write the full login command, `ssh -i ~/.ssh/my-server youruser@my-server`. The `-i` part names your custom-named key file. A stressed reader who leaves it out gets permission denied and may blame the corridor.

Then practise rung two once. Open the provider console, log in on that screen, look around, and log out. Why practise: the first time you use the console should not be the night everything is broken. Console screens differ by provider, and some need a password you set separately, so learn yours while calm.

## Do it

### Step 1: Work out what is actually broken

Before climbing, name the failure. Try these three checks from your laptop. Open your public app address, such as `https://app.example.com`. Try to log in over Tailscale with `ssh -i ~/.ssh/my-server youruser@my-server`, exactly as written. The `-i` part names your custom-named key file. Leaving it out gives permission denied even when the corridor works, so check that first before climbing. Check whether your laptop itself is online by opening any normal website.

Why: each result points at a different layer. If the app works but SSH fails, the server is alive and your login path is the problem. If both fail but your laptop is online, the server or its network may be down. If your laptop is offline, fix that first. Write down the exact error message. Exact words help you, and they help anyone you later ask for support.

### Step 2: Rung one, the second terminal

If you still have a terminal window logged in to the server, stop and use it. Do not close it. Open a second terminal beside it for testing, and fix the problem from the first one.

Why this rung is first: a logged-in session is proof of access that no new login can take away. This is also why every risky chapter in this guide told you to keep a second terminal open and test in it before closing the first. If you changed an SSH setting and new logins now fail, undo that one change from the live session, then test again in the second terminal.

### Step 3: Rung two, the provider console

If no live session exists, log in to your provider account and open the console for your server. Log in on that screen as `youruser`, or as the user your provider set up, and use `sudo` when you need administrator rights. The word sudo means running one command with full administrator power.

From the console, check the usual suspects, one at a time. Is the disk full? Run `df -h`. A full disk stops services and logins in confusing ways. Is the SSH service running? Run `sudo systemctl status ssh --no-pager`. Is Tailscale running? Run `sudo systemctl status tailscaled --no-pager`. Did you just change the firewall? List its rules with `sudo ufw status verbose` if you used the host firewall from chapter 11.

Why one at a time: changing three things at once leaves you unsure which change helped, and you may leave a hole open without knowing it. Fix one thing, then test SSH over Tailscale from your laptop before touching anything else.

### Step 4: Rung three, the Tailscale admin console

If the server is running but you cannot reach it over Tailscale, open the Tailscale admin console in your browser. Check four things. Is the server listed, and does it show as connected? Has its key expired? Is your laptop listed and connected? Did a recent policy change remove the rule that let your devices reach the server?

Why these four: they cover the common self-inflicted wounds. An expired server key drops the server off your private network quietly. A policy edit can cut your own access while looking tidy. One warning from chapter 7 bears repeating here. Deleting the access rules section does not deny everything. It can bring back the default allow-all policy, which fixes your lockout by removing your protection. Restore a correct narrow rule instead, and test that the server still cannot start connections to your laptop.

### Step 5: The lost key and lost phone cases

If you lost your SSH private key, the key file on your laptop, the console is your way back in. First make a new key pair on your laptop by the chapter 3 steps, with a new file name if the old name may be in someone else's hands. Then log in through the console. Add your new public key line to the file `/home/youruser/.ssh/authorized_keys` on the server. That is the `authorized_keys` file in `youruser`'s home folder on the server, not a file on your laptop. Then test SSH over Tailscale in a fresh terminal, with `ssh -i ~/.ssh/my-server youruser@my-server` or your new key file name in place of `my-server`, before you log out of the console. Why add the new key before removing anything: you prove the new door works while the old way in is still open. Then remove the lost key line, because a lost key must be treated as a key someone else may hold.

If you lost the phone that holds your multi-factor codes, use the recovery codes you stored offline in chapter 3 to get into your provider and other accounts. Then set up multi-factor authentication again on the new phone and save a fresh set of recovery codes. Why fresh codes: the old set has now been used and seen, so it should not stay valid.

### Step 6: Rung four, rebuild from backup

Climb here only when the server itself is gone, corrupted, or no longer trusted, for example after a break-in you cannot rule out. Create a fresh Ubuntu 24.04 LTS server, follow chapters 4 to 11 again in order, then restore your data from the backup outside the old server, as you practised in chapter 12.

Why rebuild instead of patching a server you no longer trust: a rebuild gives you a known clean starting point. Why the chapters in order: the order is where safety lives, especially creating Cloudflare Access before publishing any private hostname. Expect this rung to take about as long as your restore drill took, plus the setup time. That is why the drill was timed.

### Step 7: Close every temporary opening

If you added a temporary firewall rule, such as allowing SSH from your current home address, remove it now and write in your notes that you removed it. If you turned any protection off to test, turn it back on. Why: temporary openings are the ones that stay for years, because nobody remembers making them.

## Check it worked

You are recovered when all four checks pass. You can log in over Tailscale in a fresh terminal. Your public app answers at its address. A private tool still asks for identity through Cloudflare Access, and refuses a visitor who is not on your list. Your notes say what broke, what you changed, and what you closed again.

Then run the read-only checker script on the server and read every line:

```bash
cd ~/secure-vps-guide
bash scripts/check-server.sh
```

If you copied the checker alone in chapter 13, run `bash ~/check-server.sh` instead. If neither is on the server, get it there by the chapter 13 steps: clone the guide on the server, or copy `scripts/check-server.sh` from your laptop with `scp -i ~/.ssh/my-server scripts/check-server.sh youruser@my-server:~/check-server.sh`, run on your laptop in the guide folder. Each line starts with PASS, WARN, FAIL, or SKIP. SKIP means the checker could not look, not that the check passed. Why: the checker reports listening ports, firewall state, and login settings without changing anything, so it catches the hole you forgot you opened.

## If it fails

**The console shows a login prompt, but your password is refused.** Some providers set a separate console password, or the console expects the root user. Check your provider notes from chapter 4, and use the provider password reset for the console if yours offers one. Why not keep guessing: repeated guesses can lock the account further, and the reset path exists for exactly this moment.

**The server is listed in Tailscale but shows as disconnected, and the console works.** On the console, check the Tailscale service status and the disk space, in that order. A stopped service or a full disk explains most cases. Start the service, free space if needed, then watch the admin console until the server shows as connected before testing SSH.

**Nothing works and the backup is old or untested.** Say so plainly in your notes, then rebuild anyway and restore what you have. Some data loss is possible, and pretending otherwise wastes the hours you need for recovery. Afterwards, fix the cause: tested backups outside the server, on the calendar from chapter 13, so this rung is real next time.

## Undo it

Recovery changes should mostly undo themselves, because the goal is your normal closed setup. Remove temporary firewall rules, remove lost keys, retire used recovery codes, and delete any extra user you created during the rescue. Keep the notes. The notes are the one part of a lockout you should never undo, because they turn one bad night into a shorter one next time.

Next: [chapter 15, the optional Coolify dashboard](15-optional-coolify.md). It is the last big choice in the guide, and skipping it is a fine answer.
