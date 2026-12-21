# Examples

Three small config files, one for each moving part of the setup. Every value is a placeholder. Copy the shape, replace the placeholders with your own, and keep real credentials out of version control.

Read the matching chapter before you use a file. The chapter explains why each line exists, what to check after saving it, and how to undo it. A config copied without its chapter is how beginners lock themselves out.

## tailscale-policy.hujson

Chapter 7, lock the corridor one way.

This is the Tailscale access control policy in HuJSON format, which is JSON with comments and trailing commas. It defines one group, `group:admins`, one role tag, `tag:server`, and one grant: your devices may start SSH connections to tagged servers on TCP port 22, and nothing else is allowed. Rules only allow, so the absence of a grant with the server as the source is what stops the server starting connections back to your laptop or phone.

Replace `you@example.com` with the account email you sign in with, tag your server as chapter 7 describes, keep a second way in open, and run the policy tests in the admin console before you trust it. The tests in the file assert three things: the allowed SSH path works, common app and dashboard ports stay denied to admins, and the server as a source is denied in the reverse direction to every destination the policy can name. One honest limit is written in the file itself. The tests cannot name your laptop as a destination, because admin devices carry no tag in this policy, so the exact server-to-laptop path is covered by the live check in chapter 7, not by these tests. Trust neither proof alone.

Two warnings from the file are worth repeating here. Deleting the grants section brings back the default allow-all policy instead of denying everything. And this grant covers ordinary SSH with your normal keys. Tailscale SSH is a separate feature with its own policy section, and this file does not enable it.

Check the current grants syntax and test format against the official Tailscale access control documentation before saving. Policy syntax and console labels change.

## docker-compose.yml

Chapter 8, run one small app first.

This runs a tiny hello app with Docker Compose. The port is published as `127.0.0.1:3000:8080`, so the app listens inside the server only and the tunnel connector can reach it while the street cannot. A bare `3000:8080` would listen on every address, and Docker published ports can bypass the host firewall. That trap is the main lesson of the chapter.

The container runs as a non-root user, drops Linux capabilities, cannot gain new privileges, restarts after a reboot, and keeps its data in a named volume called `app-data`. A volume on the same server is not a backup. Chapter 12 covers copying data outside the server and proving a restore.

Start it from this folder with `sudo docker compose up -d`, check it on the server with `curl http://127.0.0.1:3000`, and stop it with `sudo docker compose down`. The `sudo` is deliberate. Chapter 8 told you not to join the `docker` group, so Docker commands carry `sudo` throughout this guide. When you replace the hello app with your own app, keep the same shape: loopback bind, non-root user, restart policy, named volume for data, and no published port at all for services that only talk to each other.

## cloudflared-config.yml

Chapter 9, Cloudflare Tunnel, with chapter 10 for private tools.

This is the locally managed tunnel shape, where ingress rules live in a file on the server. It maps `app.example.com` to `http://127.0.0.1:3000`, which matches the Compose example, and ends with a catch-all rule that returns 404 for any other hostname. The catch-all rule must stay last.

The guide main path teaches the remotely managed dashboard flow, because each setting is visible. Treat this file as a reference shape for the locally managed route. The guide does not teach that route step by step, so check the current official commands before using it, and do not mix the two flows in one set of steps.

Replace the tunnel identifier placeholder, the credentials file path, and the example hostname with your own. The credentials file is a password in file form. It stays on the server with tight permissions and never enters version control, a screenshot, a ticket, or a chat. The repository ignore rules already cover the usual credential file shapes, and you should still check `git status` before every commit.

For a private tool, order matters more than syntax. Create the Cloudflare Access application and its Allow policy first, chapter 10, and only then publish the hostname. A published hostname with no Access policy is open to everyone who finds the address, and the app's own login stays switched on as the second guard.

One app, one hostname. The public sample in this file points at `http://127.0.0.1:3000`. A private tool needs its own app on its own port, for example `http://127.0.0.1:3001`, behind its own hostname. Access guards a hostname, not the app behind it. If a private tool ever shares the public app address, anyone can skip the bouncer by visiting the public hostname, and every Access check still passes. If a private tool takes over port 3000, delete the public route first and prove the public address is dead before the tool holds real data.

## What never belongs in these files

- A real tunnel token or credentials file.
- A private SSH key, a password, or recovery codes.
- Your real server address, tailnet device names, or account email in a public copy.
- A port opened to every address because it was easier. If a line looks like a shortcut around a chapter, it is a bug. Report it through the security route in the repository root.
