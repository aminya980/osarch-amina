#!/usr/bin/env bash
set -euo pipefail
# Connects to the OverTheWire Bandit server as bandit<level>.
# Usage: ./bandit.sh <level>
if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <level>" >&2
  exit 1
fi
level="$1"
if [[ ! "$level" =~ ^[0-9]+$ ]]; then
  echo "Error: level must be a number, got '$level'" >&2
  exit 2
fi
if (( 10#$level > 34 )); then
  echo "Error: level must be between 0 and 34, got '$level'" >&2
  exit 3
fi
user="bandit$((10#$level))"
ssh "$user@bandit.labs.overthewire.org" -p 2220
