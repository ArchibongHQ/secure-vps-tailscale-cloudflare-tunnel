# Chapter 6: Tailscale, your private corridor

![A house with a street door facing the public internet, a private corridor connecting only the owner's laptop and phone to the server room, and an outbound phone line from the house for a later chapter.](images/02-the-house.svg)

*The corridor runs from your devices into the house. There is no street entrance to it.*

## The plain idea

Your server already has a public address. Think of it as the street door of a house. Anyone on the internet can find that door and knock. In chapter 5 you made its lock strong, because only your SSH key can open it. SSH is the program you use to log in to the server and type commands from your laptop. A strong lock helps, but strangers can still knock all day.

Tailscale builds a second way in. It is a private network between your own devices. Your laptop, your phone, and your server each join that private network. They can then reach each other at private addresses that the rest of the internet cannot use. Think of it as a corridor that runs from your laptop straight into the house. There is no street entrance to the corridor. Only a device you signed in can use it.

Your private network has a name in Tailscale. It is called a tailnet. Example: your laptop, your phone, and a server called `my-server` can be the three devices in your tailnet. Nobody else is in it unless you invite them or sign in another device.

Each device gets a private address and, with a feature called MagicDNS, a stable name. MagicDNS means your devices can find each other by name inside the tailnet, so you type a name instead of memorising numbers. Example: `ssh -i ~/.ssh/my-server youruser@my-server`. Fixed names in this guide: the server is `my-server` and the admin user is `youruser`. Keep both exactly for your first server. They are real names to create, not placeholders. Why the key file is named in every login command: your key has a custom name, `my-server`, so your laptop will not offer it unless you name it with `-i`. Leaving it out gives permission denied, even when the corridor works.

One warning belongs here, before you install anything. A new tailnet starts with a policy that allows every device in it to reach every other device. Installing Tailscale alone does not isolate the server. That is why chapter 7 exists, and why you should do chapter 7 in the same sitting, before you invite anyone or add devices you do not control. This chapter builds the corridor. The next chapter locks it so traffic can only start from your side.

> **Two different doors that sound alike.**
>
> **Ordinary SSH over Tailscale** is the main path in this guide. It is the normal SSH server on your VPS, reached at its private Tailscale address or name, using the SSH key you already made.
>
> **Tailscale SSH** is a separate feature. It is switched on separately on the server. A separate part of the policy file governs it.
>
> A policy rule that allows `tcp:22` governs ordinary SSH. It does not by itself govern Tailscale SSH. Do not switch Tailscale SSH on in this chapter. If you ever want it, treat it as its own change, with its own policy rule and its own test.

## Why we do this

Why add a corridor at all, when key-only SSH already works? Because in chapter 11 you will close the public doors. After that, the street door will not answer strangers at all, and you still need a way in. The corridor is that way in. It also gives your phone a private path to the server, which is handy when your laptop is not with you.

Why install on your laptop and phone too? Because a corridor needs both ends. Each device you connect from must join the same tailnet. Names are easier to type than numbers, and the private address still matters as a backup test, so this chapter checks both.

Why read the install script before running it? Because a script you run with administrator rights can change anything on the server. Reading it first, or at least saving it and looking through it, is a basic habit for every install script, not only this one. The official documentation also describes a manual package repository install for people who prefer not to use a script. A package repository is a trusted shelf of programs that your system can install and update from. If you prefer that route, follow the current steps on the official Linux install page linked below, then rejoin this chapter at the sign-in step.

A note on evidence, stated carefully. The install command shape, the sign-in flow, the MagicDNS steps, and the admin console labels in this chapter are reported from secondary sources, checked again on 22 December 2026, because the official Tailscale pages refused direct reads with an access denied response on both 21 and 22 December 2026. Confirm each label on the official documentation on the day you act. If a label differs, follow the official page and note the difference.

A note on plans, stated carefully. Limits and terms can change, so this guide does not print them as fixed facts. Before you rely on a free plan, read the current limits and terms at https://tailscale.com/pricing , checked on 21 December 2026, and check whether your use counts as commercial use. The official documentation starts at https://tailscale.com/docs .

## Do it

Keep your current SSH session open for the whole chapter. Open a second terminal as well, and keep it ready. Why: if a step goes wrong, the session you already have is your way back in, and the second terminal is where you prove a new login works before you trust it.

**Warning before you start:** the sign-in step prints a web address on the server. That address is a key to join your tailnet. Open it only on your own laptop, and do not paste it into chat, email, or a screenshot. Anyone who opens it and signs in could add a device to your corridor.

1. **Download the official install script to a file.** In your SSH session on the server, run `curl -fsSL https://tailscale.com/install.sh -o /tmp/tailscale-install.sh`. Why: saving the script first means you can read it, instead of piping it straight into a shell sight unseen.
2. **Read the script.** Run `less /tmp/tailscale-install.sh` and page through it. Press `q` to leave. Why: you are about to run this with administrator rights, so you should see that it adds the Tailscale package source and installs the package, and nothing that surprises you. If anything looks wrong, stop and use the manual repository steps from the official documentation instead.
3. **Run the script.** Run `sh /tmp/tailscale-install.sh`. It may ask for your `youruser` password partway through, because the script asks for administrator rights itself when it needs them. That prompt is expected. Type the password and press Enter. Why: this installs the Tailscale program and its background service. The service is the part that keeps the corridor open after you log out and after a reboot.
4. **Check the program is there.** Run `tailscale version`. Why: a version number proves the install finished. An error here means the install failed, and there is no point signing in yet.
5. **Sign the server in, with the fixed name.** Run `sudo tailscale up --hostname=my-server`. Keep `my-server` exactly. Why: the name becomes the MagicDNS name you will type in every later command, so a fixed name saves mistakes. Do not add any other flags in this chapter. In particular, do not add flags for subnet routes or exit nodes. A subnet route offers a whole home or office network to the tailnet. An exit node sends other devices' internet traffic out through this server. Chapter 7 explains why both stay off.
6. **Open the sign-in address on your laptop.** The command prints a web address and waits. Open that address in your laptop browser and sign in with the account you chose in chapter 3, with multi-factor authentication on. Why: this proves to Tailscale that the server belongs in your tailnet. The command on the server finishes once you approve it.
7. **Install Tailscale on your laptop.** Get it from the official download page at https://tailscale.com/download , checked on 21 December 2026, and sign in with the same account. Why: the laptop is one end of the corridor, and the same account puts it in the same tailnet as the server.
8. **Install Tailscale on your phone.** Use the official app for your phone, and sign in with the same account. Why: your phone is your backup way in when your laptop is unavailable, and it is easier to set up now while everything is calm.
9. **Turn on MagicDNS if it is off.** In the Tailscale admin console, the website where you manage your tailnet, open the DNS settings and make sure MagicDNS is enabled. Why: without it, device names may not resolve. Dashboard labels change, so check the official documentation if they differ.
10. **List your devices on the server.** Run `tailscale status`. Why: you should see the server itself, your laptop, and your phone. A missing device means that device is not signed in to this tailnet yet.
11. **Note the server private address.** Run `tailscale ip -4`. Why: this prints the private address of the server inside the tailnet. Write it in your server notes. It is your backup if a name ever fails to resolve.
12. **Test SSH by name in the second terminal.** On your laptop, in the second terminal, run `ssh -i ~/.ssh/my-server youruser@my-server`. Why: this proves the corridor and MagicDNS work together, while your first session stays open in case they do not. The `-i ~/.ssh/my-server` part names your custom-named key file. Your laptop will not offer that key unless you name it.
13. **Test SSH by private address.** In the second terminal, log out of that test session, then run `ssh -i ~/.ssh/my-server youruser@100.x.y.z`, replacing the placeholder address `100.x.y.z` with the real address from step 11. The key file part stays exactly as written. Why: if the name test failed but this works, the corridor is fine and only the name lookup needs fixing. That split saves a lot of guessing.

Do not close the public SSH door yet. That happens in chapter 11, after the corridor policy is locked and an app is running. Closing it now would only remove your safety net.

## Check it worked

All four of these should be true.

First, `tailscale status` on the server lists the server, your laptop, and your phone. Second, `tailscale ip -4` prints one private address. Third, `ssh -i ~/.ssh/my-server youruser@my-server` from your laptop logs you in with your key and asks for no password. Fourth, `ssh -i ~/.ssh/my-server youruser@100.x.y.z` with the real private address also logs you in.

One more check matters. Run `systemctl is-enabled tailscaled` on the server. It should print `enabled`. Why: enabled means the corridor comes back by itself after a reboot. If it prints something else, run `sudo systemctl enable --now tailscaled`, then check again.

## If it fails

**The sign-in address expired or the command timed out.** This looks like an error on the server after you took too long in the browser. Run `sudo tailscale up --hostname=my-server` again and open the fresh address promptly. Why this works: each run makes a new sign-in address, and the old one is useless.

**Permission denied, but public login worked in chapter 5.** You probably left out the key file. Run the command again with `-i ~/.ssh/my-server` in it: `ssh -i ~/.ssh/my-server youruser@my-server`. Why: your key has a custom name, so your laptop does not offer it by itself. This fault looks like a corridor fault and is not one.

**The name does not resolve, but the private address works.** This looks like a message saying the host name could not be resolved when you type `ssh -i ~/.ssh/my-server youruser@my-server`. Check that MagicDNS is enabled in the admin console, confirm the exact device name there, and make sure Tailscale is connected on the laptop. Why: the corridor is already proven by the address test, so the fault is in name lookup, not in the connection.

**A device is missing from `tailscale status`.** This usually means that device signed in to a different account, or it is signed out. Open Tailscale on that device, check which account it shows, and sign in again with the same account as the server. Why: devices in different tailnets cannot see each other, even on the same laptop.

## Undo it

To reverse this chapter, sign the server out first, then remove the program. Keep a normal public SSH session open while you do it, because you are removing your private way in.

1. Run `sudo tailscale down` on the server. Why: this disconnects the corridor in an orderly way.
2. Run `sudo tailscale logout`. Why: this removes the server from your tailnet, so its private address and name stop working.
3. Remove the package with `sudo apt remove tailscale`, then run `sudo apt autoremove` if it offers leftover packages. Why: this takes the program off the server. Your normal SSH login is untouched. Note what this leaves behind: the Tailscale package repository entry and any local state files may stay. That is harmless clutter, not a working corridor, because you signed out first. Remove them only by the current official uninstall steps, if you want a fully clean machine.
4. In the admin console, delete the server device if it still appears. Why: a stale device entry invites confusion later, and a removed device cannot be reached by mistake.
5. Sign out on your laptop and phone if you are abandoning the setup. Why: signed-in devices in a tailnet you no longer use are clutter at best.

After this undo, the server is back to the end of chapter 5: key-only SSH on the public address, and no corridor. Nothing else in this guide works until the corridor exists again, so only undo it if you mean to stop or start over.

Next: [chapter 7, lock the corridor one way](07-lock-the-corridor.md). You will replace the allow-all starting policy with a one-way policy, so your devices can reach the server and the server cannot start connections back to your laptop or phone.
