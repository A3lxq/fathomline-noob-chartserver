#!/usr/bin/env bash
# remote-provision.sh — runs INSIDE the guest (invoked by provision.sh
# over SSH as ctfbuilder, with sudo). Native build: real vsftpd +
# openssh-server, no Docker anywhere -- a direct translation of this
# same box's own docker/entrypoint.sh. Idempotent.
#
# Flags are STATIC (same convention as every other box's VM on this
# platform): derived once from a fixed release secret at provisioning
# time, baked into this image -- not per-deployment-secret like the
# Docker build. Reuses the box's own real flags/generate_flags.py
# verbatim (scp'd in by provision.sh), so there's exactly one place
# the HMAC formula lives, not two.
set -euo pipefail

: "${RELEASE_SECRET:?RELEASE_SECRET must be passed in (never hardcode it here -- this script is public)}"
export CTF_SECRET="$RELEASE_SECRET"
SVC_PASSWORD="Fathom2024!"  # fixed/narrative -- discoverable via the leaked config backup, same for every team by design (matches the Docker build exactly)

flag() { python3 /tmp/generate_flags.py "$1"; }

echo "[*] Initializing Fathomline Chart & Manual Distribution Server..."

echo "== vsftpd configuration =="
sudo tee /etc/vsftpd.conf >/dev/null <<'EOF'
listen=YES
listen_ipv6=NO

ftpd_banner=Fathomline Shipping -- Chart & Manual Distribution. Public charts: cd charts

anonymous_enable=YES
anon_root=/srv/ftp
no_anon_password=YES
anon_upload_enable=NO
anon_mkdir_write_enable=NO
anon_other_write_enable=NO
dirmessage_enable=YES

local_enable=YES
write_enable=NO
chroot_local_user=YES
allow_writeable_chroot=YES

pasv_enable=YES
pasv_min_port=21100
pasv_max_port=21110

xferlog_enable=NO
log_ftp_protocol=NO
dual_log_enable=NO

seccomp_sandbox=NO
EOF

sudo mkdir -p /var/run/vsftpd/empty

echo "== svc_charts account (also the restricted-FTP account, and the SSH foothold) =="
sudo id -u svc_charts >/dev/null 2>&1 || sudo useradd -m -s /bin/bash svc_charts
echo "svc_charts:${SVC_PASSWORD}" | sudo chpasswd

echo "== FTP content, flags substituted in place =="
sudo mkdir -p /srv/ftp/charts /srv/ftp/archive

sudo tee /srv/ftp/charts/welcome.txt >/dev/null <<EOF
====================================================================
FATHOMLINE SHIPPING -- Chart & Manual Distribution Server
====================================================================
Welcome. This anonymous FTP share carries nautical chart updates and
vessel manuals for every ship in the fleet. Open to anyone on the
engagement network -- no login needed for this directory.

Recon flag: $(flag 1)

If you're here for the security assessment: start by looking around.
Not everything on this server is listed in the directory you landed
in.
====================================================================
EOF

sudo tee /srv/ftp/charts/vessel_roster.txt >/dev/null <<EOF
FATHOMLINE SHIPPING -- Vessel & Maintenance Contact Roster
============================================================
Vessel              Contact (username)
------------------------------------------------------------
MV Kestrel Reach     j.okonkwo
MV Saltbound          r.fennimore
MV Gray Tideway       svc_charts
MV Harrow's Pride      d.ibarra
Shore Ops (shared)     svc_ops

Directory flag: $(flag 2)

Note from IT: old config backups from the chart-server migration live
on the "archive" share. It's not shown when you list this server's
root -- connect to it directly by name.
EOF

sudo tee /srv/ftp/archive/readme.txt >/dev/null <<EOF
Fathomline IT -- Chart-Server Migration Archive
================================================
Not shown when you list the FTP root -- this directory holds old
configuration backups from last year's chart-server migration that
nobody ever cleaned up.

Archive flag: $(flag 3)

See backup_svc_charts.cfg.bak if you need the old maintenance service
account details (it was never rotated after the backup was taken).
EOF

sudo tee /srv/ftp/archive/backup_svc_charts.cfg.bak >/dev/null <<EOF
# chart-server-maintenance.cfg -- last known-good backup before migration
# $(flag 4)
[service]
account = svc_charts
# TODO: rotate before go-live. Nobody ever did.
password = ${SVC_PASSWORD}
notes = Also used for this account's own interactive login on the
        chart server itself, and for FTP access to the restricted
        engineering share -- against policy, same password everywhere.
EOF

# charts/ and archive/ are both readable+listable once you're inside them;
# /srv/ftp itself (the anon FTP root/chroot jail, and where every session
# lands) is execute-only for non-owners -- `ls` there shows nothing, so
# "archive" is only reachable if you already know the name (from the hint
# in vessel_roster.txt).
sudo chown -R root:root /srv/ftp
sudo chmod 711 /srv/ftp
sudo chmod -R a+rX /srv/ftp/charts /srv/ftp/archive

echo "== svc_charts' FTP-chrooted home: the restricted share (flag 5) =="
HOME_DIR="/home/svc_charts"
sudo tee "$HOME_DIR/engineering_memo.txt" >/dev/null <<EOF
Fathomline Engineering -- restricted notice
============================================
If you can read this, you've authenticated as svc_charts over FTP.
Good -- that's the account the migration backup leaked.

Restricted flag: $(flag 5)

Reminder: svc_charts' password also works over SSH on this same
server (port 22) -- same account, same bad habit of reusing it
everywhere. Use it to get an actual shell if you need one.
EOF

echo "== SSH foothold (flag 6) + privesc hint (flag 7) =="
flag 6 | sudo tee "$HOME_DIR/user.txt" >/dev/null

sudo tee "$HOME_DIR/notes.txt" >/dev/null <<EOF
To-do:
- Stop reusing the chart-server password everywhere (yeah, right).
- IT gave me passwordless sudo on 'find' ages ago so I can clean up
  stale chart files without bugging ops for root. Never got around
  to asking for anything narrower.

Flag 7: $(flag 7)
EOF

sudo chown -R svc_charts:svc_charts "$HOME_DIR"
sudo chmod 755 "$HOME_DIR"
sudo chmod 644 "$HOME_DIR/engineering_memo.txt" "$HOME_DIR/user.txt" "$HOME_DIR/notes.txt"

echo "== A root-only log, reachable via the 'find' GTFOBins escape (flag 8) =="
sudo mkdir -p /var/log
sudo tee /var/log/bridge_ops.log >/dev/null <<EOF
[ops] chart-sync cron still running under svc_charts, unchanged since onboarding
[ops] rotation reminder dispatched again, still ignored

Flag 8: $(flag 8)
EOF
sudo chown root:root /var/log/bridge_ops.log
sudo chmod 600 /var/log/bridge_ops.log

echo "== sudoers: svc_charts may run 'find' as root, no password =="
echo "svc_charts ALL=(ALL) NOPASSWD: /usr/bin/find" | sudo tee /etc/sudoers.d/svc_charts >/dev/null
sudo chmod 440 /etc/sudoers.d/svc_charts

echo "== Post-escalation checkpoint (flag 9) + final root flag (flag 10) =="
sudo mkdir -p /root
sudo tee /root/decommission_notes.txt >/dev/null <<EOF
This chart server is slated for decommission once the fleet's new
routing platform goes live. Nobody's touched it in months -- which is
probably how you got this far.

Flag 9: $(flag 9)
EOF
sudo chmod 600 /root/decommission_notes.txt

flag 10 | sudo tee /root/root.txt >/dev/null
sudo chmod 600 /root/root.txt

echo "== Enabling SSH password auth for svc_charts only (everyone else stays key-only) =="
sudo tee /etc/ssh/sshd_config.d/90-svc-charts-password-auth.conf >/dev/null <<'EOF'
Match User svc_charts
    PasswordAuthentication yes
EOF
sudo chmod 644 /etc/ssh/sshd_config.d/90-svc-charts-password-auth.conf
sudo sshd -t

echo "== Restarting services =="
sudo systemctl restart vsftpd
sudo systemctl enable vsftpd

# Same sshd socket-activation gotcha seen on other boxes' VM builds:
# kill any stray listener before restarting, or roughly half of new
# connections can be served by a stale process running an old sshd_config.
sudo pkill -9 -f 'sshd: /usr/sbin/sshd -D \[listener\]' 2>/dev/null || true
sleep 1
sudo systemctl restart ssh
sudo systemctl enable ssh

echo "Done."
