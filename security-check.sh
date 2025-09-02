#!/bin/bash

echo "🔒 Cloud Gaming Security Check"
echo "================================"

# Check if running as root or with sudo
if [ "$EUID" -eq 0 ]; then
    echo "⚠️  Running as root - some checks may not be available"
fi

echo ""
echo "🔍 Security Components:"
echo "----------------------"

# Check SSH configuration
echo -n "SSH Hardening: "
if grep -q "PermitRootLogin no" /etc/ssh/sshd_config 2>/dev/null; then
    echo "✅ Root login disabled"
else
    echo "❌ Root login may be enabled"
fi

echo -n "SSH Password Auth: "
if grep -q "PasswordAuthentication no" /etc/ssh/sshd_config 2>/dev/null; then
    echo "✅ Key-only authentication"
else
    echo "⚠️  Password authentication may be enabled"
fi

# Check fail2ban status
echo -n "Fail2Ban: "
if systemctl is-active --quiet fail2ban 2>/dev/null; then
    echo "✅ Active"
    echo "   Banned IPs: $(fail2ban-client status sshd 2>/dev/null | grep "Currently banned:" | cut -d: -f2 | tr -d ' ' || echo "0")"
else
    echo "❌ Not running"
fi

# Check UFW status
echo -n "Firewall (UFW): "
if systemctl is-active --quiet ufw 2>/dev/null && ufw status | grep -q "Status: active"; then
    echo "✅ Active"
    echo "   Open ports:"
    ufw status | grep ALLOW | head -5
else
    echo "❌ Not active"
fi

# Check auditd status
echo -n "System Auditing: "
if systemctl is-active --quiet auditd 2>/dev/null; then
    echo "✅ Active"
else
    echo "❌ Not running"
fi

# Check automatic updates
echo -n "Auto Updates: "
if systemctl is-active --quiet unattended-upgrades 2>/dev/null; then
    echo "✅ Enabled"
else
    echo "❌ Not configured"
fi

echo ""
echo "📊 Recent Security Events:"
echo "---------------------------"

# Show recent SSH attempts
if [ -f /var/log/auth.log ]; then
    echo "Recent SSH login attempts:"
    grep "sshd" /var/log/auth.log | tail -5 | while read line; do
        echo "   $line"
    done
fi

# Show fail2ban activity
if command -v fail2ban-client &> /dev/null; then
    echo ""
    echo "Fail2Ban activity:"
    fail2ban-client status 2>/dev/null || echo "   Unable to get status"
fi

echo ""
echo "💡 Security Recommendations:"
echo "----------------------------"

# SSH Key check
if [ ! -f ~/.ssh/authorized_keys ]; then
    echo "⚠️  No SSH keys configured - consider adding your public key"
fi

# Check for weak passwords (if password auth is somehow enabled)
if grep -q "PasswordAuthentication yes" /etc/ssh/sshd_config 2>/dev/null; then
    echo "⚠️  Password authentication is enabled - consider using key-only auth"
fi

# Check sudo access
if groups | grep -q sudo; then
    echo "ℹ️  You have sudo access - use it responsibly"
fi

echo ""
echo "🔧 Quick Security Commands:"
echo "   sudo ufw status          - Check firewall rules"
echo "   sudo fail2ban-client status - Check banned IPs"
echo "   sudo ausearch -k ssh_logins - Show SSH activity"
echo "   sudo unattended-upgrades - Manual security update check"

echo ""
echo "📞 For help with security issues:"
echo "   Check /var/log/auth.log for SSH attempts"
echo "   Monitor /var/log/fail2ban.log for blocked IPs"
echo "   Use 'sudo ufw allow from YOUR_IP to any port 22' to restrict SSH"

echo ""
echo "✅ Security check complete!"
