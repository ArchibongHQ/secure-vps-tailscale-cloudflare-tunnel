# Chapter 3: Before you buy

![A laptop holds a private SSH key, drawn as a metal key. The server holds the matching public key, drawn as a lock on its door. An arrow shows the laptop proving it holds the key without sending the private key. A crossed-out password box shows that there is no server password for a stranger to guess.](images/05-ssh-key-and-lock.svg)

*Private key on your laptop, public lock on the server, no password to guess.*

## The plain idea

Do the boring safety work before you rent the house. Once a server exists, it has a public address, and strangers can start knocking within a short time. You want your accounts, your key, and your recovery plan ready before that first knock.

An account is your identity with a company, such as the VPS provider, Tailscale, or Cloudflare. A password alone is one lock. Multi-factor authentication adds a second proof, such as a code from an app on your phone or a physical security key. People often shorten it to MFA. In this guide, we will spell it out most of the time so the meaning stays clear.

Recovery codes are spare keys. If you lose your phone, one code can help you sign in and set up a new second proof. Each code normally works once. Store them offline, away from the laptop. Paper in a safe place can work. A password manager can work if you can open it without your phone. A password manager stores passwords in an encrypted vault. Encrypted means scrambled so only the right key can read it.

An SSH key pair is a lock and key for server login. SSH is the secure way you log in to the server from your laptop and type commands. The public key is the lock. You may share it and place it on the server. The private key is the key. It stays on your laptop, and you never send it to the provider, a chat, a screenshot, or a code repo. A repo is a folder of code and files tracked by a version tool. When you log in, your laptop proves it holds the private key without sending the private key itself.

This chapter also chooses size and region. A region is where the provider runs your server. A closer region often feels faster. Region also affects price and available plans. For a first server, a nearby region with the plan in stock is usually enough.

## Why we do this

Why set up multi-factor authentication before buying? Because the provider account can create, delete, and rebuild servers. It may also hold billing details and recovery tools. If a stranger takes that account, a strong server setup may not save you. The account is the landlord office. Guard it first.

Why store recovery codes offline? Because the day you need them is the day your normal path is broken. Your phone may be lost. Your laptop may fail. A code stored only in the account you cannot open does not help. A code stored only on the lost phone does not help either.

Why make the SSH key now? Because chapter 4 adds the public key while the server is created. That lets your first login use a key instead of a password. A key is much harder to guess than a human password, and strangers cannot try common passwords against a login that does not accept passwords. Chapter 5 turns password login off after your named user works.

Why choose size and region now? Because the order page is designed to move fast. It may show add-ons, larger plans, and pre-selected options. A calm note from chapter 1 helps you buy the server you planned, not the server the page nudged you toward.

Why prepare Tailscale and Cloudflare accounts now, if your doors need them? Creating accounts while nothing is live is calm work. If every app is Door 1, you may not need Cloudflare yet. Do not create extra accounts without a need.

## Do it

You need your laptop, phone, a password manager or safe paper place, and your notes from chapters 1 and 2. Keep secrets out of screenshots.

### Step 1: Secure the provider account

1. **Create the provider account, or sign in to the one you have.** Use an email address you control and check often. Why: password resets, billing warnings, and abuse notices go to that inbox.
2. **Set a long unique password in your password manager.** Do not reuse a password from another site. Why: if another site leaks its password list, strangers will try the same password on your provider account.
3. **Turn on multi-factor authentication.** Use an authenticator app or a physical security key if the provider supports it. An authenticator app makes short codes that change often. Why: a stolen password alone should not open the account that controls your server.
4. **Save recovery codes offline.** Print or write them, or store them where you can reach them without your phone. Why: they are for the bad day.
5. **Set billing alerts if offered.** Choose a level that would surprise you. Why: mistakes and stolen accounts should warn you early.

Warning: never share recovery codes in chat or with helpers. If asked outside the provider sign-in flow, stop and check the address.

### Step 2: Prepare the other accounts your doors need

1. **If you need Tailscale, create the account and turn on multi-factor authentication.** Use the same care as the provider account. Why: Tailscale decides which of your devices can use the private corridor.
2. **Check Tailscale plan rules on the official pricing page.** Reports checked on 21 December 2026 described the free Personal plan as generous for one person, with a non-commercial limit. Treat that as a prompt to check. Why: business use may need a paid plan.
3. **If you need Cloudflare, create the account and turn on multi-factor authentication.** Save its recovery codes offline too. Why: Cloudflare will control the public road to your app and, for private tools, the bouncer at the door.
4. **If you will use a domain, confirm you control it.** You need the registrar account. The registrar is the company where the domain is registered. DNS is the phone book that turns `app.example.com` into an address. Why: a tunnel hostname needs a name you control. Door 2 and Door 3 apps need a domain. Door 1 alone does not.
5. **Write which account owns what.** Example: provider owns `my-server`, Cloudflare holds DNS for `example.com`. Why: during a lockout, a clear map saves time.

### Step 2b: If you need a domain, put it in Cloudflare now

Skip this step only if every app is Door 1. Do it now, not in chapter 9, because one part can take hours to spread. Dashboard labels change, so follow the words on your screen and the current official Cloudflare steps if a label differs.

Warning: before you change anything, save a copy of your current DNS records. Export them if your registrar or current DNS host offers export, or write each record down. Why: if the domain already serves a website or email, a careless change can break those. Reading first is how you avoid that.

1. **Buy or find the domain.** If you own no domain yet, buy one from a registrar you trust, in an account with multi-factor authentication on. If you own one, sign in to that registrar account. Why: you must control the domain to move its DNS.
2. **Add the domain to Cloudflare.** In Cloudflare, choose to add a site or domain, and type your domain name, such as `example.com`. Why: this creates the Cloudflare copy of your DNS phone book.
3. **Check the records Cloudflare found.** Compare them with the copy you saved. Add any missing record that your current website or email needs. Why: the new phone book must not drop entries people still use.
4. **Copy the two nameserver addresses Cloudflare gives you.** Nameservers are the signposts that tell the internet which company holds your DNS phone book. Cloudflare gives you two addresses, often ending in `ns.cloudflare.com`. Copy both exactly. Why: one wrong letter points the signpost at nobody.
5. **Paste both nameservers at your registrar.** In the registrar account, find the nameserver settings for the domain. Replace the old nameservers with the two Cloudflare ones, and save. Why: this is the step that hands DNS control to Cloudflare. Adding the domain in Cloudflare alone does not do it.
6. **Wait, then check Cloudflare says the domain is active.** The change can take minutes or hours to spread. Cloudflare usually emails you, and the dashboard shows the domain status. Why: chapter 9 cannot publish a hostname until Cloudflare controls DNS.
7. **Write the result in your notes.** Domain name, registrar, date you changed nameservers, and the date Cloudflare showed active. Why: during a later fault, this tells you where DNS lives.

Do not start chapter 9 until Cloudflare shows your domain as active. If it stays pending for a day, recheck the two nameserver addresses at the registrar, letter by letter, before changing anything else.

### Step 3: Make your SSH key pair

Run these on your laptop, not a server. Open the terminal app on your laptop. A terminal is the window where you type commands. On Windows, open Windows Terminal. On macOS or Linux, open Terminal. The commands work there, and in PowerShell, if the OpenSSH client is installed. OpenSSH provides the `ssh` and `ssh-keygen` commands. Two reading aids: the `~` sign means your home folder, so `~/.ssh/my-server` is the file `my-server` in the `.ssh` folder in your home folder. When a command asks for a passphrase, typing shows no letters. That is normal. Type it and press Enter.

First, check whether the key file already exists. Do not overwrite an old private key by accident.

```bash
ls ~/.ssh/my-server ~/.ssh/my-server.pub
```

Why: `ls` lists files. Existing files may be a key you already use. If `ls` says no such file, that is fine. That error is the answer you wanted before making a new key.

Warning: if the files exist and you do not know what they are, stop. An old private key may be the only key for another server. Choose a different name, such as `my-server-2026`, and use it in later steps.

Make a new key pair:

```bash
ssh-keygen -t ed25519 -C "my-server" -f ~/.ssh/my-server
```

Why: `-t ed25519` chooses a modern key type. `-C "my-server"` adds a label. `-f ~/.ssh/my-server` chooses the file name. The private key is `~/.ssh/my-server`. The public key is `~/.ssh/my-server.pub`.

The command asks for a passphrase, then asks for it again. Typing shows nothing either time. Set a passphrase and store it in your password manager. A passphrase protects the private key file. Why: if someone copies that file, the passphrase still blocks them. A key agent may remember it for your session. A key agent is a helper that holds unlocked keys.

Show the public key:

```bash
cat ~/.ssh/my-server.pub
```

Why: `cat` prints a file. Chapter 4 needs this public key line. Copy the whole line. If a file warns that it is a private key, you opened the wrong file. Never copy that one.

Check the private key permissions on macOS or Linux:

```bash
chmod 600 ~/.ssh/my-server
ls -l ~/.ssh/my-server ~/.ssh/my-server.pub
```

Why: `chmod 600` means only your laptop user can read or write the private key. SSH may refuse a key others can read. This `chmod` step is for macOS and Linux. On Windows, skip `chmod`. Keep the key in your own user folder, in a folder only your Windows account can open. Check: the file path should start with your own user folder, not a shared or public folder. If it sits in a shared place, move it into your user folder and use the new path in later steps.

Back up the private key safely, now while it is new. Copy `~/.ssh/my-server` to an encrypted place only you control, such as your password manager as a secure file, or an encrypted USB stick kept offline. Encrypted means scrambled so only the right passphrase can read it. Keep the passphrase in your password manager, not written beside the backup. Warning: never put the private key in chat, email, a screenshot, or a public repo. Why: if the laptop dies, this backup is how you keep the same key. If you skip it, chapter 14 shows the console route to add a new key instead.

### Step 4: Choose size, region, and order limits

1. **Write the starting size.** Use 2 GB of memory for Docker plus one app, or 4 GB for several apps. Why: memory is shared desk space.
2. **Write the region.** Pick one near you or most visitors, with the plan available. Why: distance adds delay.
3. **Write the address need.** Choose public IPv4 unless you know your network handles IPv6 well. Why: first login is simpler that way.
4. **Write the monthly limit.** Include tax, backup storage, domain cost, and any paid plan your use needs. Why: the order page total should match your plan, not surprise you after the first bill.
5. **Decide on paid add-ons now.** Read what backups, snapshots, monitoring, and support each do. Why: a snapshot is not a tested backup outside the server.

## Check it worked

Say yes to each line. Provider account has a unique password and multi-factor authentication. Recovery codes are offline. Needed Tailscale or Cloudflare accounts are ready. If you need a domain, Cloudflare shows it as active, or you have written the date you changed nameservers and know to wait. Private key is at `~/.ssh/my-server`, public key at `~/.ssh/my-server.pub`, and only the public part will be pasted. My note names size, region, address need, and monthly limit.

Run one last laptop check:

```bash
ssh-keygen -lf ~/.ssh/my-server.pub
```

Why: this prints the fingerprint, a short identity code for the key. Write it in your notes for comparison in chapter 4.

## If it fails

**The `ssh-keygen` command is not found.** Your laptop may not have the OpenSSH client installed, or you may be in the wrong terminal. On Windows, install the OpenSSH Client from the system optional features, then open a new terminal and try again. On macOS and Linux, check that you are using the normal terminal app. Do not download a random key tool from a search result. Use the tool that comes with your system or from the official OpenSSH project.

**You lost the recovery codes during setup.** Sign in while you still can, open the account security page, and make a fresh set. Store the new set offline before you close the page. Why now: making new codes is easy while you are signed in and hard after you are locked out.

**The plan you wanted is unavailable, IPv6 only, or smaller than your note.** Do not quietly accept the change. Go back to chapter 1, compare the first comfortable plan at another provider or region, and update your note. A low-cost server that cannot run your app is not a bargain.

## Undo it

Nothing is running on a server yet, so undo is simple. You may delete accounts you created by mistake, after checking that no domain, server, or billing item depends on them. You may delete the new key pair if you made it only for this guide and never used it:

```bash
rm ~/.ssh/my-server ~/.ssh/my-server.pub
```

Warning: only delete a private key when you are sure no server trusts its public key. If a server trusts it and you delete the private key, you may lock yourself out of that server. When in doubt, keep the key file and rename your note instead.

Next: [chapter 4, create the VPS](04-create-the-vps.md). You will choose Ubuntu 24.04 LTS, add the public key during creation, and prove the recovery console login before you need it.
