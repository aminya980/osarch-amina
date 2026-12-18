# Transcript: Windows

Machine: Windows 11 VM (VMware Workstation, NAT network, adapter `Ethernet0`, MAC 00-0C-29-21-3B-8C), done by Marlenkyzy Amina.
Shell: CMD, run as administrator, working folder `C:\ticket3`.

## Before the fault (baseline)

| # | Command | Expected | Got | Concluded |
|---|---------|----------|-----|-----------|
| B1 | `ping -n 4 8.8.8.8` | replies | 4/4 replies, avg 109 ms | internet by IP works ([evidence](evidence/windows-before-fault.txt)) |
| B2 | `ping -n 4 google.com` | name resolves, replies | resolved to 173.194.220.101, 4/4 replies, avg 100 ms | names resolve: this is our "it was working on Friday" ([evidence](evidence/windows-before-fault.txt)) |
| B3 | `ipconfig /all` | — | DHCP Enabled: Yes, IPv4 192.168.252.132 / 255.255.255.0, gateway 192.168.252.2, DHCP server 192.168.252.254, DNS 192.168.252.2, suffix `localdomain` | healthy configuration saved for later comparison ([evidence](evidence/win-00-baseline-ipconfig.txt)) |
| B4 | `route print` | — | saved | healthy routing table saved for comparison ([evidence](evidence/win-00-baseline-route.txt)) |
| B5 | `netsh advfirewall show allprofiles` | — | saved | healthy firewall state saved for comparison ([evidence](evidence/win-00-baseline-firewall.txt)) |
| B6 | `type C:\Windows\System32\drivers\etc\hosts` | — | saved | healthy hosts file saved for comparison ([evidence](evidence/win-00-baseline-hosts.txt)) |

After this, the other pair ran the fault script and the VM restarted.

## After the fault

| # | Command | Expected | Got | Concluded |
|---|---------|----------|-----|-----------|
| 1 | `netsh interface show interface` | adapter Enabled / Connected | `Enabled  Connected  Dedicated  Ethernet0` | adapter is up, so layer 1 is fine; next check addressing ([evidence](evidence/win-01-interfaces.txt)) |
| 2 | `ipconfig /all` | IPv4 192.168.252.x/24, gateway and DNS 192.168.252.2, DHCP Yes | DHCP Enabled: **No**; Autoconfiguration IPv4 **169.254.152.127**, mask 255.255.0.0; Default Gateway **empty**; DNS servers fec0:0:0:ffff::1, ::2, ::3; DNS suffix empty | no real address: 169.254.x.x is what Windows gives itself when it has no address. No gateway, no DNS. I suspected the addressing config, but kept going up the stack to rule out a second problem ([evidence](evidence/win-02-ipconfig.txt)) |
| 3 | `ping -n 4 10.0.2.2` | reply from gateway | `PING: transmit failed. General failure.` ×4, 100% loss | **dead end:** I pinged the VirtualBox NAT gateway from my notes, but this VM runs on VMware and its real gateway (from the baseline) is 192.168.252.2. Still useful: "General failure" means Windows could not even send the packet because it had no usable route ([evidence](evidence/win-03-ping-gw.txt)) |
| 4 | `route print` | `0.0.0.0  0.0.0.0  192.168.252.2` | no `0.0.0.0` route; only loopback, 169.254.0.0/16, multicast and broadcast; Persistent Routes: None | no route out. This matches the missing gateway; nobody added a bad route ([evidence](evidence/win-04-route.txt)) |
| 5 | `ping -n 4 8.8.8.8` | reply | `PING: transmit failed. General failure.`, 100% loss | internet by IP fails, as expected without a route ([evidence](evidence/win-05-ping-ip.txt)) |
| 6 | `nslookup google.com` | answer from 192.168.252.2 | `*** UnKnown can't find google.com: No response from server`, server fec0:0:0:ffff::1 | no real DNS server is configured (the fec0 addresses are Windows placeholders). The DNS failure is a symptom of the same missing configuration, not a separate fault ([evidence](evidence/win-06-nslookup.txt)) |
| 7 | `type C:\Windows\System32\drivers\etc\hosts` | only comments | only comment lines, no active entries | hosts file ruled out ([evidence](evidence/win-07-hosts.txt)) |
| 8 | `netsh advfirewall show allprofiles` | State ON, `BlockInbound,AllowOutbound` | ON, `BlockInbound,AllowOutbound` on Domain, Private and Public | firewall policy ruled out ([evidence](evidence/win-08-fw-profiles.txt)) |
| 9 | `fc evidence\win-00-baseline-ipconfig.txt evidence\win-02-ipconfig.txt` | no differences | DHCP Enabled Yes → **No**; IPv4 192.168.252.132 / 255.255.255.0 → 169.254.152.127 / 255.255.0.0; gateway 192.168.252.2 → empty; DNS 192.168.252.2 → fec0…; suffix `localdomain` → empty | **root cause:** DHCP was switched off on `Ethernet0`, and no static address was set in its place. The missing gateway, missing route and failed DNS all follow from this. First run was on screen only; I re-ran the same command into a file to keep the evidence ([evidence](evidence/win-09-fc-ipconfig.txt)) |
| 10 | `ipconfig /renew > evidence\win-09-renew.txt` | if DHCP were on: a fresh lease from 192.168.252.254 | `The operation failed as no adapter is in the state permissible for this operation.` | Windows refused to ask DHCP for an address because no adapter has DHCP enabled. This confirms row 9 from a second angle: renewing alone cannot fix it, so the DHCP setting itself must be switched back on ([evidence](evidence/win-09-renew.txt)) |
| 11 | `netsh interface ip set address name="Ethernet0" source=dhcp`<br>`netsh interface ip set dns name="Ethernet0" source=dhcp`<br>`ipconfig /renew` | adapter gets an address from DHCP | renew printed the adapter with Default Gateway 192.168.252.2 | address and DNS are back to automatic (DHCP). This is changed in the adapter's stored settings, so it should survive a restart |
| 12 | `ipconfig /flushdnsipconfig /all > evidence\win-10-ipconfig-after-fix.txt` | — | `Error: unrecognized or incomplete command line.` plus usage text | **dead end:** I pasted two commands onto one line; I re-ran them separately |
| 13 | `ipconfig /flushdns` | cache flushed | cache flushed (on screen) | old failed name lookups cleared |
| 14 | `ipconfig /all` | DHCP Yes, 192.168.252.x/24, gateway and DNS 192.168.252.2 | DHCP Enabled: Yes; IPv4 192.168.252.132 / 255.255.255.0; gateway 192.168.252.2; DHCP server 192.168.252.254; DNS 192.168.252.2; suffix `localdomain`; lease obtained 1:48:40 PM | configuration is identical to the baseline. "IP Routing Enabled: No" is normal for a PC ([evidence](evidence/win-10-ipconfig-after-fix.txt)) |
| 15 | `ping -n 4 192.168.252.2`<br>`ping -n 4 8.8.8.8`<br>`nslookup google.com`<br>`ping -n 4 google.com` | replies; name resolves | gateway 4/4, <1 ms; 8.8.8.8 4/4, avg 103 ms; nslookup answered by 192.168.252.2 with several IPv4 and IPv6 addresses; google.com → 173.194.220.100, 4/4, avg 117 ms | the same tests that failed now pass, so the cause is confirmed ([evidence](evidence/win-after-fix.txt)) |
| 16 | `shutdown /r /t 0` | VM restarts | VM restarted | now testing whether the fix persists |
| 17 | `ipconfig /all`, `ping -n 4 192.168.252.2`, `ping -n 4 8.8.8.8`, `nslookup google.com`, `ping -n 4 google.com` (all into one file) | same as rows 14–15 | DHCP Yes, 192.168.252.132/24, **new lease obtained 1:59:18 PM**, gateway and DNS 192.168.252.2; gateway 4/4, <1 ms; 8.8.8.8, nslookup and google.com all answer | the fix survives a reboot. The new lease time proves this is after the restart. Windows fault fixed ([evidence](evidence/win-after-reboot.txt)) |

**Note on the temporary fix:** I went straight to the stored fix (row 11) instead of a temporary one first. The failing tests from rows 3–6 passing in row 15 proves the cause, and row 17 proves the fix persists.
