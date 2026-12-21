# Chapter 2: Three doors

![Decision tree with three doors. Only you on your own devices leads to Tailscale alone. Named people in a browser leads to Cloudflare Tunnel plus Cloudflare Access. Anyone on the internet leads to Cloudflare Tunnel plus the app's own login.](images/03-three-doors.svg)

*Three doors: only you, named people, or anyone. Pick before you install.*

## The plain idea

Your server is a house. Every app on it is a room. Before you build anything, decide who may enter each room. There are only three answers, and each answer needs a different door.

**Door 1: only you.** You reach the app from your own laptop or phone, and nobody else needs it. Example: a private dashboard that shows your server's health. Tailscale alone is enough. Tailscale is a private network between your own devices, like a corridor only your devices can use. The app never gets a public address at all.

**Door 2: named people in a browser.** A few known people need the app, and they should not have to install anything. Example: a family photo page, or a small team tool. Use a Cloudflare Tunnel to give the app a web address, and Cloudflare Access to check who is asking. Access is a bouncer. It checks identity before the app sees the visitor.

**Door 3: anyone.** The app is public on purpose. Example: your blog, or a product page. Use a Cloudflare Tunnel for the web address, and let the app's own login handle accounts. A public app still needs care. Strangers will find it, and some will try to break it.

One sentence to remember: **the tunnel is the road, not the lock.** A tunnel makes an app reachable. It does not decide who may use it. Chapter 9 builds the road. Chapter 10 adds the bouncer. Door 3 apps skip the bouncer and use their own login instead.

## Why we do this

Why decide now, before installing anything? Because the door decides the work. Door 1 needs no domain and no Cloudflare account. Door 2 needs both, plus an Access policy written before the app is published. Door 3 needs a domain and a Cloudflare account too, and the app hardened for strangers. Timing matters: if any app is Door 2 or Door 3, you need a domain you control, added to Cloudflare, before chapter 9. Chapter 3 starts that work early, because nameserver changes can take time to spread. Picking late means redoing steps. A serious mistake in this guide is publishing a private tool to the whole internet by accident. That happens when someone builds the road first and thinks about the lock later.

Why not put everything behind Door 2, just to be safe? Because every layer you add is a layer you must maintain. A private tool only you use gains nothing from a public web address, even a guarded one. Fewer doors, fewer mistakes.

Why not make everything public and rely on strong passwords? Because a login page that anyone can reach is a login page anyone can attack, all day, from anywhere. Door 1 and Door 2 apps never face that crowd.

## Do it

You need a pen, or a notes file. This chapter installs nothing.

1. **List your apps.** Write down each app you plan to run. One line each. Example: "notes app, health dashboard, blog". Why: you cannot choose doors for apps you have not named.
2. **Ask the first question for each app.** "Will anyone besides me ever open this?" If the answer is no, mark it Door 1. Why: Door 1 has fewer parts to maintain, so it is the default until a real need appears.
3. **Ask the second question for the rest.** "Can I name every person who needs it?" If yes, mark it Door 2, and write the names or email addresses beside it. Why: Access works from a list of named people, so you need the list before chapter 10, not during it.
4. **Mark what is left as Door 3.** If strangers are welcome, it is public. Write beside it how the app handles accounts: its own login, no login because it only shows public pages, or not sure yet. Why: "not sure yet" is a warning sign. A public app with accounts needs a real login system, and chapter 1 explains what that costs you in care.
5. **Check the admin tools.** Your server dashboard, database tools, and file manager are apps too. Mark them Door 1, or Door 2 at most. Never Door 3. Why: admin tools can change or delete everything. They should never face the street.
6. **Save the list.** Keep it with your server notes. You will use it in chapters 9, 10, and 11. Why: the list is your map. When you close the public doors in chapter 11, this list tells you what should still work, and for whom.

## Check it worked

Read your list out loud, one app at a time, in this shape: "The notes app is Door 2, for me and two named people." If every app fits that sentence, the chapter worked.

Two more checks. First, no admin tool is Door 3. Second, every Door 2 app has names written beside it. An empty names list means the app is really Door 1, or not ready yet.

## If it fails

**"I do not know who needs it yet."** That is normal. Mark it Door 1 for now. You can move an app to Door 2 or Door 3 later by adding a tunnel route. Moving the other way, after strangers have the address, is harder. Start private.

**"My app needs both: a public page and a private admin page."** Split it into two lines on your list. The public page is Door 3. The admin page is Door 1 or Door 2. Many apps support this split. If yours does not, keep the whole app at Door 2 and share access by name.

**"People need it, but they will not make accounts."** Then it is Door 3, and the app must be safe for strangers, or it should not be online yet. A shared password passed around in chat is not a door. It is a key under the mat.

## Undo it

Nothing was installed, so there is nothing to uninstall. Cross out the list and write a new one. Changing your mind here costs a minute. Changing your mind after chapter 9 costs an afternoon, which is why this chapter comes second and not ninth.

Next: [chapter 3, before you buy](03-before-you-buy.md). You will set up accounts, keys, recovery codes, and your domain in Cloudflare while nothing can break yet.
