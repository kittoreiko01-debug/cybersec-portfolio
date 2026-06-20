#!/bin/bash

# 🛡️ Linux Security Auditor & Hardener Script
# Designed for deep host auditing and automated defense enforcement.

# Ensure the script is run with root privileges (Pillar 1 Protection)
if [ "$EUID" -ne 0 ]; then
    echo "❌ ERROR: This security audit tool must be run as root (sudo)!"
    echo "Usage: sudo ./security_auditor.sh"
    exit 1
fi

echo "============================================================"
echo "🛡️  LINUX SYSTEM SECURITY AUDIT IN PROGRESS..."
echo "============================================================"
echo "Timestamp: $(date)"
echo "Target OS: $(cat /etc/os-release | grep "PRETTY_NAME" | cut -d= -f2 | tr -d '"')"
echo "============================================================"

# --- STEP 1: AUDIT SYSTEM FILE PERMISSIONS (Pillar 1) ---
echo -e "\n🔍 [STEP 1/4] Auditing Critical System File Permissions..."
errors_found=0

# /etc/passwd should be writable only by root (644 or -rw-r--r--)
passwd_perm=$(stat -c "%a" /etc/passwd)
if [ "$passwd_perm" -ne 644 ] && [ "$passwd_perm" -ne 600 ]; then
    echo "⚠️  WARNING: /etc/passwd has loose permissions: $passwd_perm (Should be 644/600)"
    ((errors_found++))
else
    echo "✅ /etc/passwd permissions are SECURE ($passwd_perm)"
fi

# /etc/shadow stores encrypted passwords and MUST be highly restricted (600 or 640)
shadow_perm=$(stat -c "%a" /etc/shadow)
if [ "$shadow_perm" -gt 640 ]; then
    echo "🚨 ALERT! /etc/shadow is highly vulnerable! Permissions: $shadow_perm (Should be 640/600)"
    ((errors_found++))
else
    echo "✅ /etc/shadow permissions are SECURE ($shadow_perm)"
fi

# --- STEP 2: SEARCH FOR ACCOUNTS WITH NO PASSWORDS ---
echo -e "\n🔍 [STEP 2/4] Checking for empty password accounts in /etc/shadow..."
# We filter the shadow file for accounts that have empty passwords (marked with empty fields)
empty_accounts=$(awk -F: '($2 == "") {print $1}' /etc/shadow)

if [ -n "$empty_accounts" ]; then
    echo "🚨 CRITICAL: The following accounts have NO PASSWORD configured:"
    echo "$empty_accounts"
    ((errors_found++))
else
    echo "✅ Excellent: No accounts with empty passwords found."
fi

# --- STEP 3: AUDIT ACTIVE LISTENING PORTS (Pillar 2) ---
echo -e "\n🔍 [STEP 3/4] Auditing Active Network Listening Sockets..."
# We use ss to list listening TCP sockets and grep/awk to filter them
listening_ports=$(ss -tuln | grep "LISTEN")
echo "$listening_ports"

# --- STEP 4: CHECK FIREWALL STATUS ---
echo -e "\n🔍 [STEP 4/4] Verifying Firewall Status..."
fw_status=$(ufw status | grep "Status" | awk '{print $2}')

if [ "$fw_status" != "active" ]; then
    echo "🚨 WARNING: UFW Firewall is currently INACTIVE!"
    ((errors_found++))
else
    echo "✅ UFW Firewall is ACTIVE."
fi

echo -e "\n============================================================"
echo "🏁 AUDIT COMPLETE! Total Weaknesses Found: $errors_found"
echo "============================================================"

# --- ENFORCE COMPLIANCE (Hardening Mode) ---
if [ "$errors_found" -gt 0 ]; then
    echo -e "\n🛡️  Would you like to automatically HARDEN this system now?"
    echo "This will: lock down /etc/passwd (644), lock down /etc/shadow (600), and enable UFW."
    read -p "Apply fixes? [y/n]: " choice
    
    if [ "$choice" == "y" ] || [ "$choice" == "Y" ]; then
        echo -e "\n⚙️  Enforcing security configurations..."
        
        # Enforce Pillar 1 permissions
        chmod 644 /etc/passwd
        chmod 600 /etc/shadow
        echo "✅ System files secured."
        
        # Enforce Firewall security
        ufw default deny incoming &>/dev/null
        ufw default allow outgoing &>/dev/null
        ufw allow 22/tcp &>/dev/null  # Keep SSH door open so you don't lock yourself out!
        echo "y" | ufw enable &>/dev/null
        echo "✅ UFW Firewall enabled and default rules established."
        
        echo -e "\n🎉 SYSTEM HARDENED! Run this script again to confirm $0\text{ weaknesses}$!"
    else
        echo "⚠️  Hardening skipped. System remains in audited state."
    fi
fi
