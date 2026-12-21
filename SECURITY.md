# Security policy

This repository is a beginner guide, three example configs, and one read-only checker script. It runs no service and holds no user data. Security reports here are about harm a reader could suffer by following the guide, trusting an example, or running the checker.

## Supported versions

| Version | Supported |
|---|---|
| 0.1.x | Yes |
| Older than 0.1.0 | No, please update to the latest release |

## What counts as a security problem

- A step, in the order written, that exposes a reader's server, app, or private tool to the public internet, even briefly. The Access-before-publishing order is the clearest example.
- An example config that, copied as written with placeholders replaced, opens a public port, allows the server to start connections to the reader's devices, or leaks a secret.
- The checker changing anything, asking for sudo, printing a secret, token, private key, config contents, or device list, or reporting PASS for a state that is actually exposed.
- A real secret, token, key, address, or account detail anywhere in the repository or its history.
- A command that a reader could copy into a destructive result the chapter does not warn about before the step.

A weak app the reader chooses to run, a provider outage, or a limit in a free plan is not a security problem in this repository. The guide names those limits honestly, and an issue is the right place to improve the wording.

## How to report

Use GitHub private vulnerability reporting for this repository if it is enabled: open the Security tab and choose "Report a vulnerability". That keeps the detail private while a fix is prepared.

If private reporting is not available, open an issue that says only that you have a security report and which chapter, example, or script it concerns. Do not include exploit detail, a real secret, a real address, or a real hostname in a public issue. A maintainer will reply with a private route for the detail.

Never paste a real tunnel token, private key, or password into a report. If you believe a real secret was committed here, say which file and commit, without quoting the secret, and rotate that secret at once on your side. Rotation is the fix that protects you while the repository is cleaned.

## What happens next

1. The report is read and reproduced safely, with placeholders and stub tools where possible. No reader server is touched.
2. A confirmed problem is fixed at the cause: the step order, the example, or the checker logic, plus a test or a clearer warning that would have caught it.
3. The fix ships in a release with a changelog entry that names the affected chapter or file and what readers who already followed it should check or change.
4. Credit is given in the changelog if the reporter wants it.

## Honest limits

A clean checker run is a floor, not a certificate. The checker cannot see your provider firewall, cannot prove Tailscale isolation from the server, does not test Cloudflare Access, and does not judge your app. The chapters pair it with human tests for each of those, and those tests stay part of the system.
