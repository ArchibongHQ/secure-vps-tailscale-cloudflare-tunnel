# Chapter 10: Cloudflare Access, the bouncer

## Picture first

![Cloudflare Access stands between a visitor and a private app. A named visitor proves who they are and passes through the tunnel to the app, which still asks for its own login. A stranger is turned away before reaching the app.](images/10-the-bouncer.svg)

## The plain idea

In chapter 9, you built a road, or at least the tunnel that carries it. If you came here from the chapter 8 gate, you did chapter 9 steps 1 to 4 and published nothing private. That is the safe order. This chapter creates the bouncer first, then publishes the private hostname. Anyone who knows the address can travel down that road and reach the app. That is right for a public page. It is wrong for a private tool, such as your notes, your files, or an admin page.

Cloudflare Access is a bouncer standing on that road. Before a visitor reaches your app, Access asks the visitor to prove who they are. You write the guest list in advance. A person on the list gets through. Everyone else is turned away, and your app never sees them.

The order of the steps in this chapter is the whole point, so read it before you click anything. First you create the Access application and its Allow policy for the private hostname. Only after that do you publish the hostname through the tunnel. Done in this order, the private tool is never open to the public, not even for one minute while you finish setting up. Done in the other order, the tool sits open on the internet until you remember to protect it, and strangers scan new hostnames quickly.

One honest limit. Access reduces who can reach your app. It does not fix a weak app, a weak app password, or a mistake in your guest list. If you allow the wrong person, Access will politely let that person in.

## Why we do this

Why create Access before publishing the hostname? Because protection that arrives later leaves a gap. A private tool should be born protected, not protected as an afterthought.

Why name specific people in the policy? Because a rule that allows everyone with an email address is not a guest list. It is an open door with extra steps. Name the exact people, or the exact email addresses, that should get in.

Why keep the app's own login switched on as well? Because two different locks fail in two different ways. Access checks identity at the road. The app login checks identity inside the room. If one is misconfigured, the other still stands. Turning the app login off because Access exists removes a layer you already have for free.

Why check the Access token at your end too? When Access lets a visitor through, it attaches a signed token, like a stamped wristband. If nothing at your end checks the wristband, anything reaching your app by another path could walk in without one. The check is plain: the stamp must be real, the token must not have expired, and it must name your application. Cloudflare calls that name the audience tag.

## Do it

You need a private hostname that you have not published yet, for example `tool.example.com`. Use a name that is separate from the public sample app in chapter 9. If you already published the private tool by mistake, remove its tunnel route first, then start this chapter from step 1. Why: removing the road takes the tool off the internet while you add the bouncer.

You also need a private app that is separate from the public sample app, on its own port. If you do not have a private tool yet, stop after step 2. You will have the bouncer ready, and you can return when the tool exists. Do not publish a hostname to nothing, and do not borrow the public sample app for practice with real data. In this chapter the public hello page stays on `127.0.0.1:3000`, exactly as chapters 8 and 9 left it. The private tool in the example listens on `127.0.0.1:3001`. Port 3001 is only an example. Use the port your real private app listens on, as long as it is not the public app port.

Why the separate port matters: Access guards a hostname, not the app behind it. If the private tool and the public page were the same app on the same port, anyone could skip the bouncer by visiting the public hostname, `app.example.com`, and reach the private tool with no Access check at all. Every check in this chapter could pass and the tool would still be public. So the rule is one app, one hostname. Never point a private hostname and a public hostname at the same local address and call the private one protected.

If your private tool later takes over port 3000 from the sample app, delete the public tunnel route for `app.example.com` first. Then prove from a private browsing window that the public address no longer loads anything. Only after that proof may the tool hold real data on that port. Why in that order: the public road must be gone before private data moves in behind it.

### Step 1: Create the Access application first

In the Cloudflare dashboard, open the Zero Trust area, then find Access and its applications list. Zero Trust is Cloudflare's name for the part of the dashboard that checks identity before a visitor reaches an app. Dashboard labels change over time, so follow the meaning rather than hunting for exact words. Choose to add a self-hosted application. A self-hosted application is simply an app running on your own server, which is what you have.

Give the application a clear name, for example `Private tool`. Set its hostname to `tool.example.com`, using your real domain in place of `example.com`. Why the exact hostname matters: Access protects the name you type here. If the name here and the name you publish later differ by even one letter, the bouncer will guard an empty street while the real door stands open.

Do not publish anything in the tunnel yet. There is no road to the tool at this point, and that is deliberate.

### Step 2: Add an Allow policy with named people

Inside the new application, add a policy and set its action to Allow. An Allow policy is the guest list. Access denies everyone by default, which means a visitor gets in only when a policy says yes. That default is your friend. Leave it alone.

Add yourself first, using the exact email address or identity account you will sign in with. Then add each other person by their exact address. Why exact addresses: a rule that allows a whole email domain allows every person who has an address at that domain, including people you have never met. A domain rule is only sensible when you control that domain and know everyone on it.

Choose a session length that fits the tool. A session is how long a person stays signed in before Access asks again. For an admin tool, a day or less limits damage if a signed-in laptop is stolen. Pick on purpose, and note the choice.

Choose how people prove who they are. Access can work with sign-in services you already use, and it can email a one-time code. A one-time code is a short number sent to the person's email address, typed once, then useless. Whichever you choose, the rule is the same: the person must prove they control the address or account on your guest list.

Save the application and policy, then reread the hostname and guest list. This catches most mistakes while they are still free to fix.

### Step 3: Now publish the hostname through the tunnel

Warning: the next step publishes the hostname. Do it only after the Access application and guest list from steps 1 and 2 are saved, and only after the token check below has a clear answer.

First prove the private app answers on its own inside address. On the server, run:

```bash
curl http://127.0.0.1:3001
```

Why: this tests the private tool itself, with no tunnel and no Access involved. If it fails, the app is not listening on port 3001 yet. Fix the app first, or use the port it really listens on in every step below. Do not use port 3000 here. That is the public hello page, and publishing the private hostname to the public app would teach you the wrong shape and protect nothing private.

Now decide how the signed token will be checked at your end. There are two ways, and you need one of them working before you publish:

1. The route setting. If the tunnel route settings offer a Protect with Access option, turn it on and select the application you created in step 1. Why: this tells `cloudflared`, the tunnel program on your server, to check the signed token on every visit before passing it to the app. That is the wristband check from earlier, done for you. After saving, reopen the route settings and confirm the option still shows your application selected. Selected and saved is the proof. A tick you remember clicking is not.
2. The app itself. Some apps can check the token on their own. That check needs the application's audience tag, which is the name Access stamps into the token. You will find it in the Access application settings in the dashboard, in the part that shows application details for developers or token settings. Copy it from there into the app setting that asks for it. Dashboard labels change, so if you cannot find it, check the current official Access documentation for where the audience tag is shown on your screen.

Stop rule: if you cannot find the Protect with Access option, and your app cannot check the token itself, stop here. Do not publish the private hostname yet. Access alone, with no wristband check at your end, is not the setup this chapter promises. Keep using the tool from inside the server, for example through an SSH port forward as chapter 8 showed, and check the current official Access documentation for the option name on your screen. If you already published the route before reading this, remove the route now, then come back to this step. Why stop instead of publishing and fixing later: a published private tool with no token check can be reached by paths that never met the bouncer, and later has a way of becoming never.

Only now, with the bouncer in place and one token check chosen, go to your tunnel from chapter 9 and add a published application route. Set the subdomain to `tool`, choose your domain, and set the service address to the local address where the private app listens, for example:

```text
http://127.0.0.1:3001
```

Why `127.0.0.1` again: the app still listens inside the server only. The tunnel delivers approved visitors to that inside address. Nothing about the app's own listening address changes in this chapter. Why port 3001 and not 3000: 3000 is the public hello page from chapter 9. The private tool needs its own door inside the server, or the public hostname becomes a way around the bouncer.

### Step 4: Confirm the app login is still on

Open the private app's own settings and confirm its login is enabled, with a strong password or passkey for each account. A passkey is a sign-in key stored on your device, unlocked by your fingerprint, face, or device code, instead of a typed password. Why: Access decides who reaches the door. The app login decides who gets into the room. You want both decisions made, by two separate systems.

Remove any app account you do not recognise, and turn off open sign-up if the app offers it. Why: a private tool with public sign-up lets a stranger who somehow reaches it create their own account, which defeats the guest list.

### Step 5: Note the free plan limits, with the date

At the time this guide was checked, on 21 December 2026, Cloudflare's Zero Trust free plan covered up to 50 users and kept Access logs for up to 24 hours. Plans change, so treat those numbers as a dated snapshot, not a promise. Check the current limits on the official plans page before you rely on them: https://www.cloudflare.com/plans/zero-trust-services/

Why this matters: 50 named people is plenty for a personal tool. The short log window matters more, so check logs soon after anything looks wrong.

## Check it worked

Run four checks, in this order. Each one proves a different lock.

1. **The stranger check.** Open a private browsing window, or use a browser where you are not signed in, and visit `https://tool.example.com`. You should meet the Access sign-in page, not your app. Why a private window: your normal browser may already hold a signed-in session, which would hide a broken setup. If you see the app itself, stop and fix the order of your steps before going further.
2. **The guest check.** Sign in as yourself, using an address on the guest list. Access should let you through, and then the app should ask for its own login. Seeing two sign-ins in a row is success here, not a fault.
3. **The wrong guest check.** If you can, try signing in with an address that is not on the list. Access should refuse. Why test a refusal: a bouncer who lets everyone in looks exactly like a working bouncer until a stranger arrives.
4. **The other hostname check.** Visit every other hostname on this tunnel, starting with the public sample at `https://app.example.com`, in a private browsing window. You should see the public hello page there, and nothing private. Why this check exists: Access guards the private hostname only. If the private tool appears on any other hostname, that hostname is a way around the bouncer. Remove that route at once, then work out why both names pointed at the same app before publishing anything again.

Confirm the public sample from chapter 9 still loads without an Access prompt. If it now asks for sign-in, the application covers more hostnames than you meant.

## If it fails

**You reach the app with no Access prompt.** The bouncer is guarding the wrong name, or the route was published before the application existed. Compare the hostname in the Access application with the hostname in the tunnel route, letter by letter. If they differ, fix the Access application to match, then repeat the stranger check in a fresh private window. Why a fresh window: an old session can make a fixed setup still look broken, or a broken setup look fixed.

**Access refuses you, even though you are on the list.** You probably signed in with a different address from the one in the policy, for example a work address instead of a personal one. Read the policy, read the address you used, and make them match exactly. Why exact: Access compares strings, not intentions. It cannot know that two addresses belong to the same person.

**Access lets you through, then the app shows an error.** The road and the bouncer work, and the room is the problem. On the server, test the app directly:

```bash
curl http://127.0.0.1:3001
```

Why: this tests the private app with no tunnel and no Access involved. If it fails, fix the app first, using chapter 8. If it works, check the route's service address for a wrong port.

## Undo it

Undo in the reverse order of building, so the tool is never left published without protection.

1. Remove the published application route for `tool.example.com` from the tunnel. Why first: the road closes while the bouncer is still standing, so there is no unprotected minute. Confirm the address no longer loads your app.
2. Delete the Access application and its policy. Why second: with no road, the guest list guards nothing, and removing it keeps your account tidy and honest about what is protected.
3. Leave the app's own login switched on. Why: the app still exists on the server, reachable only from inside the server itself or through an SSH port forward, and its login is still doing useful work there. Note the exact shape: the app listens on loopback and the chapter 7 policy denies corridor traffic to its port, so Tailscale alone does not reach it. That is the design, not a fault.

After the undo, the private app runs inside the server as it did in chapter 8. The public sample app and its route are untouched.

Next: chapter 11, close the public doors. You will block unsolicited inbound traffic at the provider and on the server, then prove it from outside.
