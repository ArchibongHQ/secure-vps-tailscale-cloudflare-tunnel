# Chapter 5: First login and hardening

![A laptop holds a private SSH key, drawn as a metal key. The server holds the matching public key, drawn as a lock on its door. A named admin user stands inside the server, while a crossed-out password box and a crossed-out direct root door show that password login and direct root login are turned off after the key login is proven.](images/05-ssh-key-and-lock.svg)

*Named admin user inside, password and direct root doors crossed out.*

## The plain idea

Hardening means making the server harder to break into. You log in, install updates, create a named admin user, prove key login, and only then turn off password and direct root login.

Root is the all-powerful admin account. It can change or delete almost anything. A named admin user is safer. Here that user is `youruser`, exactly as written. Fixed names in this guide: the server is `my-server` and the admin user is `youruser`. Keep both exactly for your first server, so commands can be copied exactly. They are real names to create, not placeholders. It can ask for admin power with `sudo`, which means run one command as admin after proving who you are. If `sudo whoami` works, it prints `root`.

Order matters. Prove the new door works, then close old doors. Keep the first terminal open while you test in a second. A terminal is the window where you type commands. If the test fails, the first session can fix it.

Warning: this chapter can lock you out if you rush. Do not close the first terminal until checks pass. Do not turn off password login until `youruser` logs in with the key and uses sudo in a second terminal.

## Why we do this

Why update first? A fresh image may be months old. Updates fix known security faults before you add apps.

Why `youruser` instead of root daily? Daily work should not have unlimited power. A mistyped command as `youruser` often does limited damage. As root, the server obeys. Sudo makes you ask for power on purpose.

Why key login? Strangers can guess passwords all day. They cannot guess your private key. It stays on your laptop. The public key is the lock on the server.

Why turn off direct root login? Root is the account attackers want. Without it, a stranger must break into a named user, then gain sudo. SSH is the secure login from your laptop.

Why automatic updates with a reboot window? Security fixes should not wait for memory. Kernel fixes need a reboot before they run. The kernel is the core system. A reboot is a short outage, so choose a quiet time. Official Ubuntu material checked on 21 December 2026 said automatic reboot is off by default and the time uses the server time zone. A time zone is the local clock rule.

## Do it

You need the server address, private key at `~/.ssh/my-server`, and the temporary firewall rule. Replace the example address `203.0.113.10` with your server address everywhere.

### Step 1: Log in and check the server identity

Open a terminal on your laptop and run:

```bash
ssh -i ~/.ssh/my-server root@203.0.113.10
```

Why: `-i` chooses the private key. Some providers create a first user such as `ubuntu`. If yours does, use that name instead of `root`.

First connection shows a fingerprint, a short identity code for the server key, and asks to continue. Warning: do not type yes blindly. Compare it with the provider page or console if shown. At least confirm the address matches your notes. Typing yes teaches your laptop to trust that server.

If asked, type your chapter 3 passphrase. Why: it unlocks the private key on your laptop. It is not sent to the server.

Once you are in, check where you are:

```bash
hostname
whoami
cat /etc/os-release
```

Why: check server name, login user, and Ubuntu version. You want 24.04 LTS, or the version you chose on purpose.

Keep this terminal open. Call it terminal one in your head.

### Step 2: Update the system

Run:

```bash
sudo apt update
sudo apt upgrade -y
```

Why: `apt` is the package manager. A package is a software bundle. `apt update` refreshes the list. `apt upgrade -y` installs upgrades.

Warning: updates can take minutes. Do not close the terminal. If asked about a configuration file, read the question. A configuration file is a settings file. On a fresh server, choose the maintainer version. On screen that is usually the option worded "install the package maintainer's version", often the default answer. Why: you have not edited those settings yet, so the new shipped version loses nothing of yours.

Check whether a reboot is needed:

```bash
test -f /var/run/reboot-required && echo "reboot needed" || echo "no reboot needed"
```

Why: some updates need a reboot to run. If needed, reboot now, before apps exist:

```bash
sudo reboot
```

Wait a minute, log in again, and keep that session as terminal one.

### Step 3: Create the named admin user

Create `youruser`:

```bash
sudo adduser youruser
```

Why: set a long unique password for sudo and console use, stored in your password manager. SSH password login will be turned off later. You may leave name and phone questions blank.

Give `youruser` sudo power:

```bash
sudo usermod -aG sudo youruser
```

Why: this adds `youruser` to the `sudo` group. A group is a list of users with shared rights.

Install your public key for `youruser`. If you logged in as root and root already has the key from creation, run:

```bash
sudo install -d -m 700 -o youruser -g youruser /home/youruser/.ssh
sudo cp /root/.ssh/authorized_keys /home/youruser/.ssh/authorized_keys
sudo chown youruser:youruser /home/youruser/.ssh/authorized_keys
sudo chmod 600 /home/youruser/.ssh/authorized_keys
```

Why: make the `.ssh` folder private, copy trusted public keys, set owner, and let only `youruser` read the key list. SSH is strict here for safety.

If your first user was not root, copy from that home folder instead, such as `/home/ubuntu/.ssh/authorized_keys`.

### Step 4: Test in a second terminal

Warning: do not skip this test. The next step closes old login paths. This test proves the new path works first.

Open a second terminal on your laptop. Leave terminal one open and logged in. In terminal two, run:

```bash
ssh -i ~/.ssh/my-server youruser@203.0.113.10
whoami
sudo whoami
```

Why: prove key login and sudo. `whoami` should print `youruser`. `sudo whoami` should print `root` after the password. If anything fails, stop and fix it from terminal one.

### Step 5: Turn off password and direct root SSH login

First look at the SSH settings files that already exist. In terminal one, run:

```bash
ls /etc/ssh/sshd_config.d/
grep -R -i -E "passwordauthentication|kbdinteractiveauthentication|permitrootlogin|pubkeyauthentication" /etc/ssh/sshd_config.d/ /etc/ssh/sshd_config
```

Why: SSH uses the first value it finds for each of these settings, not the last one. The main settings file includes the `sshd_config.d` folder near its top, and the files in that folder are read in name order. So an early file that allows passwords wins over a later file that refuses them. A provider image can ship such a file. Reading the list first tells you what you are up against. A line that starts with `#` is a comment and does nothing.

Now create a small SSH settings file with an early name. Copy this block exactly. It writes four settings into one small file. The word `EOF` marks the end of the block. The `tee` command writes the text to the file, and `>/dev/null` hides the copy that would otherwise print back at you:

```bash
sudo tee /etc/ssh/sshd_config.d/00-hardening.conf >/dev/null <<'EOF'
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
EOF
```

Why: keep key login, turn off password and password-like login, and stop direct root SSH. The `00` name puts this file first in name order, so its values are the first ones SSH finds and they win over later files and over the main file. If the list above showed another file whose name sorts before `00-hardening.conf` and that file sets one of these four settings the other way, stop and fix that file first, because it would still win.

Check the SSH configuration before reloading it:

```bash
sudo sshd -t
```

Why: silence means no syntax error. Silence is success here. Fix any error before reloading. A bad configuration can stop new logins.

Reload SSH:

```bash
sudo systemctl reload ssh
```

Why: reload reads new settings without dropping your session. A service is a system-managed program. If `ssh` is not found, try `sshd` and note the working name.

Now prove the settings SSH is really using, not just the file you wrote:

```bash
sudo sshd -T | grep -E "passwordauthentication|kbdinteractiveauthentication|permitrootlogin|pubkeyauthentication"
```

Why: `sshd -T` prints the effective settings after every file has been read in order. You want exactly these four lines, in any order: `passwordauthentication no`, `kbdinteractiveauthentication no`, `permitrootlogin no`, and `pubkeyauthentication yes`.

Warning: this is a hard gate, not a curiosity. If any value differs, stop here. Do not close terminal one and do not move on. An earlier file is winning over yours. Find it with the `grep` command from the start of this step, fix that file or the name order, then run `sudo sshd -t`, reload SSH, and run this proof again until all four values match. Password login is still on until this proof says `no`, whatever your own file says.

Test in a fresh terminal. Keep terminal one open.

```bash
ssh -i ~/.ssh/my-server youruser@203.0.113.10
whoami
sudo whoami
```

Why: prove the right user still gets in. Then test root refusal:

```bash
ssh -i ~/.ssh/my-server root@203.0.113.10
```

Why: permission denied is good here. Direct root SSH is closed.

### Step 6: Set automatic security updates and a reboot window

Check the automatic update settings:

```bash
cat /etc/apt/apt.conf.d/20auto-upgrades
systemctl status unattended-upgrades --no-pager
```

Why: `unattended-upgrades` installs security updates. Official Ubuntu material checked on 21 December 2026 said it is installed by default and runs daily. You want values of `1` in the first file.

If the file is missing or the values are `0`, run:

```bash
sudo dpkg-reconfigure -plow unattended-upgrades
```

Why: this command opens a setup question screen for automatic updates. The `-plow` part means ask even low-priority questions, so the on or off choice is shown. Choose yes, then read the file again to prove it changed.

Check the server clock and time zone:

```bash
timedatectl
date
```

Why: the reboot uses server local time. A mismatch can reboot in your busy hour.

Set the time zone only if wrong. Replace `Etc/UTC` with your chosen zone:

```bash
sudo timedatectl set-timezone Etc/UTC
timedatectl
```

Why: either clock can work if you write it down and set the window to match.

Choose a quiet reboot time. This example uses 04:30 server time. Change it if your users are awake then. Copy the block exactly, changing only the time. As before, `EOF` marks the end of the block.

```bash
sudo tee /etc/apt/apt.conf.d/52unattended-upgrades-local >/dev/null <<'EOF'
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-Time "04:30";
EOF
```

Why: allow reboot when needed, at your chosen time. Without this, a kernel fix may sit unused.

Warning: automatic reboot is a short outage without you. Later chapters prove services return after reboot. Note the window and check after the first one.

Read the settings back:

```bash
grep -R "Automatic-Reboot" /etc/apt/apt.conf.d/52unattended-upgrades-local
```

Why: reading back catches typing errors.

## Check it worked

Keep terminal one open until these checks pass in a fresh terminal.

1. **Key login works for `youruser`.** Run `ssh -i ~/.ssh/my-server youruser@203.0.113.10`, then `whoami`. It should print `youruser`. Why: this is your normal admin door.
2. **Sudo works.** Run `sudo whoami`. It should print `root` after you type the `youruser` password. Why: you need admin power for updates and later chapters.
3. **Direct root SSH login fails.** Run `ssh -i ~/.ssh/my-server root@203.0.113.10`. It should be refused. Why: root should not be a direct SSH target.
4. **SSH settings match the plan.** On the server, run `sudo sshd -T | grep -E "passwordauthentication|kbdinteractiveauthentication|permitrootlogin|pubkeyauthentication"`. Why: this prints the effective settings, not just the file you wrote. You want password and keyboard interactive login set to `no`, root login set to `no`, and public key login set to `yes`. If any value differs, the check has failed: keep terminal one open and fix the earlier file that is winning, as step 5 explains.
5. **Automatic updates are on.** Read `/etc/apt/apt.conf.d/20auto-upgrades` and your reboot window file. Why: security fixes should arrive without memory, and reboot timing should be a choice, not a surprise.

When checks pass, close terminal one. Note the SSH command, with no password or private key text.

## If it fails

**SSH says permission denied for `youruser`.** Do not turn password login back on as the first fix. From terminal one, check that `/home/youruser/.ssh/authorized_keys` exists, belongs to `youruser`, and has mode `600`. Check that the `.ssh` folder has mode `700`. Confirm you used `-i ~/.ssh/my-server` on your laptop. Why these checks: SSH refuses key login when ownership or permissions look unsafe, and it cannot use a private key you did not offer.

**Sudo says `youruser` is not allowed, or the password is rejected.** From terminal one, run `groups youruser` and confirm `sudo` is listed. If it is missing, run `sudo usermod -aG sudo youruser` again, then log out of terminal two and log in fresh. Group changes apply to new sessions. If the password is wrong, reset it from terminal one with `sudo passwd youruser`, store the new password in your password manager, and test again in terminal two.

**The `sudo sshd -T` proof disagrees with the file you wrote.** For example, your `00-hardening.conf` says `PasswordAuthentication no` but the proof prints `passwordauthentication yes`. Keep terminal one open. This means an earlier value is winning, because SSH takes the first value it finds. Run the `grep` command from step 5 and read every line it prints, in the `sshd_config.d` folder and in the main file. Look for a file whose name sorts before `00-hardening.conf`, or a setting in the main file above its `Include` line. Fix that earlier value, or remove it so your file is first, then run `sudo sshd -t`, reload SSH, and run the proof again. Do not close terminal one or move to the next chapter until all four proof values match the plan. Why so strict: until the proof says `no`, password login is still on, even though your file looks right.

**SSH reload fails, or new logins stop after the hardening file.** Keep terminal one open. Run `sudo sshd -t` and read the error. Fix the named file and line, then reload again. If you already closed every session and cannot log in, use the recovery console from chapter 4, sign in there if you can, remove or fix `/etc/ssh/sshd_config.d/00-hardening.conf`, run `sudo sshd -t`, and reload SSH. Why console first: the console does not depend on the SSH rule you just broke.

## Undo it

Undo only with a working session open, and test after each change. To undo the SSH hardening, remove the small settings file and reload SSH:

```bash
sudo rm /etc/ssh/sshd_config.d/00-hardening.conf
sudo sshd -t
sudo systemctl reload ssh
```

Why: this returns SSH to the earlier settings. Warning: password login and direct root login may become possible again, depending on the provider image defaults. Treat undo as a temporary repair state, not a safe resting state.

To undo automatic reboot, edit `/etc/apt/apt.conf.d/52unattended-upgrades-local` and set `Automatic-Reboot` to `"false"`, or remove that file if you created it only for this chapter. Why: updates can still install, but the server will wait for you to reboot. Write down that kernel fixes may then sit unused until you act.

Do not delete `youruser` casually. First prove another admin login works and move needed files.

Next: [chapter 6, Tailscale, your private corridor](06-tailscale-corridor.md). You will connect your own devices to the server so normal management no longer needs the public SSH door.
