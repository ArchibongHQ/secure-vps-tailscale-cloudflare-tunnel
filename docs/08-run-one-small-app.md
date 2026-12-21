# Chapter 8: Run one small app first

![A house with one room inside it labelled 127.0.0.1, reachable only from inside the house, and a window facing the street labelled 0.0.0.0, reachable from outside.](images/07-inside-vs-street.svg)

*Inside room `127.0.0.1` versus street window `0.0.0.0`.*

![A published Docker port stepping around the host firewall fence, showing that Docker port rules can bypass the host firewall.](images/08-docker-port-trap.svg)

*A published Docker port can step around the host firewall fence.*

## The plain idea

Before you publish anything, run one tiny app and prove you control where it listens. Listening means a program waits for connections on an address and a port. The address decides who can reach it. The port decides which program answers.

Two addresses matter in this chapter. The address `127.0.0.1` is called loopback. It means this machine only. A program listening on `127.0.0.1` can be reached from the server itself, and from nowhere else. Think of a room inside the house with no street window. The address `0.0.0.0` means every network address the machine has, including the public one. Think of a window facing the street. Anyone who can reach the machine can try that window.

The sample app is a tiny hello page served by nginx, a common web server program, in its unprivileged variant. Unprivileged means it is built to run without administrator power inside the container. You will add a marker file to its data volume, so you can prove data survives a restart. A volume is storage Docker manages outside the container box. The app runs in Docker, which runs programs in containers. A container is a boxed-up program with its own files and settings, separated from the rest of the server. Docker Compose starts containers from a written recipe file, so the setup is repeatable instead of typed from memory.

The recipe binds the app to `127.0.0.1:3000` on the server: loopback address, port 3000. Inside its container, nginx listens on port 8080. Docker publishes that container port on the server loopback address only. So the server can open `http://127.0.0.1:3000`, and the street cannot. Later, the Cloudflare Tunnel program on the same server will fetch the app from that inside address. The tunnel comes to the app. The app never faces the street.

> **The Docker port trap.** Docker warns in its official documentation that ports published by Docker can bypass the host firewall rules, including ufw. Ufw is the simple firewall tool on Ubuntu. So a published Docker port can be reachable from the internet even when your firewall says it should not be. The safe habit is simple. Publish a port only when something must reach it, bind it to `127.0.0.1` when only the server itself needs it, and publish no port at all for services that only talk to each other. Then check what is actually listening, every time. Chapter 11 closes the public doors, and this trap is one reason that chapter ends with tests instead of trust. Source: official Docker documentation at https://docs.docker.com/engine/install/ubuntu/ and https://docs.docker.com/engine/network/port-publishing/ , checked on 21 December 2026.

## Why we do this

Why a toy app first? Because it cannot hurt you while you learn. If the binding is wrong, a hello page is exposed, and you fix it. The same mistake with your real app could expose real data. Learn on the toy, then repeat the pattern.

Why run the app as a limited user? Because programs should hold only the power they need. A limited user cannot rewrite system files or read other users files. If the app is ever tricked, damage stops at what that small user can touch. The recipe also drops extra Linux powers, called capabilities, and forbids gaining new privileges. Keep those settings when you adapt the recipe.

Why store data in a named volume? Because containers are disposable, and data must not be. The recipe mounts a volume called `app-data` where nginx serves its pages. Delete the container and the volume remains. That habit prevents deleting an app and its data in one command. A volume on the same server is not a backup by itself, as chapter 12 explains.

Why set the app to restart by itself? Because servers reboot for updates while you are not watching. The setting `restart: unless-stopped` means Docker starts the app again after a reboot or crash, unless you stopped it on purpose. It makes the chapter 5 reboot window boring instead of scary.

Why check listening sockets yourself? A socket is one listening endpoint, an address plus a port. The recipe says what should listen. The check proves what does listen. Those differ exactly when a mistake matters.

## Do it

Keep your SSH session open and open a second terminal. Why: you will reboot the server to prove the app returns, and you want a spare terminal ready.

**Warning before you install Docker:** do not add your user to the `docker` group to save typing `sudo`. Anyone who can command Docker can take over the server, because Docker runs with administrator power. Use `sudo` for Docker commands in this guide. The small annoyance is the protection.

1. **Install Docker Engine and the Compose plugin, inside this fence.** Open the current official Ubuntu steps at https://docs.docker.com/engine/install/ubuntu/ , checked on 21 December 2026. Do only the section for the package repository method. A package repository is a trusted shelf of programs your system can install and update from. Skip any step, on that page or any page it links to, that adds your user to the `docker` group. Skip optional post-install steps that weaken the `sudo` rule above. Read any command before you run it, as in chapter 6. Why this method: the official repository gives current versions and normal updates, and stays correct for your Ubuntu release. Come back here when the install commands finish. The next step is your rejoin check. Do not continue to the app steps until it passes.
2. **Rejoin check: both tools answer, and the version is new enough.** Run `sudo docker --version` and `sudo docker compose version`. Why: two version numbers prove the engine and the Compose plugin are both present. Compose as two words, `docker compose`, is the current plugin form. Also read the Docker version number. Use version 28.0.0 or newer. Why: reports checked on 21 December 2026 said older Docker releases could expose loopback-published ports to the same local network segment, which is the exact binding this chapter relies on. If your version is older, update Docker by the official steps before continuing.
3. **Check Docker starts at boot.** Run `systemctl is-enabled docker`. It should print `enabled`. If it does not, run `sudo systemctl enable --now docker`. Why: the app restart setting only helps if Docker itself comes back after a reboot.
4. **Make the app folder.** Run `mkdir -p ~/hello-app` and then `cd ~/hello-app`. Why: one folder holds the recipe, so backup and undo later are simple. The data lives in the named volume, not in this folder.
5. **Put the recipe file on the server.** You are in `~/hello-app` on the server. Pick one of these three ways. All three give the same recipe.

   Way A, paste it here. Create the file with the block below, exactly as printed. Copy the whole block, including the first and last lines. The word `EOF` marks the end.

   Type `cat > docker-compose.yml <<'EOF'` and press Enter. Then paste the recipe lines from the block under this step, then a line with only `EOF`, and press Enter. Why: this needs nothing copied from your laptop, so it cannot fail on a missing file.

   Way B, clone the guide on the server. A clone is a copy of the guide folder. Run `git clone https://github.com/ArchibongHQ/secure-vps-tailscale-cloudflare-tunnel.git ~/secure-vps-guide`, then `cp ~/secure-vps-guide/examples/docker-compose.yml ~/hello-app/docker-compose.yml`. Why: you also get the checker script on the server, which chapter 13 needs. If `git` is not installed, use Way A instead of installing tools for this one file.

   Way C, copy from your laptop. If you cloned this guide on your laptop, run this on your laptop, in the guide folder: `scp -i ~/.ssh/my-server examples/docker-compose.yml youruser@my-server:~/hello-app/docker-compose.yml`. The `scp` command copies a file over SSH. The `-i` part names your custom-named key file. Why: the file on the server then matches the file you read.

   Whichever way you chose, prove the file arrived: run `ls -l docker-compose.yml` and `head -n 5 docker-compose.yml` in `~/hello-app`. Why: the recipe is the written record of how the app runs, so a rebuild later is one command, not archaeology. Pin and update image versions deliberately, and check the current image documentation before you rely on a tag for a real app. An image is the packaged app Docker downloads.

```yaml
services:
  hello-app:
    image: nginxinc/nginx-unprivileged:stable-alpine
    container_name: hello-app
    restart: unless-stopped
    user: "101:101"
    ports:
      - "127.0.0.1:3000:8080"
    volumes:
      - app-data:/usr/share/nginx/html
    read_only: true
    tmpfs:
      - /tmp
    cap_drop:
      - ALL
    security_opt:
      - no-new-privileges:true
    healthcheck:
      test: ["CMD", "wget", "-q", "-O", "/dev/null", "http://127.0.0.1:8080/"]
      interval: 30s
      timeout: 5s
      retries: 3
      start_period: 10s

volumes:
  app-data:
```

Read the port line slowly, because it carries the chapter. `"127.0.0.1:3000:8080"` means server loopback address, server port 3000, container port 8080. A bare `"3000:8080"` would publish on every server address, including the public one, and the firewall might not save you. That missing first part is the trap.

The other lines, in plain words:

- `user: "101:101"` runs the app as a limited user inside the container, not as administrator.
- `read_only: true` makes the container file system read-only, so the app cannot rewrite its own program files.
- `tmpfs: - /tmp` gives it one small temporary writable folder in memory, for scratch files.
- `cap_drop: - ALL` drops extra Linux powers, called capabilities, that this app does not need.
- `security_opt: - no-new-privileges:true` forbids the app gaining new privileges while it runs.
- The healthcheck asks the app for its own page every 30 seconds, so Docker can report whether it is truly answering.

6. **Start the app.** Run `sudo docker compose up -d`. Why: the `-d` flag runs it in the background, so it keeps serving after you log out. The first run downloads the nginx image, which can take a minute.
7. **Look at the app from inside the server.** Run `curl http://127.0.0.1:3000`. Why: this proves the app serves on loopback. You should see the nginx welcome page. Then write a marker into the volume with `sudo docker compose exec hello-app sh -c 'echo hello-from-the-volume > /usr/share/nginx/html/marker.txt'`. That command runs one small command inside the app box to write a test file. The `exec` part means run inside the running container. The `sh -c` part runs the quoted text as a shell command. Then run `curl http://127.0.0.1:3000/marker.txt`. Why: the marker proves the volume is writable by the limited user and gives you something to check after the reboot.
8. **Check what is actually listening.** Run `sudo ss -tlnp | grep 3000`. Why: `ss` lists listening sockets, and this is the ground truth. You want `127.0.0.1:3000`. If you see `0.0.0.0:3000` or `[::]:3000`, stop and fix the port line first, because the app faces every address.
9. **Check the street cannot reach it, and know what this check cannot prove.** From your laptop, try `curl --connect-timeout 5 http://YOUR-SERVER-PUBLIC-ADDRESS:3000`, replacing the placeholder with your public address. It should fail. Try `curl --connect-timeout 5 http://my-server:3000` too. That should also fail, because loopback means this machine only. Why: failures from outside plus success from inside is the shape chapter 9 needs. Honest limit: the chapter 4 temporary firewall already blocks port 3000 from your laptop, so the public failure is partly masked. It does not by itself prove the binding. The listening check in step 8, showing `127.0.0.1:3000`, is the real proof here. Chapter 11 repeats the street test after the public doors are closed on purpose. The chapter 7 policy also denies corridor traffic to port 3000, and the app is not listening on the corridor address either. Permission and listening are separate halves, and both are closed here.
10. **Optional: reach it through SSH for a browser view.** Skip this step if you do not want it. The chapter has not failed without it. On your laptop, run `ssh -i ~/.ssh/my-server -L 3000:127.0.0.1:3000 youruser@my-server`, then open `http://127.0.0.1:3000` in your browser. Why: this forwards one port through your encrypted SSH login, so you can view inside-only apps without publishing them. That terminal stays occupied while the forward runs. That is normal. Press Control and C in that terminal to end the forward.

**Warning before the reboot test:** save any work on the server, and make sure you know how to open your provider recovery console from chapter 4. A reboot should be boring, and the console is there for the day it is not.

11. **Reboot and prove the app returns.** Run `sudo reboot`. Wait a minute, log in again through Tailscale in the second terminal, then run `curl http://127.0.0.1:3000` and `sudo docker compose ps` from `~/hello-app`. Why: this proves the whole chain, Docker at boot, the restart setting, and the volume, because `curl http://127.0.0.1:3000/marker.txt` should still print your marker.

## Check it worked

Five checks. First, `curl http://127.0.0.1:3000` on the server prints the nginx welcome page. Second, the marker file still answers after the reboot, which proves the volume persisted. Third, `sudo ss -tlnp | grep 3000` shows `127.0.0.1:3000` and no `0.0.0.0:3000` line for this app. Fourth, connections to port 3000 from your laptop, by public address and by Tailscale name, both fail. Fifth, `sudo docker compose ps` shows the hello-app service running and healthy after the reboot.

## If it fails

**The page does not answer on loopback.** This looks like a connection refused message from `curl`. Run `sudo docker compose ps` and `sudo docker compose logs` in `~/hello-app`. Why: the logs usually name the fault. If the marker write failed, check that the recipe still has the `app-data` volume and the `101:101` user, exactly as in the example file.

**The listening check shows `0.0.0.0:3000`.** This means the port line lost its loopback part, or another program owns the port. Stop the app with `sudo docker compose down`, fix the port line to `"127.0.0.1:3000:8080"`, start it again, and repeat the check. Why: until the check shows loopback only, treat the app as public, because Docker published ports can bypass the host firewall.

**The app did not return after reboot.** Check `systemctl is-enabled docker`, then `sudo docker compose ps`. Why: either Docker did not start at boot, or the container stopped. Start it with `sudo docker compose up -d`, fix the boot setting, and repeat the reboot test once. A restart promise you have not tested is not a promise.

## Undo it

1. In `~/hello-app`, run `sudo docker compose down`. Why: this stops and removes the container and its network. The `app-data` volume and your marker stay on the server.
2. Check the port is closed with `sudo ss -tlnp | grep 3000`. It should print nothing. Why: undo is only real when nothing listens.
3. If you want the data gone too, run `sudo docker compose down -v` instead in step 1, then delete the folder with `rm -rf ~/hello-app`. Why: the `-v` flag deletes the named volume, and the folder delete removes the recipe. There is no recycle bin, so read both twice before you press Enter. Never add `-v` to a real app by habit.
4. Leave Docker installed unless you are abandoning the guide. Why: later chapters use it. If you do remove it, follow the official Docker uninstall steps and decide what happens to stored images and volumes.

After this undo, no app runs and no app port listens. The corridor and SSH are unchanged.

Next, with a gate. If your real app is private (Door 2), follow this safe order and do not publish the private tool yet. First do chapter 9 steps 1 to 4 only, which install the tunnel and prove it healthy while publishing nothing private. Skip the chapter 9 publishing step for the private tool. Then do [chapter 10, Cloudflare Access](10-cloudflare-access.md) steps 1 to 3, which create the bouncer first and only then publish the private hostname. The bouncer comes before the road is opened to the private tool. If you are only publishing the public sample hello page (Door 3 shape), go to [chapter 9, Cloudflare Tunnel](09-cloudflare-tunnel.md), where the server phones Cloudflare so visitors can reach this inside-only app with no public inbound ports open. Chapter 9 alone makes an app reachable by anyone who knows the address. Never point it at a private tool before chapter 10.
