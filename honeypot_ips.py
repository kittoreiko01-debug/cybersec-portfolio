import socket
import subprocess
import sys

# The decoy port we will monitor (looks like a juicy database/control port)
HONEYPOT_PORT = 7777

# Set up the socket listener
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)

try:
    s.bind(("0.0.0.0", HONEYPOT_PORT))
    s.listen(5)
    print("=" * 60)
    print(f"🛡️  ACTIVE DEFENSE SHIELD: Honeypot active on Port {HONEYPOT_PORT}...")
    print("🚨 Watching for unauthorized port scans or connections...")
    print("=" * 60)

    while True:
        # Wait for an attacker to connect
        conn, addr = s.accept()
        attacker_ip = addr[0]
        
        print(f"\n🚨 ALERT! Unauthorized connection detected from IP: {attacker_ip}!")
        print("⚡ Triggering Active Defense IPS response...")

        # EXCLUDE LOOPBACK (Keep ourselves safe from accidental lockout!)
        if attacker_ip == "127.0.0.1":
            print("⚠️ Connection from localhost. Skipping firewall ban for safety.")
            conn.close()
            continue

        # Execute the system firewall command to BAN the IP instantly
        # We insert the rule at index 1 to make sure it overrides any allow rules!
        ban_command = f"sudo ufw insert 1 deny from {attacker_ip}"
        
        try:
            # Execute the command in the Linux shell
            subprocess.run(ban_command, shell=True, check=True)
            print(f"🔒 SUCCESS: IP address {attacker_ip} has been PERMANENTLY BANNED in UFW!")
        except subprocess.CalledProcessError as e:
            print(f"❌ Failed to execute firewall block: {e}")

        # Close the connection and reset the trap
        conn.close()

except KeyboardInterrupt:
    print("\n🛑 Shutting down Honeypot.")
    sys.exit()
