# Lab 7 — CLI dojo

Pair: Amina Marlenkyzy · Started: 17:29 · Finished: 18:25
Times are real local time (Almaty). The VM clock was 1 hour ahead, so `time /t` printed one hour more (e.g. 06:29 PM = 17:29).
Guest: Windows 11 (`lab02-windows`) · Shell: Command Prompt (`cmd.exe`), Administrator window only for 18 and 20

| # | Challenge | Command | Time |
|---|-----------|---------|------|
| 1 | Print the current folder | `cd` | 17:38 |
| 2 | Create `C:\dojo\a\b\c` with one command | `mkdir C:\dojo\a\b\c` | 17:43 |
| 3 | Write today's date into `C:\dojo\info.txt` | `date /t > C:\dojo\info.txt` | 17:46 |
| 4 | Append the computer name, then print the file | `echo %COMPUTERNAME% >> C:\dojo\info.txt` then `type C:\dojo\info.txt` | 17:49 |
| 5 | Home folder and computer name from environment variables | `echo %USERPROFILE% %COMPUTERNAME%` | 17:50 |
| 6 | `.exe` files in System32 starting with "net" | `dir C:\Windows\System32\net*.exe` | 17:51 |
| 7 | Count the `.dll` files in System32 | `dir /b C:\Windows\System32\*.dll \| find /c /v ""` → 3472 | 17:51 |
| 8 | Only the IPv4 address and default gateway lines | `ipconfig \| findstr "IPv4 Gateway"` | 17:52 |
| 9 | MAC address of the network adapter | `getmac` → 00-0C-29-21-3B-8C | 17:54 |
| 10 | Ping the default gateway exactly two times | `ping -n 2 192.168.252.2` | 17:57 |
| 11 | IP of ubuntu.com and which DNS server answered | `nslookup ubuntu.com` → 185.125.190.20 (+ more), answered by 192.168.252.2 | 17:58 |
| 12 | Route to 8.8.8.8 without name lookups | `tracert -d 8.8.8.8` | 18:04 |
| 13 | PID listening on port 135 | `netstat -ano \| findstr :135` → PID 700 | 18:04 |
| 14 | Turn that PID into a program name | `tasklist /fi "PID eq 700"` → svchost.exe | 18:06 |
| 15 | Start Notepad, then end it from the command line | `start notepad` then `taskkill /im notepad.exe` | 18:08 |
| 16 | Every `svchost.exe` with its services | `tasklist /svc /fi "imagename eq svchost.exe"` | 18:13 |
| 17 | Files in `C:\Windows\Logs` changed in the last 7 days | `forfiles /p C:\Windows\Logs /s /d +11/29/2026 /c "cmd /c echo @fdate @path"` | 18:25 |
| 18 | Last boot time, one line (Administrator) | `systeminfo \| findstr /c:"System Boot Time"` → 12/6/2026, 6:20:37 PM (VM clock) | 18:15 |
| 19 | Mirror `C:\dojo` to `C:\dojo-copy`, skip `*.txt`, write a log | `robocopy C:\dojo C:\dojo-copy /mir /xf *.txt *.log /log:C:\dojo\robocopy.log /tee` | 18:14 |
| 20 | Check system files without repairing (Administrator) | `sfc /verifyonly` | 18:20 |

## Read the help
- 17: `forfiles /?` — the switch that selects by date is `/d`. `+` means "on or after", `-` means "on or before". `/d -7` gives files **older** than 7 days, so the last 7 days need `/d +` and the date 7 days ago (`+11/29/2026`, format MM/dd/yyyy). `/p` = start folder, `/s` = subfolders too, `/c` = command run for each file (`@fdate`, `@path`).
- 19: `robocopy /?` — `/mir` mirrors the tree (copies subfolders and deletes extra files in the destination), `/xf` excludes files by name or wildcard, `/log:` writes the output to a log file. `/tee` also shows it on screen. `*.log` is excluded too, because the log is written inside `C:\dojo` while it is being copied.

## Result of challenge 20
"Windows Resource Protection did not find any integrity violations." — every protected system file matches the version Windows expects: nothing is corrupted or replaced. `/verifyonly` only checks; `/scannow` would also repair.

## Five hardest
[evidence/output-for-five-hardest.txt](evidence/output-for-five-hardest.txt) — output of challenges 13, 14, 16, 17 and 19.

## What did not work the first time
- 10: `ping -n 2` without an address — "IP address must be specified"; used the gateway from 8.
- 12: typo `atracert` — not a command; `tracert -d` worked.
- 17: first used `/d -7` — the output listed files from 1 and 23–24 November, so it showed files **older** than 7 days. Reading `forfiles /?` again: `-` is "on or before", so it is `/d +11/29/2026`.
- 18/20: the Administrator window opened in PowerShell (`PS C:\...>`); typed `cmd` to switch to the Command Prompt before running anything.

## AI use
Used CLaude as an assistant to find the flaws in commands (what did not work the first time) and how to fix it, also to have explanation to the commands that I don't remember or knew.
