# Lab 8 — Bandit 0–12, and my first bash script

Pair: Amina Marlenkyzy · Date: 13–15 December 2026
Played from: Ubuntu VM (`lab01-ubuntu`), connected to it over SSH from Windows PowerShell, because the VM console has no clipboard.

## Levels
| Level | Command | Reasoning (one sentence) |
|---|---|---|
| 0 → 1 | `cat readme` | The goal said the password is in a file called readme in the home folder, and `ls` showed it there. |
| 1 → 2 | `cat ./-` | `cat -` reads standard input instead of a file, so starting the name with `./` makes `-` a path to a file. |
| 2 → 3 | `cat ./"--spaces in this filename--"` | The quotes keep the name with spaces as one argument, and `./` stops the leading `--` from being read as an option. |
| 3 → 4 | `ls -la inhere` then `cat inhere/...Hiding-From-You` | The goal said the file is hidden, hidden names start with a dot, and only `ls -a` lists them. |
| 4 → 5 | `file ./inhere/*` then `cat` the one file reported as ASCII text | The goal said "the only human-readable file", `file` shows the type of each file, and `./` was needed because every name starts with `-`. |
| 5 → 6 | `find inhere -type f -size 1033c ! -executable` then `cat` the path it printed | The goal gave exact properties (1033 bytes, not executable), and `find` filters by them in every subfolder at once. |
| 6 → 7 | `find / -user bandit7 -group bandit6 -size 33c 2>/dev/null` then `cat` the path it printed | The goal gave owner, group and size but no location, so `find` searched from `/`, and `2>/dev/null` hid the Permission denied errors. |
| 7 → 8 | `grep millionth data.txt` | The goal said the password is next to the word millionth, and `grep` prints only the line with that word instead of the whole huge file. |
| 8 → 9 | `sort data.txt \| uniq -u` | The password is the only line that occurs once, and `uniq -u` only compares neighbouring lines, so `sort` had to put the copies together first. |
| 9 → 10 | `strings data.txt \| grep "=="` | The file is mostly binary, so `strings` pulled out the readable text and `grep` kept the lines starting with several `=` as the goal described. |
| 10 → 11 | `base64 -d data.txt` | The goal said the data is base64, which is an encoding and not encryption, so `-d` turns it back into text without any key. |
| 11 → 12 | `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` | The letters were rotated by 13, rotating by 13 again gives them back, and `tr` reads only standard input, so the file comes in through `<`. |
| 12 → 13 | `cd "$(mktemp -d)"`, `cp ~/data.txt .`, `xxd -r data.txt > data`, then `file data` and `gunzip` / `bunzip2` / `tar xf` for each layer | The file was a hexdump of a file compressed many times, so `xxd -r` restored the binary and `file` named the tool for each layer (gzip, bzip2, gzip, tar, tar, bzip2, tar, gzip) until it said ASCII text. |

## The script
`scripts/bandit.sh` connects to the Bandit server as the level given as the argument.
Call: `./scripts/bandit.sh 5` connects as `bandit5`. SSH asks for the password, which is typed from a private file outside the repository.
It replaces the command typed at every level in the table: `ssh banditN@bandit.labs.overthewire.org -p 2220`, where only N changed.
Three checks, each one prints the reason to standard error (`>&2`) and exits with a non-zero code, because a refusal is an error:
- not exactly one argument (`$#`) → usage message, exit code 1
- the argument is not only digits (`[[ "$level" =~ ^[0-9]+$ ]]`) → exit code 2, so `abc` or `-5` never reaches `ssh`
- the number is above 34, the last Bandit level → exit code 3
`10#$level` reads the number as decimal, so `05` connects as `bandit5` and `08` is not taken as a broken octal number. Every variable is quoted (`"$user"`), so ShellCheck reports nothing.

## What did not work the first time
- `ssh bandit1@bandit.labs.overhewire.org -p 2220` → "Could not resolve hostname ... Name or service not known". A typo in the host name (`overhewire`), so DNS found nothing and SSH never reached the server.
- Logging in as bandit1 → "Permission denied" three times. The password was copied together with the space after `bandit1:` in the private file, so the server got 33 characters instead of 32. Copying only the password itself worked.
- Before that, the VMware console of the VM had no clipboard at all, so a password typed by hand was wrong. Connecting to the VM with `ssh aminam@<vm-ip>` from PowerShell made copy and paste work.
- `nano ~/bandit-private.txt` typed while still logged in to Bandit opened the file on the server (`/home/bandit0/...`), where the home folder is read-only. The prompt `banditN@bandit` vs `aminam@lab01-amina` shows which machine a command runs on.
- Level 12: `gunzip data.qz` → "gzip: data.qz.gz: No such file or directory". A typo (`qz` instead of `gz`): gzip did not recognise the suffix, added `.gz` itself and looked for a file that does not exist.

## Evidence
- [evidence/script-run-level-5.txt](evidence/script-run-level-5.txt) — the script connecting as bandit5 (`whoami`, then `exit`)
- [evidence/script-run-no-argument.txt](evidence/script-run-no-argument.txt) — the refusal and its exit code
- [evidence/shellcheck-clean.txt](evidence/shellcheck-clean.txt) — ShellCheck with no findings
