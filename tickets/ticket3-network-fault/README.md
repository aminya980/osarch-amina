# Ticket 3: The intern cannot see the shared folder

Pair: Barat Alimkhan (Ubuntu VM) and Marlenkyzy Amina (Windows VM).
Environment: VMware Workstation Pro, both guests on the VMware NAT network. The other pair ran the fault scripts on both VMs on 18 December 2026.

## 1. What was asked

> From: Madina S. (Accounts)
> Subject: internet not working on the new machines
>
> "The intern cannot open the shared folder and says the internet is broken. I checked on my machine and everything is fine. Both new computers have the problem. It was working on Friday. Please fix today, we have reporting."

## 2. What was actually needed

What the message tells us:
- "It was working on Friday": something on the machines changed. We saved the working state of both machines before the fault and compared against it later ([evidence/linux-before-fault.txt](evidence/linux-before-fault.txt), [evidence/windows-before-fault.txt](evidence/windows-before-fault.txt)).
- "My machine is fine": the office network and the internet connection work, so the problem is inside the two new computers, not in the router or the provider.
- "Both new computers": the same symptom on two machines, but not necessarily the same cause. Each machine was diagnosed separately, and in the end the causes were different.

What it gets wrong: "the internet is broken". On Linux the internet worked by IP address; only some names were sent to a wrong address. On Windows the internet was also fine; the computer had lost its own network settings. "The shared folder" stands for any network resource.

What was missing: which programs or sites fail, the exact error the intern sees, when it started, and whether anyone changed settings.

What we assumed: one fault per machine, made by changing settings, not hardware; the network outside the VMs is healthy; the goal is that each machine reaches the internet and resolves names again, and keeps working after a restart.

## 3. What we did

### Linux (Ubuntu), Barat Alimkhan

Transcript: [transcript-linux.md](transcript-linux.md)

I checked from the bottom layer up: the adapter was up (row 1), the address and mask were the same as before (row 2), the gateway answered (rows 3-4), the default route was correct (row 5) and the internet answered by IP (row 6). So the adapter, the address and the routing were fine. A ping to google.com went to 10.255.255.1, a private address, so the fault was in name resolution (rows 7-8). `nslookup` through the local resolver 127.0.0.53 gave the same wrong IP; this was a dead end, because that resolver also reads /etc/hosts (row 9). Asking the real DNS server 192.168.165.2 directly gave correct Google addresses (row 10), so the false answer came from inside the VM.

- **Root cause:** a block labelled "# local cache" was added to `/etc/hosts`. It pointed google.com, the Ubuntu update servers, github.com, overthewire.org and microsoft.com to 10.255.255.1. The system reads /etc/hosts before DNS, so these names never reached the real DNS server (row 11).
- **Fix:** I backed up the broken file (row 12) and removed the block with `nano` (row 13). /etc/hosts is itself the stored configuration, so here the fix that proves the cause and the permanent fix are the same edit. Names resolved and pings worked again (rows 14-16). A search of `/etc` found nothing else that would add the entries back (row 17).
- **After-reboot check:** after `sudo reboot`, uptime showed 1 minute, /etc/hosts had no false entries, and the gateway, 8.8.8.8, google.com and github.com all worked (row 18).

### Windows, Marlenkyzy Amina

Transcript: [transcript-windows.md](transcript-windows.md)

The adapter was enabled and connected (row 1). `ipconfig /all` showed the problem at once: DHCP was off, and Windows had given itself a 169.254.x.x address with no gateway and no DNS server (row 2). A ping to 10.0.2.2 was a dead end: that is a VirtualBox gateway, while this VM runs on VMware with gateway 192.168.252.2 (row 3). The routing table had no default route (row 4), and pings to 8.8.8.8 and DNS lookups failed (rows 5-6). The hosts file (row 7) and the firewall (row 8) were ruled out. Comparing the current `ipconfig /all` with the baseline using `fc` showed exactly what changed (row 9). `ipconfig /renew` then failed with "no adapter is in the state permissible for this operation", which confirmed that DHCP was off (row 10).

- **Root cause:** DHCP was switched off on the adapter `Ethernet0`, and no static address was set in its place. Without an address from DHCP, the machine had no gateway, no route out and no DNS server.
- **Fix:** address and DNS were set back to automatic with `netsh interface ip set address name="Ethernet0" source=dhcp` and `netsh interface ip set dns name="Ethernet0" source=dhcp`, then `ipconfig /renew` (row 11). The configuration came back identical to the baseline (row 14), and the gateway, 8.8.8.8, DNS and google.com all answered (row 15). This changes the adapter's stored settings, not only the running state.
- **After-reboot check:** after `shutdown /r /t 0`, the VM got a fresh DHCP lease (1:59:18 PM), and all the same tests passed again (row 17).

On neither machine did we turn off the firewall, change the VMware network mode or restore the snapshot.

### Which shell made the search easier

Bash made the search easier, for a concrete reason: it let us test each source of an answer separately and save every result without extra steps. `getent hosts google.com` showed what the system answers, and `nslookup google.com 192.168.165.2` showed what the real DNS server answers; the difference between the two pointed straight at /etc/hosts. `| tee file` showed the output and saved it in one step, and `grep -rn "10.255.255.1" /etc` searched the whole configuration for the bad address in one command. In CMD, `>` saves output but hides it from the screen, so the first `fc` run had to be repeated into a file (Windows row 9). CMD's strongest point was `ipconfig /all`: one command shows DHCP on or off, address, mask, gateway and DNS together, and `DHCP Enabled: No` next to a 169.254 address pointed at the cause at once. Its weak point was ping's "General failure", which does not say why sending failed; only `route print` showed that.

## 4. Evidence

Linux:

| File | What it proves |
|------|----------------|
| [evidence/linux-before-fault.txt](evidence/linux-before-fault.txt) | Ubuntu reached 8.8.8.8 and google.com before the fault |
| [evidence/linux-baseline.txt](evidence/linux-baseline.txt) | healthy address, route, DNS, /etc/hosts and netplan before the fault |
| [evidence/linux-addr-after-fault.txt](evidence/linux-addr-after-fault.txt) | the address was unchanged after the fault |
| [evidence/linux-ping-gateway.txt](evidence/linux-ping-gateway.txt) | the gateway was reachable after the fault |
| [evidence/linux-route-after-fault.txt](evidence/linux-route-after-fault.txt) | the default route was unchanged after the fault |
| [evidence/linux-ping-ip-after-fault.txt](evidence/linux-ping-ip-after-fault.txt) | the internet answered by IP after the fault |
| [evidence/linux-ping-name-after-fault.txt](evidence/linux-ping-name-after-fault.txt) | google.com resolved to 10.255.255.1 and did not answer |
| [evidence/linux-hosts-after-fault.txt](evidence/linux-hosts-after-fault.txt) | the false "# local cache" block in /etc/hosts |
| [evidence/linux-hosts-broken.txt](evidence/linux-hosts-broken.txt) | backup of the broken /etc/hosts taken before the fix |
| [evidence/linux-after-fix.txt](evidence/linux-after-fix.txt) | google.com and github.com answered after the fix |
| [evidence/linux-after-reboot.txt](evidence/linux-after-reboot.txt) | the fix survived a restart |

Windows:

| File | What it proves |
|------|----------------|
| [evidence/windows-before-fault.txt](evidence/windows-before-fault.txt) | before the fault, 8.8.8.8 and google.com both answered |
| [evidence/win-00-baseline-ipconfig.txt](evidence/win-00-baseline-ipconfig.txt) | healthy config: DHCP Yes, 192.168.252.132/24, gateway and DNS 192.168.252.2 |
| [evidence/win-00-baseline-route.txt](evidence/win-00-baseline-route.txt) | healthy routing table, with a default route |
| [evidence/win-00-baseline-firewall.txt](evidence/win-00-baseline-firewall.txt) | healthy firewall state, for comparison |
| [evidence/win-00-baseline-hosts.txt](evidence/win-00-baseline-hosts.txt) | healthy hosts file, for comparison |
| [evidence/win-01-interfaces.txt](evidence/win-01-interfaces.txt) | after the fault the adapter was still enabled and connected |
| [evidence/win-02-ipconfig.txt](evidence/win-02-ipconfig.txt) | after the fault: DHCP No, 169.254 address, no gateway, no DNS |
| [evidence/win-03-ping-gw.txt](evidence/win-03-ping-gw.txt) | dead end: wrong gateway; "General failure" means nothing could be sent |
| [evidence/win-04-route.txt](evidence/win-04-route.txt) | no default route |
| [evidence/win-05-ping-ip.txt](evidence/win-05-ping-ip.txt) | no internet by IP |
| [evidence/win-06-nslookup.txt](evidence/win-06-nslookup.txt) | no DNS server answering |
| [evidence/win-07-hosts.txt](evidence/win-07-hosts.txt) | hosts file clean, so ruled out |
| [evidence/win-08-fw-profiles.txt](evidence/win-08-fw-profiles.txt) | firewall policy normal (AllowOutbound), so ruled out |
| [evidence/win-09-fc-ipconfig.txt](evidence/win-09-fc-ipconfig.txt) | exact differences between the baseline and the broken config: the root cause |
| [evidence/win-09-renew.txt](evidence/win-09-renew.txt) | `ipconfig /renew` failed with "no adapter is in the state permissible for this operation" |
| [evidence/win-10-ipconfig-after-fix.txt](evidence/win-10-ipconfig-after-fix.txt) | config after the fix matches the baseline |
| [evidence/win-after-fix.txt](evidence/win-after-fix.txt) | gateway, 8.8.8.8, DNS and google.com all work after the fix |
| [evidence/win-after-reboot.txt](evidence/win-after-reboot.txt) | everything still works after a restart, with a new DHCP lease |

## 5. What we would do differently

- **Linux:** after seeing a wrong IP for google.com, I checked `nslookup` through the local resolver 127.0.0.53 before reading /etc/hosts. That was a dead end, because this resolver also reads /etc/hosts and returned the same false answer. Next time, when a name resolves to a wrong IP while the internet works by IP, I would read /etc/hosts first and compare it with the saved baseline, then ask the real DNS server directly by its IP.
- **Windows:** pinging 10.0.2.2 (row 3) cost a step: it was a VirtualBox default from notes instead of the real gateway from the baseline. Next time, expected values come from our own baseline files, and `fc` between the baseline and the current `ipconfig /all` runs right after `ipconfig /all`, because it found the root cause in one step. Commands should be typed one at a time to avoid the pasted-together command (row 12), and a temporary fix should come before the stored one, as the brief asks.

AI use: declared in the AI table of the repository's root README.
