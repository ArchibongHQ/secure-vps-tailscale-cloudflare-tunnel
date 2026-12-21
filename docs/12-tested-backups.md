# Chapter 12: Backups that you have tested

## Picture first

![Three copies of the server data. One copy lives on the server, one copy lives on a second kind of storage, and one copy lives outside the VPS. A clock beside a restored copy shows the restore drill being timed.](images/12-backup-321.svg)

## The plain idea

Closed doors do not protect your data from ordinary disasters. A disk dies. You delete the wrong folder. An update goes badly. On that day, the question is whether a copy of your data exists somewhere else, and whether you know how to bring it back.

A backup is a copy you can restore from. A snapshot is a photograph of the whole server taken by the provider. Snapshots are useful, and they are not backups. A snapshot usually lives with the same provider and account as the server. If that account is lost, the photograph dies with the house. A real backup lives outside the VPS, under your control.

The rule is 3-2-1. Keep three copies of anything that matters, on two different kinds of storage, with one copy outside the VPS. One copy must be far enough away that a single fire, theft, account loss, or provider failure cannot take them all. This chapter builds the outside copy and proves it restores. It also says plainly where the third copy comes from, because two copies called 3-2-1 would be a lie you tell yourself.

An untested backup is a hope, not a backup. You will restore yours into a throwaway place and time it. That drill turns hope into knowledge.

## Why we do this

Why keep a copy outside the VPS? Because every failure that destroys the server tends to destroy copies stored on the server at the same moment. Distance is the protection.

Why encrypt before it leaves? Encryption scrambles the copy so only a person with your passphrase can read it. Your backup will sit on storage you do not fully control. Encrypt on the server, before upload, so the readable version never travels.

Why keep the passphrase separate from the backup? A locked box with the key taped to it is not locked. The passphrase belongs in your password manager and on paper in a safe place at home, never in the same bucket or account as the backup.

Why time the drill? If restoring takes twenty minutes, a dead server is an annoying evening. If it takes two days, you want to learn that during a calm drill, not during the real failure.

## Do it

Warning: this chapter handles secrets and one command that deletes old backup copies for good. Read each step before you run it. Never paste a real storage key or passphrase into a chat, a screenshot, or a code repository. The delete command sits behind a second warning in step 5, after your restore drill has passed once. Do not run it early to tidy up.

### Step 1: Write down what this guide actually built

Back up what exists, not what a generic guide imagines. For the server built in chapters 4 to 11, the list is exact:

- The app data, which lives in a Docker named volume. Chapter 8 mounted a volume called `app-data` in the recipe. Docker usually stores it under a longer name that starts with the folder name, such as `hello-app_app-data`. Step 3 shows you how to read the real name on your server. This volume holds the marker file from chapter 8, and for a real app it holds notes, files, or uploads. Nobody can recreate it for you.
- The app recipe folder, `~/hello-app`, holding `docker-compose.yml`. Why: data without the recipe that runs it is a box of parts. If your real app keeps a secrets file such as `.env` in this folder, it travels inside the encrypted backup only. It never goes in a code repository.
- A notes folder you create in this step, `~/backup-notes`, holding the decisions that live only in your head: hostnames, which app each tunnel route points to, who is on each Access guest list, a copy of your Tailscale policy, and your firewall rules. Why written down: the tunnel token can be reissued from the dashboard, but your decisions cannot.
- Your SSH public keys file, `~/.ssh/authorized_keys`. Public keys are safe to copy. Your private key stays on your laptop and never goes into a server backup, because the server should never hold it.

Two things are deliberately not on the list. The folder `/etc/cloudflared` is not backed up, because chapter 9 used a remotely managed tunnel, so there may be nothing useful in that folder, and the token is reissued from the dashboard when you rebuild. Your notes record the routes, which is the part you cannot reissue. The operating system is not backed up either. You can install Ubuntu again in minutes. Back up what is yours.

One honest limit. The sample app has no database, so this chapter has no database dump step. A dump is a clean export file made by the database itself. If your real app uses a database, do not copy its live files and hope. Add a dump step that runs before each backup, writing the dump into a folder the backup includes, and check the dump date in your restore drill. Until that step exists, your database is not backed up, whatever the snapshot list says.

Create the notes folder and write the first version now:

```bash
mkdir -p ~/backup-notes
nano ~/backup-notes/server-notes.txt
```

In the editor, write the hostnames, routes, guest lists, policy, and firewall rules listed above. To save in `nano`, press Control and O, then Enter. To leave, press Control and X. Why write it now, before the first backup: a backup of data with no notes still leaves you guessing how the server was arranged.

### Step 2: Choose where the outside copy will live

Pick storage that is not the VPS and not only the same provider account: an object storage bucket with a storage company, or a second server with a different provider. Object storage stores files in named buckets, built for this job. This chapter uses an S3 style bucket as the example, because many storage companies offer that shape. S3 is the name of a common storage interface. Your company may call its version S3 compatible, which means the same commands work.

Check three things. The storage must be reachable from the server, because the backup runs unattended at night. It must hold several copies, because the newest might contain the damage. Its account must have multi-factor authentication on, since it now holds a copy of everything.

Set it up now, in this order, on the storage company website. Create the account if you do not have one, and turn on multi-factor authentication before you store anything. Create one bucket with a name only you would pick, for example `my-server-backups-4821`. Create access keys that can read and write only that bucket if the company offers scoped keys. Why scoped keys: if the server is ever taken over, the thief should reach one backup bucket, not your whole storage account. Dashboard labels differ by company, so follow the meaning: account, bucket, keys for that bucket only. Stop and rejoin here only when the bucket exists and you hold the keys.

Note the details your storage company gives you: the endpoint address, the bucket name, the region if it names one, and the two access keys. You will put them in one protected file in step 3. Keep them in your password manager too, so a dead server does not take the only copy of the keys that reach the backup.

### Step 3: Make the first encrypted backup

This guide uses restic as the example. It encrypts by default, keeps dated snapshots, and uploads only what changed. Other tools can do the job. The shape is the same: encrypt, then send the copy outside the VPS.

The backup job in this chapter runs as root, the all-powerful user. Why root, when the guide avoids root for daily work: the job must stop the app, read the Docker volume, and run at night with nobody present to type a sudo password. A job that waits for a password at 3 in the morning is a job that never runs. So the script, the storage keys file, and the passphrase file are all owned by root with tight permissions, and your normal user cannot edit them. That last part matters. A root job running a script your normal user can edit would hand root power to anyone who becomes your normal user.

Name the trade plainly. Anyone who gains root on this server can read the backup passphrase and storage keys, and therefore the backups. That is true of almost every unattended backup. It is why the closed doors in chapter 11 and the key-only login in chapter 5 carry so much weight, and why the passphrase also lives in your password manager, away from the server.

Install restic on the server:

```bash
sudo apt-get update
sudo apt-get install restic
```

Why: installing from the Ubuntu package list means updates arrive with your normal system updates.

Generate a long passphrase in your password manager and save it there first. If the only copy lives on the server, a dead server takes the key with it. Then create the passphrase file where only root can read it:

```bash
sudo install -m 600 /dev/null /root/.restic-password
sudo nano /root/.restic-password
```

Type or paste the passphrase as the only line, then save with Control and O, Enter, and leave with Control and X. Why the `600` permission: it means only the file owner, root, can read it. A passphrase file every user can read is a secret in name only.

Now create the settings file that holds the storage address and keys. This file is how the settings survive after the terminal closes. Lines you `export` in a terminal vanish when that terminal closes, which is why this guide does not ask you to rely on them.

```bash
sudo install -m 600 /dev/null /etc/secure-vps-backup.env
sudo nano /etc/secure-vps-backup.env
```

Write these lines, with your real values in place of the example values. The example is filled in so you can see the shape. Every value in it is fake. Do not use them.

```text
RESTIC_REPOSITORY=s3:https://s3.eu-central-1.amazonaws.com/my-server-backups-example
AWS_ACCESS_KEY_ID=EXAMPLEACCESSKEY1234
AWS_SECRET_ACCESS_KEY=examplesecretkeyvalue1234567890
AWS_DEFAULT_REGION=eu-central-1
```

Read the shape line by line. The repository line says: use S3 style storage, at this endpoint address, in this bucket. The two key lines are the storage access keys your company issued. Their names start with `AWS_` even when your company is not Amazon, because that is the naming the S3 shape expects. The region line names the storage region. Some companies need it, some ignore it. If your company gave you a different endpoint, bucket, or region, theirs wins over this example. Write each value with no spaces and no quotation marks around it, exactly in the shape shown, because the backup job reads this file line by line. Save with Control and O, Enter, then Control and X. Then prove the permissions:

```bash
sudo ls -l /etc/secure-vps-backup.env /root/.restic-password
```

You want both lines to start with `-rw-------`, which means only the owner can read or write. This file never goes in a code repository, a screenshot, or a chat. The keys also belong in your password manager, as step 2 said.

Next, read the real name of your app data volume:

```bash
sudo docker volume ls
```

Look for the name ending in `_app-data`. For the guide layout it is usually `hello-app_app-data`, because Docker puts the project folder name in front. Write the exact name in your notes. You will put it in the backup script in a moment. Why read it instead of guessing: backing up a volume name that does not exist either fails loudly, which is fine, or creates an empty volume and backs up nothing, which is not.

Now write the backup script. Read it before you save it. It stops the app, copies the volume contents into one archive file with a throwaway helper container, starts the app again, then sends the archive, the recipe folder, the notes, and your public keys to the encrypted repository. Stopping the app first means the copy is taken while nothing is writing, so the data is in one consistent state. The pause is short for a small app. Schedule it at a quiet hour in step 5.

```bash
sudo tee /usr/local/sbin/secure-vps-backup.sh >/dev/null <<'EOF'
#!/bin/sh
set -eu
set -a
. /etc/secure-vps-backup.env
set +a
export RESTIC_PASSWORD_FILE=/root/.restic-password
APP_DIR=/home/youruser/hello-app
NOTES_DIR=/home/youruser/backup-notes
VOLUME_NAME=hello-app_app-data
STAGING_DIR=/root/backup-staging
mkdir -p "$STAGING_DIR"
chmod 700 "$STAGING_DIR"
cd "$APP_DIR"
docker compose stop hello-app
trap 'docker compose -f /home/youruser/hello-app/docker-compose.yml up -d hello-app' EXIT
docker run --rm --user root -v "$VOLUME_NAME:/data:ro" -v "$STAGING_DIR:/backup" nginxinc/nginx-unprivileged:stable-alpine tar -czf /backup/app-data.tar.gz -C /data .
docker compose up -d hello-app
trap - EXIT
restic backup "$APP_DIR" "$NOTES_DIR" /home/youruser/.ssh/authorized_keys "$STAGING_DIR/app-data.tar.gz" --tag secure-vps
rm -f "$STAGING_DIR/app-data.tar.gz"
EOF
sudo chmod 700 /usr/local/sbin/secure-vps-backup.sh
```

Check three names before this script is yours. The user name stays `youruser`, exactly as chapter 4 fixed it. Replace `hello-app_app-data` with the exact volume name you just read, if yours differs. If your app service has a different name from `hello-app`, replace that too. To edit the written script, run `sudo nano /usr/local/sbin/secure-vps-backup.sh`, make the change, save with Control and O then Enter, and leave with Control and X. Then read it back with `sudo grep -n "hello-app" /usr/local/sbin/secure-vps-backup.sh` and confirm the volume name matches what `sudo docker volume ls` printed. Why read back: a wrong volume name backs up nothing while looking successful. The `700` permission means only root can read, write, or run the script, for the reason given above.

Why a helper container instead of copying the volume folder directly: Docker manages where volume files live on disk, and that path is Docker's business, not yours. The helper mounts the volume read only, shown by `:ro`, and writes one archive file. The alternative is reading the path from `sudo docker volume inspect` and copying it with `sudo tar`. That works, but it invites editing files in a folder Docker owns, which can corrupt the volume. If you ever use the inspect path, copy out only, never edit in place, and remember every command there needs `sudo` because the files belong to root or the app user. The archive in the staging folder is a readable copy of your data, which is why the folder is `700` and the script deletes the archive after a successful backup. If a backup fails, the archive stays for the retry. Treat it as secret while it exists.

Create the encrypted repository once, then run the first backup by running the script yourself:

```bash
sudo sh -c 'set -a; . /etc/secure-vps-backup.env; set +a; RESTIC_PASSWORD_FILE=/root/.restic-password restic init'
sudo /usr/local/sbin/secure-vps-backup.sh
```

Why `init` once: it creates the encrypted repository later backups fill. If `init` says the repository already exists, stop. Do not delete anything and do not init again. Check that the repository address in the settings file is really yours, then list snapshots with the check below. An existing repository at your address is either your earlier work or a mistake in the address, and both need understanding before you write to it.

Why run the script by hand first: you see every error now, while you are watching, instead of discovering at the weekend that the night job failed silently. Then list the snapshots:

```bash
sudo sh -c 'set -a; . /etc/secure-vps-backup.env; set +a; RESTIC_PASSWORD_FILE=/root/.restic-password restic snapshots'
```

Why list snapshots straight after: a listed dated copy is evidence. A command with no error is only a claim. Also confirm the app came back: `curl http://127.0.0.1:3000` should print the hello page, and the marker at `curl http://127.0.0.1:3000/marker.txt` should still answer.

### Step 4: Do the timed restore drill into a throwaway place

Do the drill before you schedule anything or delete any old copy. A schedule built on an unproven backup only automates the hope.

Restore the newest backup somewhere that is not your live app, and time it. Newest means the most recent snapshot in the list from step 3. The word `latest` in the command means exactly that snapshot. To restore an older copy instead, replace `latest` with that snapshot's short identifier from the snapshots list. Throwaway means you prove the restore without risking live data.

Write down the start time. Then restore:

```bash
sudo mkdir -p /tmp/restore-drill
sudo sh -c 'set -a; . /etc/secure-vps-backup.env; set +a; RESTIC_PASSWORD_FILE=/root/.restic-password restic restore latest --target /tmp/restore-drill'
sudo find /tmp/restore-drill -name marker.txt -o -name docker-compose.yml -o -name server-notes.txt
```

Why restore everything, not one file: a drill that restores one small file proves the tool runs. A full restore proves your data comes back, at a size and speed you can plan around.

The volume data arrives as the archive file, so open that too and check the marker inside it:

```bash
sudo find /tmp/restore-drill -name app-data.tar.gz
sudo mkdir -p /tmp/restore-drill/volume-check
sudo tar -xzf /tmp/restore-drill/root/backup-staging/app-data.tar.gz -C /tmp/restore-drill/volume-check
sudo cat /tmp/restore-drill/volume-check/marker.txt
```

If the archive path the find command printed differs from the path above, use the printed path. The marker should print the words you wrote in chapter 8. Why check the marker inside the archive: it proves the whole chain, volume to archive to encrypted repository and back, carried real app data. A snapshot list alone never proves that. Also open the restored recipe and notes, and confirm any database dump is present and recent if your real app has one. Files that exist but do not load are what the drill exists to catch.

Write the finish time and total minutes in your server notes, plus every step where you hesitated or hunted for a key. Fix those notes while memory is fresh. The notes are part of the backup.

Finish the drill by deleting the throwaway copy:

```bash
sudo rm -rf /tmp/restore-drill
```

Why delete it: the restored copy holds real data and secrets. Repeat this drill monthly. Chapter 13 puts it on the calendar.

Now the third copy, honestly. At this point you have two copies: the live data on the VPS, and the encrypted repository outside it. That is a good start and it is not yet 3-2-1. The third copy is a second outside copy on a different kind of storage, for example an encrypted disk at home that you update weekly by restoring the newest snapshot onto it from your laptop, using the passphrase and storage keys from your password manager. A provider snapshot can be an extra, but it does not count as the third copy, because it shares the provider account. Do not call your setup 3-2-1 until you can name all three copies without guessing.

### Step 5: Put the backup on a daily schedule, and keep old copies

Schedule the backup daily at a quiet hour with a systemd timer. Systemd is the program that starts services on Ubuntu. A timer is its alarm clock: it runs the backup service once a day, with no terminal open and nobody logged in. A day of lost changes is bearable. A month is not.

Create the service, which says what to run:

```bash
sudo tee /etc/systemd/system/secure-vps-backup.service >/dev/null <<'EOF'
[Unit]
Description=Secure VPS encrypted backup
After=network-online.target docker.service
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/secure-vps-backup.sh
EOF
```

Create the timer, which says when to run it. The example time is half past three in the morning, server time. Change it to your quiet hour:

```bash
sudo tee /etc/systemd/system/secure-vps-backup.timer >/dev/null <<'EOF'
[Unit]
Description=Run the Secure VPS backup daily

[Timer]
OnCalendar=*-*-* 03:30:00
Persistent=true
Unit=secure-vps-backup.service

[Install]
WantedBy=timers.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now secure-vps-backup.timer
sudo systemctl list-timers secure-vps-backup.timer
```

Why `Persistent=true`: if the server was off or rebooting at the scheduled time, the backup runs soon after boot instead of being skipped for a whole day. The list command should show the next run time. Read it and confirm it is the hour you meant.

Prove the scheduled path works now, not tomorrow. Start the service once by hand, then read its log and the snapshot list:

```bash
sudo systemctl start secure-vps-backup.service
sudo journalctl -u secure-vps-backup.service -n 30 --no-pager
sudo sh -c 'set -a; . /etc/secure-vps-backup.env; set +a; RESTIC_PASSWORD_FILE=/root/.restic-password restic snapshots'
```

Why start it through systemd instead of running the script again: this proves the exact path the timer will use, with no terminal and no exported settings to hide behind. A new dated snapshot should appear. Then check after a few days that new snapshots keep appearing by themselves. A schedule that silently fails gives confidence you have not earned. Chapter 13 puts this on your weekly list.

Keep several dated copies, not only the newest. A simple starting rule is to keep daily copies for a week, weekly copies for a month, and monthly copies for half a year. Why keep old copies: damage can be slow. If a file was corrupted three weeks ago, last night's backup copied the corruption. An older clean copy can save you.

Warning: the next part deletes old backup copies for good. The `forget` command with `--prune` removes snapshots outside the keep rule and then deletes their data from storage. There is no undo. Run it only after your restore drill in step 4 has passed once, and only with the keep numbers you mean. If you are unsure, keep more copies. Storage is cheaper than regret.

Apply the keep rule once by hand first, and read what it removes:

```bash
sudo sh -c 'set -a; . /etc/secure-vps-backup.env; set +a; RESTIC_PASSWORD_FILE=/root/.restic-password restic forget --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune'
```

Then put the same rule on a weekly timer, so old copies are pruned on a schedule you chose, not by hand when you remember. Create the retention script, service, and timer:

```bash
sudo tee /usr/local/sbin/secure-vps-backup-retention.sh >/dev/null <<'EOF'
#!/bin/sh
set -eu
set -a
. /etc/secure-vps-backup.env
set +a
export RESTIC_PASSWORD_FILE=/root/.restic-password
restic forget --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune
EOF
sudo chmod 700 /usr/local/sbin/secure-vps-backup-retention.sh
sudo tee /etc/systemd/system/secure-vps-backup-retention.service >/dev/null <<'EOF'
[Unit]
Description=Secure VPS backup retention
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/secure-vps-backup-retention.sh
EOF
sudo tee /etc/systemd/system/secure-vps-backup-retention.timer >/dev/null <<'EOF'
[Unit]
Description=Prune old Secure VPS backups weekly

[Timer]
OnCalendar=Sun *-*-* 04:30:00
Persistent=true
Unit=secure-vps-backup-retention.service

[Install]
WantedBy=timers.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now secure-vps-backup-retention.timer
sudo systemctl list-timers secure-vps-backup-retention.timer
```

Why weekly and an hour after the daily backup: pruning never runs at the same moment as the backup it might prune, and once a week is often enough to hold the keep rule. If you change the keep numbers, change them in both the hand command and the retention script, so the rule you tested is the rule that runs.

## Check it worked

1. **The outside copy exists.** The snapshots command from step 3 lists dated snapshots on storage outside the VPS, and the newest one is from today.
2. **The copy is encrypted.** The repository was created by a tool that encrypts before upload, and the passphrase lives in your password manager, separate from the backup storage. Why separate: one stolen account should not hand over both the box and the key.
3. **The settings survive a closed terminal.** In a fresh terminal, with nothing exported by hand, the snapshots command from step 3 still works, because the settings live in `/etc/secure-vps-backup.env` with `600` permissions, not in a terminal that closed.
4. **The schedule runs.** `sudo systemctl list-timers` shows the daily backup timer and the weekly retention timer with future run times, starting the service by hand added a snapshot, and after a few days new snapshots appear without you running anything.
5. **The restore drill passed, with a time** recorded in your notes, and the marker file inside the restored volume archive printed the right words.
6. **The copy count is honest.** You can name your copies without guessing: live data on the VPS, the encrypted repository outside it, and the third copy on different storage once you have made it. Until the third exists, say two copies, not 3-2-1.

## If it fails

**The backup runs, but the restore fails.** The drill is doing its job. Common causes are a wrong repository address, missing or wrong storage keys in the settings file, a missing region line your storage company needs, or a passphrase mismatch. Fix the cause and repeat the drill until it passes. A backup that has never restored is a decoration.

**The volume archive is empty, or the marker is missing.** The script probably named the wrong volume, so it archived an empty one. Run `sudo docker volume ls`, compare the exact name ending in `_app-data` with the `VOLUME_NAME` line in the script, fix the script, and run the backup and drill again. Why this failure matters: it is the quiet kind, where every command succeeds and the data is still not in the backup.

**The night job did not run.** Read the log with `sudo journalctl -u secure-vps-backup.service -n 30 --no-pager` and check the timer with `sudo systemctl list-timers secure-vps-backup.timer`. Common causes are a timer that was never enabled, a wrong user name or volume name in the script, and storage keys that were rotated at the company but not updated in `/etc/secure-vps-backup.env`. Fix the cause, start the service by hand once, and confirm a new snapshot before trusting the schedule again.

**You have lost the passphrase.** The backup cannot be read by anyone, including you. Start a new repository, save the new passphrase in your password manager and on paper at home, and make a fresh backup at once.

**The database restores, but the app shows old or broken data.** You probably copied live database files instead of a dump, or the dump step is missing from the schedule. Add a dump step that runs before each backup, writing the dump into a folder the backup includes. Then repeat the drill and check the data dates inside the restored app. Why check dates: a restore that loads last month's data looks successful until someone notices.

## Undo it

Do not undo backups until a replacement restore has passed.

1. Set up the new backup method and complete a timed restore drill with it. Why first: never trade a working safety net for a promised one.
2. Turn off the old schedule, so two systems do not fight over the same data: `sudo systemctl disable --now secure-vps-backup.timer secure-vps-backup-retention.timer`. Why: overlapping backups can slow the server and confuse your notes about which copy is current.
3. Keep the old repository for a while, then delete it deliberately when you are sure. Why keep it for a while: the old copies are your history until the new system has built its own. Deleting them early saves a little money and removes your oldest clean copies.

After a full undo with no replacement, your data exists only on the server. Say that out loud before choosing it.

Next: chapter 13, daily care. Small regular checks keep the whole setup healthy, and they take less time than one rescue.
