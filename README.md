# Fathomline -- Chart Server

![banner](banner.jpeg)

**Difficulty: Noob tier.** The first box of **Fathomline**, a new
8-tier network-protocol-exploitation game -- a separate ladder from
[The Halcyon Protocol](https://github.com/A3lxq?tab=repositories&q=synnefo-)
series, telling one escalating security engagement against a regional
ferry/cargo shipping operator whose shoreside IT network and ships'
own operational-technology network were never properly segmented.

This box: anonymous FTP enumeration, discovering an unlisted-but-
reachable-by-name share, a leaked config-backup credential, a
restricted FTP share and SSH foothold via password reuse, and a
sudo/GTFOBins (`find`) privilege escalation. 10 real flags, no decoys.

> "This chart server is slated for decommission once the fleet's new
> routing platform goes live. Nobody's touched it in months." — see
> [`STORY.md`](STORY.md) for the full case file.

## Running it

This box is built and provisioned per-team by
[ctf-orchestrator](https://github.com/A3lxq/CTF-orchestrator) (Docker
or Kubernetes backend) -- this repo holds the box's own source
(`docker/Dockerfile`, `docker/entrypoint.sh`, the per-team
`CTF_SECRET`/HMAC flag scheme) which the orchestrator pulls in as a git
submodule under its own `boxes-src/fathomline-noob-chartserver/`.

To build and run it standalone for testing:
```bash
cd docker
docker build -t ctf-boxes/fathomline-noob-chartserver:latest .
docker run -d -e CTF_SECRET=<any-string> -e PASV_ADDRESS=<this-host's-reachable-address> \
    -p 21:21 -p 21100-21110:21100-21110 -p 22:22 \
    ctf-boxes/fathomline-noob-chartserver:latest
```

`PASV_ADDRESS` matters for FTP passive-mode data transfers to work
through NAT/port-mapping -- set it to whatever address the player's
FTP client can actually reach this container on (omit it only if the
container has a directly-routable address of its own).

## Flag format

`HLC{xxxxxxxxxx}` -- submit exactly as found.

## Rules

- No decoy flags: everything matching the flag format is real and counts.
- Some things in this box are honeypots -- red herrings that cost you time,
  not flags. Nothing shaped like a flag is fake.
- Don't attack this box over a shared or public network.

## More

- [`STORY.md`](STORY.md) -- the in-universe case file
