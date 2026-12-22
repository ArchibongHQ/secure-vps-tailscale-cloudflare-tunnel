# Chapter 7: Lock the corridor one way

![A private corridor between a laptop and a server. A green arrow points from the laptop to the server and is allowed. A red arrow points from the server back to the laptop and is blocked.](images/06-one-way-corridor.svg)

*Green arrow in is allowed. Red arrow back is blocked.*

## The plain idea

In chapter 6 you built the corridor. Right now every door inside it is open. A new tailnet starts with an allow-all policy. Policy means the written rules that decide which device may start a connection to which other device, and on which ports. A port is a numbered door for one kind of traffic. Example: SSH uses port 22, and the sample app in chapter 8 will use port 3000.

Allow-all means your laptop can reach the server, which you want. It also means the server can start connections to your laptop and phone, which you do not want, and any device added later can reach everything else on every port.

This chapter replaces allow-all with a short list of allowed paths. The list says one thing: your admin devices may reach the server on port 22 for SSH. Nothing else is allowed, not even the sample app port. Rules in this system only allow. Anything that is not allowed is denied. So the server gets no rule that lets it start a connection to your laptop or phone, and that silence is the lock.

Two ideas make the list easy to maintain. A group is a named list of people. Example: `group:admins` can hold just you at first, and a second trusted person later, without rewriting every rule. A tag is a role label on a device. Example: `tag:server` labels your VPS as a server, so rules follow the role, not whoever set the machine up. A tagged server is a thing with a job, not one of your personal devices.

The current recommended way to write these rules is called grants, as reported from secondary sources checked again on 22 December 2026, because the official Tailscale pages refused direct reads with an access denied response on both 21 and 22 December 2026. A grant names a source, a destination, and the allowed network access. Older examples online may use the older style. This guide uses grants. The exact syntax, console labels, tag steps, and key expiry steps in this chapter are reported, not proven on a fresh account. Confirm them against the official policy documentation on the day you act. The full example lives in `examples/tailscale-policy.hujson`. The policy below is that same policy, word for word in its rules and tests, with placeholders you replace. If the two ever differ, stop and check the current official test format before saving either one. The file format is called HuJSON. It is JSON with comments allowed, which is why lines starting with two slashes can explain each part.

> **The trap to avoid.** Deleting the rules section from the policy does not deny everything. It brings back the default allow-all policy. An empty policy file is an open corridor, not a locked one. If you ever want to start again, paste in the full policy below. Never save a policy with the grants removed and assume you are safe.

## Why we do this

Why lock the corridor one way? Because the server faces more danger than your laptop does. It runs apps, it stays on all day, and later chapters give it a public web address through a tunnel. If an app on the server is ever tricked or broken into, a one-way policy limits the damage. The attacker lands on the server and finds no allowed path back into your laptop or phone. Your devices can still reach in to fix things. That is the whole point.

Why allow only port 22? Because every allowed port is a door someone could knock on, and SSH is the only corridor service you need so far. Later, a private dashboard you open over Tailscale might need its own app port. Add that exact port, such as `tcp:3000`, as a second entry in the grant, and move `tag:server:3000` from deny to accept in the tests. Note that a grant does not publish an app by itself. The app still decides which address it listens on, and chapter 8 binds the sample app inside the server only.

Why write tests inside the policy? Because a policy you have not tested is a hope. Tests state paths which must work and paths which must fail, and they run when you save. Example: you may reach the server on port 22, written `tag:server:22`, and you may not reach it on ports 80, 443, 3000, or 8000, because no grant allows them. The second test states the headline promise in the other direction: the server, as a source, is denied to every destination this policy can name. Honest limit: the tests cannot name your laptop or phone as a destination, because admin devices carry no tag in this policy. So the exact server to laptop path rests on the live check in step 9, read together with the tests. That test format is reported from secondary sources checked again on 22 December 2026, because the official Tailscale pages refused direct reads with an access denied response on both 21 and 22 December 2026. If the policy editor rejects that shape, do not delete the idea. Check the current official test format and write the same accepts and denies in the form the editor accepts.

Why keep subnet routes and exit nodes off? A subnet route lets one device offer a whole home or office network to the tailnet. An exit node lets other devices send internet traffic out through that device. Both widen what a mistake can expose, and a first server needs neither. Turn one on later only as its own deliberate change, with its own rule and test.

Why think about key expiry now? Each device holds a key that proves it belongs in the tailnet. Keys can expire, which is good for a lost phone and awkward for a server nobody watches. If the server key expires, the corridor closes until someone signs the server in again, and by then the public doors may already be shut. Many owners turn expiry off for a server. The trade is plain: a key that never expires is convenient, and a stolen key stays useful until you revoke it. Either choice beats never looking at it.

A note on plans, stated carefully because groups can be limited by plan. This guide does not print plan limits as fixed facts, because they change. Read the current limits and terms at https://tailscale.com/pricing , and the policy examples at https://tailscale.com/docs/reference/examples/acls . Both links were checked on 21 December 2026. If your plan limits groups and the policy will not save, use the built-in owner identity named in the current official documentation as the source instead of `group:admins`. Keep the destination, ports, and tests the same.

## Do it

Keep a working SSH session open, and open a second terminal. Why: a wrong policy can cut off corridor SSH, and your open session plus still-open public SSH are how you recover. Do not close public SSH here. That is chapter 11.

**Warning before you save any policy:** read the whole policy once, out loud if that helps. Check three things. Your own sign-in identity is in `group:admins`. The destination is `tag:server`. Port 22 is in the allowed list. A policy missing any of those can lock you out of the corridor.

1. **Tag the server.** In the admin console machines list, find `my-server` and apply `tag:server`. Labels change, so check the official documentation if they differ. Why: the rules point at the tag, so the server must carry it first. If the console wants the tag owner defined first, save the policy in steps 2 to 5, then come back. The policy already defines the tag owner.
2. **Copy the example policy.** Open `examples/tailscale-policy.hujson`, or copy the policy below. Why: copying a reported shape, then checking it on the official page, is safer than typing syntax from memory.
3. **Replace the placeholders.** Replace `you@example.com` with the exact identity you sign in with. If you sign in with an email address, use that address. If you sign in with another account, such as a code host account, copy the identity exactly as the admin console shows it. Do not guess whether it is an email or a user name. Keep `tag:server` and `tcp:22` as they are. Why: a placeholder left in place either breaks the save or, worse, grants access to the wrong identity.
4. **Paste the policy into the admin console policy editor.** Why: the editor checks syntax and runs the tests on save, which a text file cannot do.
5. **Save, and read every warning.** Why: a warning about a failing test or an unknown identity is the system catching your mistake while you can still fix it. Fix warnings now, not after chapter 11.

Here is the full policy. It matches `examples/tailscale-policy.hujson`. Comments start with two slashes and explain each part.

```json
{
  // People who may administer the server. Replace the placeholder
  // with the exact identity you sign in with.
  "groups": {
    "group:admins": ["you@example.com"]
  },

  // Who may apply the server tag. Only the admins group.
  "tagOwners": {
    "tag:server": ["group:admins"]
  },

  // The only allowed path. Admin devices may reach the server
  // for SSH. There is no grant that lets the server start a
  // connection to a laptop or phone, so those are denied.
  // Add an app port here only for a private service you open
  // over Tailscale, and move it in the tests to match.
  "grants": [
    {
      "src": ["group:admins"],
      "dst": ["tag:server"],
      "ip": ["tcp:22"]
    }
  ],

  // Tests run when the policy is saved. Allowed paths must pass.
  // Paths with no grant must fail.
  "tests": [
    {
      "src": "group:admins",
      "accept": ["tag:server:22"],
      "deny": ["tag:server:80", "tag:server:443", "tag:server:3000", "tag:server:8000"]
    },
    {
      "src": "tag:server",
      "deny": ["tag:server:22", "tag:server:80", "tag:server:443", "tag:server:3000", "tag:server:8000"]
    }
  ]
}
```

6. **Check MagicDNS still works.** In the second terminal, run `ssh -i ~/.ssh/my-server youruser@my-server`. The `-i` part names your custom-named key file, as in chapter 6. Why: this proves the policy still lets you in by name, the path you will rely on after chapter 11. If the name fails but the private address works, revisit chapter 6. Policy controls connections and MagicDNS controls names, so a name fault is not a policy fault.
7. **Decide on server key expiry.** In the admin console server device settings, find key expiry and note what it shows. Either leave it on and write the renewal date in your notes and calendar, or turn it off for this server only and record that decision with the date. Why: an expired server key closes the corridor without asking. Leave expiry on for your laptop and phone, because those get lost.
8. **Confirm subnet routes and exit nodes are off.** In the admin console, check the server device settings and make sure no subnet routes are approved and the server is not offered or approved as an exit node. Also check that you did not add flags for either feature when you ran `tailscale up` in chapter 6. Why: both features widen the corridor beyond this guide's design, and off is the safe default for a first server.
9. **Check the reverse direction live, as extra evidence.** **The policy tests you saved are the main proof. This live check is extra, and it can mislead, so read its limits first.** A timeout can also happen when your laptop firewall drops traffic, when the laptop is asleep, or when the name resolves to something unexpected. An instant refusal can happen on an allowed path to a laptop with no SSH server listening. So neither result alone proves the policy.

   Stronger version, if you can: start a temporary listener on your laptop on a known port, for example with a simple tool you already trust, and confirm from the laptop itself that the listener is up. Then, from the server, try to connect to that listening port at your laptop name. If that attempt times out while the listener is confirmed up, and your laptop can still reach the server, that supports the one-way claim. Stop the listener when you finish.

   Simple version: note your laptop name in `tailscale status`. From the server, run `timeout 8 bash -c '</dev/tcp/YOUR-LAPTOP-NAME/22'; echo $?` with your laptop name in place of the placeholder. Reading the number: `124` means the attempt timed out, which is what a denied path often looks like. `0` means the connection opened, so the path is allowed. Stop and recheck the saved policy. `1` often means an instant refusal, which may mean the attempt reached a laptop with nothing listening on port 22, or a firewall refused it. It does not by itself prove the policy failed or passed. Why do this at all: it can catch a plainly open reverse path, the `0` case. Do not proceed to chapter 11 on a corridor that runs both ways, and do not let a timeout overrule a failing policy test.

## Check it worked

Four checks. First, the policy saved with no errors and no failing tests. Second, `ssh -i ~/.ssh/my-server youruser@my-server` still logs you in. Third, the server shows `tag:server`, your chosen key expiry setting, no approved subnet routes, and no exit node approval. Fourth, the saved policy tests pass in both directions, and step 9 found no open reverse path, while your laptop can still reach the server. If all four hold, the corridor is one way.

## If it fails

**You saved the policy and corridor SSH stopped working.** This looks like a timeout to `my-server`, while your open session still works. Do not close that session. Check that your exact identity is in `group:admins`, that the server carries `tag:server`, and that `tcp:22` is in the grant. Why: those three are the usual causes, in that order. Public SSH still works here, so you are inconvenienced, not locked out.

**The policy will not save.** Read the error word for word. Check for a missing comma, a forgotten placeholder, or an undefined tag owner. Why: the editor is strict on purpose. A policy that half-applies would be worse than one that refuses to save.

**A test fails.** Do not delete the test to silence the warning. Work out whether the grant or the test is wrong, and fix that one. Why: deleting the test removes the alarm, not the fire.

## Undo it

Undoing this chapter widens the policy, so do it only to recover from a mistake, then redo the chapter.

1. Open the policy editor in the admin console. Why: the policy lives there, not on the server, so that is where the fix happens.
2. Paste back the full policy from this chapter, with your placeholders replaced, and save it. Why: a known-good full policy is the safe resting state.
3. Never undo by deleting the grants section or emptying the file. Why: that restores allow-all, the exact state this chapter exists to remove.
4. If you must widen access briefly to recover, add one narrow grant for the one path you need, save it, recover, then remove that grant and save again. Why: a narrow temporary rule with a planned removal is controlled. Allow-all is not.
5. Retest SSH by name in the second terminal before you close anything. Why: recovery is only real when a fresh login works.

After a careless undo the corridor is allow-all again, and chapter 11 must not happen until this chapter is redone.

Next: [chapter 8, run one small app first](08-run-one-small-app.md), one small app inside the server only, and the Docker port trap.
