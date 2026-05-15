#!/bin/bash

set -e

echo "🚀 VPN Bootstrap starting..."

# ─────────────────────────────
# 1. Update system
# ─────────────────────────────
apt update && apt upgrade -y
apt install -y curl wget git sudo ufw unzip nano fail2ban chrony

# ─────────────────────────────
# 2. Create user
# ─────────────────────────────
USERNAME="vpnuser"

if id "$USERNAME" &>/dev/null; then
  echo "User exists"
else
  adduser --disabled-password --gecos "" $USERNAME
  usermod -aG sudo $USERNAME
fi

# ─────────────────────────────
# 3. SSH hardening
# ─────────────────────────────
sed -i 's/#PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config || true
sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config || true

# ─────────────────────────────
# 4. Firewall
# ─────────────────────────────
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

# ─────────────────────────────
# 5. Kernel hardening + BBR
# ─────────────────────────────
cat > /etc/sysctl.d/99-vpn.conf <<EOF
net.ipv4.ip_forward=1
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
net.ipv4.tcp_syncookies=1
net.ipv4.conf.all.rp_filter=1
net.ipv4.conf.default.rp_filter=1
net.ipv4.icmp_echo_ignore_all=1
EOF

sysctl -p /etc/sysctl.d/99-vpn.conf

# ─────────────────────────────
# 6. Time sync
# ─────────────────────────────
timedatectl set-timezone Europe/Paris || true
systemctl enable chrony --now

# ─────────────────────────────
# 7. Fail2Ban
# ─────────────────────────────
systemctl enable fail2ban
systemctl start fail2ban

# ─────────────────────────────
# 8. Install 3x-ui
# ─────────────────────────────
bash <(curl -Ls https://raw.githubusercontent.com/mhsanaei/3x-ui/master/install.sh)

# ─────────────────────────────
# DONE
# ─────────────────────────────
echo "✅ VPN server ready!"
echo "👉 Run: x-ui"
echo "👉 Panel: http://YOUR_SERVER_IP:2053"