# Transcript: Linux (Ubuntu)

Machine: Ubuntu 26.04 VM (VMware Workstation, NAT network), done by Barat Alimkhan.
Healthy values recorded before the fault: [evidence/linux-baseline.txt](evidence/linux-baseline.txt), [evidence/linux-before-fault.txt](evidence/linux-before-fault.txt).

| # | Command | Expected | Got | Concluded |
|---|---------|----------|-----|-----------|
| 1 | `ip link` | ens33 present, state UP | ens33 UP, LOWER_UP, MAC 00:0c:29:09:05:85 (same as before) | adapter is up and connected; layers 1-2 fine, the fault is higher |
| 2 | `ip addr show ens33` ([evidence](evidence/linux-addr-after-fault.txt)) | inet 192.168.165.129/24, dynamic | 192.168.165.129/24, dynamic (same as baseline) | address and mask are correct, DHCP answered; check the gateway next |
| 3 | `ping -c 4 192.168.165.2` ([evidence](evidence/linux-ping-gateway.txt)) | 4 replies from the gateway | 4 replies, 0% loss, ~0.5 ms | gateway reachable; local network works |
| 4 | `ip neigh` | gateway 192.168.165.2 with a MAC, REACHABLE | 192.168.165.2 REACHABLE (also 192.168.165.1, the Windows host) | ARP works; the local network is fine, check the route out next |
| 5 | `ip route` ([evidence](evidence/linux-route-after-fault.txt)) | default via 192.168.165.2 | default via 192.168.165.2 dev ens33 (same as baseline) | routing table is fine; test the internet by IP next |
| 6 | `ping -c 4 8.8.8.8` ([evidence](evidence/linux-ping-ip-after-fault.txt)) | 4 replies | 4 replies, 0% loss, ~190 ms | packets leave the VM and come back; the fault must be in names (DNS or hosts), check names next |
| 7 | `ping -c 4 google.com` ([evidence](evidence/linux-ping-name-after-fault.txt)) | replies from a Google IP (142.251.x.x or similar) | resolved to 10.255.255.1, 100% loss | the name resolves to a wrong private IP; the fault is in name resolution: /etc/hosts or the DNS server gives a false answer |
| 8 | `getent hosts google.com` | a Google IP | `10.255.255.1 google.com www.google.com` | the system itself gives the wrong IP; two names on one line looks like an /etc/hosts entry, confirm with DNS |
| 9 | `nslookup google.com` | a Google IP from DNS | Server 127.0.0.53, Address 10.255.255.1, no "Non-authoritative answer" line | dead end: 127.0.0.53 is the local resolver (systemd-resolved), which also reads /etc/hosts, so this does not separate hosts from DNS. Ask the real DNS server directly |
| 10 | `nslookup google.com 192.168.165.2` | real Google IPs | Non-authoritative answer, 173.194.220.100-139 and IPv6 addresses | the DNS server is healthy; the false 10.255.255.1 comes from inside the VM, most likely /etc/hosts |
| 11 | `cat /etc/hosts` ([evidence](evidence/linux-hosts-after-fault.txt)) | only localhost, lab01-barat and IPv6 lines (as in baseline) | extra block "# local cache": google.com, www.google.com, ubuntu.com, archive/security.ubuntu.com, github.com, overthewire.org, bandit.labs.overthewire.org, microsoft.com, www.microsoft.com all -> 10.255.255.1 | root cause found: false hosts entries override DNS for common sites |
| 12 | `sudo cp /etc/hosts evidence-hosts-broken.bak` ([evidence](evidence/linux-hosts-broken.txt)) | backup created | done | broken file kept for evidence and rollback |
| 13 | `sudo nano /etc/hosts` | remove the "# local cache" block | 5 lines removed, saved | fix applied in the file itself, which is read at every lookup and at every boot |
| 14 | `cat /etc/hosts` | baseline content only | baseline content, no "local cache" block | file saved correctly |
| 15 | `getent hosts google.com` | a real Google IP | 2a00:1450:4010:c09::8a and others (real Google IPv6) | names resolve again through DNS |
| 16 | `ping -c 4 google.com; ping -c 4 github.com` ([evidence](evidence/linux-after-fix.txt)) | replies, 0% loss | google.com 173.194.220.113 and github.com 140.82.121.4, 4/4 each | fault fixed; now check it survives a reboot |
| 17 | `sudo grep -rn "10.255.255.1" /etc` | no matches | no output | nothing else in the configuration will put the false entries back |
| 18 | `sudo reboot`, then `uptime; grep 10.255 /etc/hosts; ping` gateway, 8.8.8.8, google.com; `getent hosts github.com` ([evidence](evidence/linux-after-reboot.txt)) | fresh boot, no false entries, all tests pass | up 1 min; grep empty; gateway 0.3 ms; 8.8.8.8 and google.com (173.194.220.138) 4/4; github.com 140.82.121.3 | fix is permanent: it survives a restart |
