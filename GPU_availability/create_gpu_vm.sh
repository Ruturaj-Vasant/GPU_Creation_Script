#!/usr/bin/env bash

# Simple GPU VM creation helper
# Based on GPU_availability/variables.tf and GPU_availability/gpu.tf
# 1) Prints all zones
# 2) Prints zones with the requested GPU type
# 3) Tries VM creation zone-by-zone with messages
# 4) Stops after first successful creation
# 5) Prints a table for at least 10 zones: zone | GPU available | GPU allocated

set -u -o pipefail

# Config (override via env if needed)
GPU_TYPE="${GPU_TYPE:-nvidia-tesla-t4}"
GPU_COUNT="${GPU_COUNT:-1}"
MACHINE_TYPE="${MACHINE_TYPE:-n1-standard-4}"
# Default to the directory where this script lives (now inside GPU_availability)
TF_DIR="${TF_DIR:-$(cd "$(dirname "$0")" && pwd)}"
TEST_COUNT="${TEST_COUNT:-10}"

need() { command -v "$1" >/dev/null 2>&1 || { echo "Missing '$1' in PATH" >&2; exit 1; }; }
need gcloud
need terraform

# Pretty-print newline-separated items in multiple columns if possible
print_columns() {
  local cols
  cols=${COLUMNS:-$(tput cols 2>/dev/null || echo 120)}
  if command -v column >/dev/null 2>&1; then
    echo "$1" | column -c "$cols"
  else
    echo "$1"
  fi
}

echo "All available zones:"
ALL_ZONES=$(gcloud compute zones list --format="value(name)" | sort)
print_columns "$ALL_ZONES"

echo
echo "Zones with GPU type '$GPU_TYPE':"
GPU_ZONES=$(gcloud compute accelerator-types list \
  --filter="name:${GPU_TYPE}" \
  --format="value(zone)" | sort -u)
print_columns "$GPU_ZONES"

# Decide which zones to test (at least 10 if available)
ZONES_TO_TEST=$(echo "$ALL_ZONES" | head -n "$TEST_COUNT")

echo
echo "Initializing Terraform in '$TF_DIR'..."
cd "$TF_DIR" || { echo "Cannot cd into $TF_DIR" >&2; exit 1; }
terraform init -input=false >/dev/null 2>&1 || { echo "terraform init failed" >&2; exit 1; }

echo
echo "Trying to create a VM across up to $TEST_COUNT zones..."

declare -a TABLE_ROWS
CREATED_ZONE=""

for Z in $ZONES_TO_TEST; do
  AVAIL="no"
  ALLOC="no"
  if echo "$GPU_ZONES" | grep -qx "$Z"; then
    AVAIL="yes"
    echo "Trying zone: $Z"
    LOG_FILE="/tmp/tf_apply_${Z}.log"
    if terraform apply -input=false -auto-approve \
         -var "zone=$Z" \
         -var "gpu_type=$GPU_TYPE" \
         -var "gpu_count=$GPU_COUNT" \
         -var "machine_type=$MACHINE_TYPE" \
         > "$LOG_FILE" 2>&1; then
      echo "Success: VM created in $Z"
      ALLOC="yes"
      TABLE_ROWS+=("$Z|$AVAIL|$ALLOC")
      CREATED_ZONE="$Z"
      break
    else
      # Print only the first 'Error:' line (trim any leading pipes/spaces)
      if grep -q "Error:" "$LOG_FILE"; then
        ERR_LINE=$(grep -m1 -o "Error:.*" "$LOG_FILE" | head -n1)
        echo "Failed in $Z — $ERR_LINE"
      else
        echo "Failed in $Z — $(tail -n1 "$LOG_FILE" || true)"
      fi
    fi
  else
    echo "Skipping $Z (GPU not available)"
  fi
  TABLE_ROWS+=("$Z|$AVAIL|$ALLOC")
done

# If created early, still show at least TEST_COUNT rows by filling remaining entries (no allocation attempts)
if [ -n "$CREATED_ZONE" ]; then
  CURRENT_COUNT=${#TABLE_ROWS[@]}
  if [ "$CURRENT_COUNT" -lt "$TEST_COUNT" ]; then
    for Z in $ALL_ZONES; do
      [ "$CURRENT_COUNT" -ge "$TEST_COUNT" ] && break
      # Skip zones already listed
      if printf '%s\n' "${TABLE_ROWS[@]}" | cut -d'|' -f1 | grep -qx "$Z"; then
        continue
      fi
      AVAIL="no"
      echo "$GPU_ZONES" | grep -qx "$Z" && AVAIL="yes"
      TABLE_ROWS+=("$Z|$AVAIL|no")
      CURRENT_COUNT=$((CURRENT_COUNT+1))
    done
  fi
fi

echo
echo "Summary (at least $TEST_COUNT zones):"
printf '%-18s | %-13s | %-20s\n' "Zone" "GPU available" "GPU allocated to VM"
printf '%s\n' "---------------------------------------------------------------"
for ROW in "${TABLE_ROWS[@]}"; do
  Z=$(echo "$ROW" | cut -d'|' -f1)
  A=$(echo "$ROW" | cut -d'|' -f2)
  L=$(echo "$ROW" | cut -d'|' -f3)
  printf '%-18s | %-13s | %-20s\n' "$Z" "$A" "$L"
done

if [ -n "$CREATED_ZONE" ]; then
  echo
  echo "VM created in zone: $CREATED_ZONE"
  echo "Note: Resources are left running. Run 'terraform destroy -auto-approve -var zone=$CREATED_ZONE' in $TF_DIR to clean up."
fi
