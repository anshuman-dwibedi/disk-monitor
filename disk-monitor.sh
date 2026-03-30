#!/bin/bash

# Accepts -t (threshold%) and -l (logfile) args.
# Checks all mount points. Logs to timestamped file.
# POSTs to a webhook if over threshold. Exits non-zero on failure. uses -euo pipefail

#STEP1 - TODO:
#1)Accept t(threshold) and l(logfile) opts
#2)Check for any missing args: t and l
#3)Check if the inputs are valid: 
# t - should be a number between 1 - 100
# l - the logfile should actually exist on the system for the script to process.
# and should not be a directory or symbolic link.

set -euo pipefail
trap 'echo "Error on line $LINENO: Command failed -> $BASH_COMMAND"; exit 1' ERR

THRESHOLD=""
LOGFILE=""
WEBHOOK_URL="https://discord.com/api/webhooks/1488202337557151806/PWU4uqsCGAsref-y17sdiE2WAREBg6Y7u85jMXH9hT_ERGEFE4tCraDZFCkz6gRP-_BA"
PACKAGE_NAME="jq"

#Load .env if exists
if [[ -f .env ]]; then
    set -a
    source .env
    set +a
fi

while getopts ':t:l:' opts; do
  case $opts in
    t) THRESHOLD=$OPTARG ;;
    l) LOGFILE=$OPTARG ;;
    ?) echo "Usage: $0 [-t threshold] [-l logfile]"; exit 1 ;;
  esac
  done
  if [[ -z "$THRESHOLD" ]]; then
    echo "Error: Threshold is required (via .env or -t flag)"
    exit 1
  fi
  if ! [[ "$THRESHOLD" =~ ^[0-9]+$ ]]; then
    echo "Argument 1 - "$THRESHOLD" is not a valid integer"
    exit 1
  fi
  if (( "$THRESHOLD" < 1 || "$THRESHOLD" > 100 )); then
    echo "Argument 1 - "$THRESHOLD" is not in a valid range (1-100)"
    exit 1
  fi
  if [[ -z "$LOGFILE" ]]; then
    echo "Error: Logfile is required (via .env or -l flag)"
    exit 1
  fi
  if [[ ! -e "$LOGFILE" ]]; then
    # Try to create the file, and check if it succeeds
    if touch "$LOGFILE"; then
        echo "Argument 2 - The provided filepath '$LOGFILE' was non-existent and has been generated successfully."
    else
        echo "Error: Failed to create the filepath '$LOGFILE'. Check your directory permissions." >&2
    fi
  else
    if [[ -d "$LOGFILE" ]]; then
      echo "Argument 2 - "$LOGFILE" is a directory (file required)"
        exit 1
    elif [[ -L "$LOGFILE" ]]; then
        echo " Argument 2  - "$LOGFILE" is a symbolic link (file required)"
        exit 1
   fi
  fi


log () {
# Capturing only 3 digits of nanoseconds (milliseconds)
  timestamp="$(date +"%d-%m-%Y %H:%M:%S").$(date +%N | cut -c1-3)"
  local usage="$1"
  local mount="$2"
  local failure=$3
  if [[ $failure -eq 1 ]]; then
    echo "[$timestamp] $mount is at $usage% [Failure]" >> "$LOGFILE"
  else
    echo "[$timestamp] $mount is at $usage%" >> "$LOGFILE"
  fi
}

trigger_webhook(){
  local usage="$1"
  local mount="$2"
  
  local hostname=$(dig TXT +short o-o.myaddr.l.google.com @ns1.google.com | tr -d '"')
  
   local message="🚨 **Disk Alert!**
Hostname:**${hostname}**
Mount: \`$mount\`
Usage: **${usage}%**
Threshold: ${THRESHOLD}%"

  local payload=$(jq -n --arg content "$message" '{content: $content}')
  
  local response
  if ! response=$(curl -s -o /dev/null -w "%{http_code}" \
  -H "Content-Type: application/json" \
  -d "$payload" "$WEBHOOK_URL"); then
    echo "Curl failed (network issue)" >&2
    return 1
  fi  
  if (( response == 204 )); then
    return 0
  else
    echo "Webhook failed with status: $response" >&2
    return 1
  fi
}


#STEP 2 - TODO
#Loop through each entry after Parsing `df -h` command output to get the usage and mount point fields
#usage will have '%' symbols which needs to be removed for the comparison step.
#Compare usage output to the THRESHOLD argument:
#if usage>THRESHOLD : Alert in console, Log into the LOGFILE [Mark Failure], Trigger webhook else just log into LOGFILE
#LOGGING Requirement
#Format: [Date] [Mount Point] is at [Usage]% [FAILURE if conditions met]
#If any disk>THRESHOLD, exit

FAILED=0

if ! command -v jq >/dev/null 2>&1; then
  echo "Error: jq is required but not installed." >&2
  exit 1
fi

while read -r usage mount; do
  usage=${usage%\%}
  if (( usage > THRESHOLD )); then
    echo "ALERT: $mount at $usage% (threshold: $THRESHOLD%)"
    log "$usage" "$mount" 1
    if ! trigger_webhook "$usage" "$mount"; then
      echo "Webhook failed (non-fatal)" >&2
    fi
    FAILED=1
  else
    log "$usage" "$mount" 0
  fi
done < <(df -P | awk 'NR>1 {print $5, $6}')
exit $FAILED



