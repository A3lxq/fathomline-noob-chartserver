#!/bin/bash
set -e

: "${CTF_SECRET:?CTF_SECRET must be set}"
export CTF_SECRET

flag() { python3 /opt/generate_flags.py "$1"; }

SVC_PASSWORD="Fathom2024!"  # fixed/narrative -- discoverable via the leaked config backup, same for every team by design

echo "[*] Initializing Fathomline Chart & Manual Distribution Server..."

# --- Linux account (also the restricted-FTP account, and the SSH foothold)
if ! id svc_charts &>/dev/null; then
    useradd -m -s /bin/bash svc_charts
fi
echo "svc_charts:${SVC_PASSWORD}" | chpasswd

mkdir -p /run/sshd
mkdir -p /var/run/vsftpd/empty

# --- FTP content, flags substituted in place -----------------------------
sed -i "s/FLAG1_PLACEHOLDER/$(flag 1)/" /srv/ftp/charts/welcome.txt
sed -i "s/FLAG2_PLACEHOLDER/$(flag 2)/" /srv/ftp/charts/vessel_roster.txt
sed -i "s/FLAG3_PLACEHOLDER/$(flag 3)/" /srv/ftp/archive/readme.txt
sed -i "s/FLAG4_PLACEHOLDER/$(flag 4)/" /srv/ftp/archive/backup_svc_charts.cfg.bak

# charts/ and archive/ are both readable+listable once you're inside them;
# /srv/ftp itself (the anon FTP root/chroot jail, and where every session
# lands) is execute-only for non-owners -- `ls` there shows nothing, so
# "archive" is only reachable if you already know the name (from the hint
# in vessel_roster.txt), same "unlisted but reachable by name" shape as
# the Samba browseable=no trick used elsewhere on this platform.
chown -R root:root /srv/ftp
chmod 711 /srv/ftp
chmod -R a+rX /srv/ftp/charts /srv/ftp/archive

# --- svc_charts' FTP-chrooted home: the restricted share (flag 5) --------
HOME_DIR="/home/svc_charts"
cat << EOF > "$HOME_DIR/engineering_memo.txt"
Fathomline Engineering -- restricted notice
============================================
If you can read this, you've authenticated as svc_charts over FTP.
Good -- that's the account the migration backup leaked.

Restricted flag: $(flag 5)

Reminder: svc_charts' password also works over SSH on this same
server (port 22) -- same account, same bad habit of reusing it
everywhere. Use it to get an actual shell if you need one.
EOF

# --- SSH foothold (flag 6) + a hint toward the sudo/find privesc (flag 7)
echo "$(flag 6)" > "$HOME_DIR/user.txt"

cat << EOF > "$HOME_DIR/notes.txt"
To-do:
- Stop reusing the chart-server password everywhere (yeah, right).
- IT gave me passwordless sudo on 'find' ages ago so I can clean up
  stale chart files without bugging ops for root. Never got around
  to asking for anything narrower.

Flag 7: $(flag 7)
EOF

# FTP chroot requires its own root (the user's home dir) not be
# group/other-writable -- keep it owned by svc_charts but not 0777.
chown -R svc_charts:svc_charts "$HOME_DIR"
chmod 755 "$HOME_DIR"
chmod 644 "$HOME_DIR/engineering_memo.txt" "$HOME_DIR/user.txt" "$HOME_DIR/notes.txt"

# --- A root-only log, reachable via the 'find' GTFOBins escape (flag 8) --
mkdir -p /var/log
cat << EOF > /var/log/bridge_ops.log
[ops] chart-sync cron still running under svc_charts, unchanged since onboarding
[ops] rotation reminder dispatched again, still ignored

Flag 8: $(flag 8)
EOF
chown root:root /var/log/bridge_ops.log
chmod 600 /var/log/bridge_ops.log

# --- sudoers: svc_charts may run 'find' as root, no password -------------
cat << 'EOF' > /etc/sudoers.d/svc_charts
svc_charts ALL=(ALL) NOPASSWD: /usr/bin/find
EOF
chmod 440 /etc/sudoers.d/svc_charts

# --- Post-escalation checkpoint (flag 9) + final root flag (flag 10) -----
mkdir -p /root
cat << EOF > /root/decommission_notes.txt
This chart server is slated for decommission once the fleet's new
routing platform goes live. Nobody's touched it in months -- which is
probably how you got this far.

Flag 9: $(flag 9)
EOF
chmod 600 /root/decommission_notes.txt

echo "$(flag 10)" > /root/root.txt
chmod 600 /root/root.txt

# --- PASV port range + address: the orchestrator allocates a real host
# port range per-instance and expects vsftpd to listen on those EXACT
# port numbers inside the container too (container_port == host_port
# for every pasv port, no NAT translation) -- override vsftpd.conf's
# static defaults with whatever it actually gave us, falling back to
# the static config's own range for a plain `docker run` with no env set.
if [ -n "${PASV_MIN_PORT:-}" ]; then
    sed -i "s/^pasv_min_port=.*/pasv_min_port=${PASV_MIN_PORT}/" /etc/vsftpd.conf
fi
if [ -n "${PASV_MAX_PORT:-}" ]; then
    sed -i "s/^pasv_max_port=.*/pasv_max_port=${PASV_MAX_PORT}/" /etc/vsftpd.conf
fi
# --- Optional PASV address override for real deployment behind NAT -------
if [ -n "${PASV_ADDRESS:-}" ]; then
    echo "pasv_address=${PASV_ADDRESS}" >> /etc/vsftpd.conf
fi

ssh-keygen -A

/usr/sbin/vsftpd /etc/vsftpd.conf &
exec /usr/sbin/sshd -D -e
