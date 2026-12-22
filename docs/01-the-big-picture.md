# Chapter 1: The big picture

![Two columns compare a hosted platform with your own VPS. On the platform side, the company patches the system, restarts the app, and handles much of the network. On the VPS side, you do those jobs, and in return you get a lower server bill and more control.](images/01-platform-vs-vps.svg)

*Platform flat versus your own small house: you do more jobs, and you pay less rent.*

![A house stands for your server. The street door is the public internet address. A private corridor labelled Tailscale connects your laptop and phone to the house. A phone line labelled Cloudflare Tunnel runs out of the house to Cloudflare, and visitors reach your app through that line instead of knocking on the street door.](images/02-the-house.svg)

*The house picture: corridor for you, phone line for visitors, street door shut.*

## The plain idea

A VPS is a virtual private server: a small computer in a data centre that you rent by the month. A data centre is a building full of computers, power, cooling, and network cables. You rent a slice of a machine, with your own system, files, and login.

Think of the server as a small house with a street address. Anyone on the internet can knock. Each open network port is a door or window. A port is a numbered entrance for one kind of traffic. Port 22 is normally for SSH, the secure way you log in and type commands. Port 443 is normally for secure web traffic.

A hosted platform is more like a serviced flat. You bring your app. The company patches the system, restarts the app, and handles the public web door and certificate. A certificate is the digital proof that lets a browser trust a secure web address. In return, you pay more as you grow and live by the platform rules.

A VPS gives you the whole small house for low rent. You save money and gain control. You also fix the locks and answer when something breaks at night.

This guide gives the house two safer ways in. Tailscale is your private corridor. It connects your own laptop and phone to the server, so you can manage it without leaving the street door open. Cloudflare Tunnel is an outbound phone line. Your server calls Cloudflare and keeps the line open. Visitors talk to Cloudflare, and Cloudflare sends the visit down the line your server opened. The server does not need to accept calls from the street.

That design reduces direct exposure. It does not make a weak app strong. If your public app has a bad login page, strangers can still reach that login page through the tunnel and attack it. If someone steals your provider account, they may still control the server. If you never install updates, old faults stay open. Closing public ports is a strong start. It is not a promise that nothing can go wrong.

## Why we do this

Why start here? The lowest-priced server is not always the lowest-cost choice once you add the rest. Real cost includes the server, a domain name if you need one, backup storage, paid plans, and your time. A domain name is what people type, such as `example.com`. A hostname is one address under it, such as `app.example.com`.

Why use a VPS at all? For one small app or a few quiet sites, it can cost much less than a platform. You also learn how the pieces fit together. A busy public service is different. It may need spare machines, scaling, and people who can respond when it fails. Scaling means adding capacity as demand grows. This guide is for a first server, not a large production service.

You may see large savings claims online. Treat them as claims, not audited facts, unless the writer shows the bills. The safer lesson is to review your own bills, use simple tools, and not rent capacity you do not need.

### What the server may cost

You do not need to memorise this table. Read the catch column first. Then check two providers in the Do it steps. The prices in this table were checked on 22 December 2026. Prices change, regions differ, and tax depends on provider and country. Warning: always check the official page before you buy, and read the final order total before you pay.

Two size words appear in the table. MiB and GiB are memory and storage sizes, close to MB and GB. For this guide, read 512 MiB as about half a gigabyte, and 1 GiB as about 1 GB. The small difference does not change your choice.

| Provider | Lowest-priced usable plan found | First comfortable plan for this guide | The catch to read first |
| --- | --- | --- | --- |
| Vultr | The official Vultr plans feed, read on 22 December 2026, listed 512 MB of memory at a monthly cost of 2.5 in two locations under a plan name ending in v6, and the same size at 3.5 in one location. A virtual CPU is a share of a processor. | The same feed listed 1 GB at 5 in most locations and 2 GB at 10. One region, sao, cost more: 7.5 for 1 GB and 15 for 2 GB. | The feed also had a zero-cost row that was not explained, so this guide does not recommend it or call 2.50 dollars the lowest price without that note. Reports say the prices are US dollars before tax and the 2.50 dollar plan is IPv6 only. IPv6 is the newer address system, and IPv6 only can make access harder. Check the [official Vultr plans feed](https://api.vultr.com/v2/plans) and pricing page for currency, tax, and address details before you buy. |
| AWS Lightsail | Official material checked listed an IPv6 only bundle from 3.50 US dollars. The smallest bundle with public IPv4 was 5 US dollars for 0.5 GB of memory, 2 virtual CPUs, and 20 GB of storage. | 7 US dollars for 1 GB of memory and 12 US dollars for 2 GB. | The headline price and IPv4 price are different plans. Check the [official Lightsail pricing page](https://aws.amazon.com/lightsail/pricing/) and [bundle guide](https://docs.aws.amazon.com/lightsail/latest/userguide/amazon-lightsail-bundles.html). |
| DigitalOcean | The official page checked listed 4 US dollars for 512 MiB of memory, 1 virtual CPU, and 10 GiB of storage. | 6 US dollars for 1 GiB of memory and 12 US dollars for 2 GiB. | Half a gigabyte is tight with Docker and an app. Docker runs an app in a sealed box with its needed parts. Check the [official Droplet pricing page](https://www.digitalocean.com/pricing/droplets). |
| Linode, now Akamai Cloud | The official plan feed, read on 22 December 2026, listed Nanode 1 GB at a monthly cost of 5.0, with 1 virtual CPU, 25 GB of disk, and 1 TB of transfer. Transfer is data moved in and out. | The 2 GB plan listed at 12.0 and the 4 GB plan at 24.0. Two regions cost more for the Nanode: 6.0 in id-cgk and 7.0 in br-gru. | Official Akamai pages read the same day say most Linodes created without a VPC have a single public IPv4 address, every Linode has an IPv6 address, taxes are collected for customers who are subject to them, and a powered off machine still bills until it is deleted. Reports say the prices are US dollars. Confirm currency and total on the [official Akamai Cloud pricing page](https://www.akamai.com/cloud/pricing) before you buy. |
| Hetzner | Official Hetzner pages read on 22 December 2026 listed the CX23 shape, 2 processors, 4 GB of memory, 40 GB of NVMe storage, and 20 TB of included traffic in Nuremberg and Helsinki, marked not available. | The CPX22 shape, 2 processors, 4 GB of memory, and 80 GB of storage, also carried a currently unavailable note that day. | Exact prices did not render on the official pages read, so treat these figures as reported, not proven: reports listed CX23 at 5.99 euros a month including a primary IPv4 address and excluding VAT, and CPX22 at 16.99 euros in Helsinki and 19.99 euros in Nuremberg excluding VAT. VAT is a sales tax in many countries. Do not treat an old price near 7 US dollars as current. Check availability, region, VAT, and total on the [official Hetzner cloud page](https://www.hetzner.com/cloud) before you plan around any Hetzner price. |

Our sizing advice: for Docker plus one small app, start near 2 GB of memory. Choose 4 GB for several apps or the optional dashboard in chapter 15. Smaller servers can work for a tiny test, but updates, Docker, and the app share that space. When memory runs out, programs slow down or stop.

Free tiers have limits and terms. Cloudflare Zero Trust free plan material checked on 22 December 2026 listed up to 50 users and log retention up to 24 hours. Logs are records of events. Check the [official plans page](https://www.cloudflare.com/plans/zero-trust-services/) before you rely on this. Reports described the Tailscale free Personal plan as generous for one person, with a non-commercial use limit. Check the official Tailscale pricing page, especially for business use.

### The honest total cost

Write the full monthly cost before you buy. Include the server, tax, the domain name spread over twelve months, backup storage outside the server, and any paid Tailscale or Cloudflare plan your use requires. Add a small amount for a second tiny server or snapshot when you practise restoring a backup. A snapshot is a saved copy of the server disk at one moment. It is useful, but chapter 12 explains why a snapshot alone is not a backup.

Then add your time. Setup may take a few focused hours the first time, spread over more than one sitting. Care takes a short check most weeks and a longer backup test each month. If your time is worth money, give it a number. For example, if the VPS saves 20 dollars a month but needs two extra hours of your time, and you value that time at 15 dollars an hour, the VPS is not cheaper for you. It may still be worth it for learning or control. Just name the real reason.

## Do it

This chapter buys nothing. You make a one page decision note.

1. **Write what you will run.** Name each app in one line. Why: a private tool and a public shop need different doors and care.
2. **Write who must reach each app.** Use plain words: only me, three named people, or anyone. Why: chapter 2 turns this into a door choice.
3. **Pick a starting size.** Write 2 GB of memory as the normal starting point, or 4 GB if you already know you want several apps. Why: buying too small can waste an evening on slow updates and memory errors.
4. **Price two providers.** On official pages, write plan, region, currency, tax, address type, and final total. Why: headline prices hide catches.
5. **Add the other costs.** Write the domain cost, backup storage, any paid plan you may need, and your setup and monthly care time. Why: the server rent is only one part of the bill.
6. **Write your stop rule.** For example, use a platform if the app must never go down or needs support you cannot provide. Why: do not force a small server into the wrong job.
7. **Save the note.** Keep it where you will find it during setup. Why: later chapters need these choices.

## Check it worked

Read your note out loud. You should be able to name the apps, who needs access, starting size, monthly cost with tax and backups, setup and monthly time, and your stop rule. If a line is blank, fill it now. A blank becomes a rushed purchase later.

## If it fails

**The lowest-priced plan looks perfect, but it is IPv6 only or has very little memory.** Do not force it to fit. Compare the first comfortable plan instead. A server that cannot run updates and your app at the same time will teach you frustration, not server care.

**The total cost is higher than a platform once you add your time.** That is a valid result. Use the platform, or run the VPS as a learning project with a small budget. Do not call it a saving if your own numbers say otherwise.

**You want the guide to promise that the server will be safe.** No honest guide can promise that. This guide reduces direct exposure, limits who can reach private tools, and teaches updates, backups, and recovery. Your app, your accounts, and your habits still matter every week.

## Undo it

Nothing was bought or installed. Delete the note or keep it for later. If you already bought a server, keep the receipt and login safe, and do chapter 2 before publishing anything. You can delete the server later after checking billing rules.

Next: [chapter 2, three doors](02-three-doors.md). You will decide who may reach each app before you install anything.
