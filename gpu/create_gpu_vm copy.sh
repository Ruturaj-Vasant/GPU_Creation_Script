#!/bin/bash
set -e

echo " Fetching all zones..."
all_zones=$(gcloud compute zones list --format="value(name)")

echo " Fetching GPU zones for nvidia-tesla-t4..."
gpu_zones=$(gcloud compute accelerator-types list \
              --filter="name:nvidia-tesla-t4" \
              --format="value(zone)")

echo
echo "  All Zones Available:"
echo "$all_zones" | column
echo
echo " Zones Supporting T4 GPU:"
echo "$gpu_zones" | column
echo

results_file="/tmp/gpu_results.txt"
> $results_file

for zone in $gpu_zones; do
  echo " Trying zone: $zone"
  if terraform apply -auto-approve -var="zone=$zone" > /tmp/tf.log 2>&1; then
    echo "$zone | SUCCESS" >> $results_file
    echo " Created VM successfully in $zone"
    break
  else
    error=$(grep -m 1 "Error:" /tmp/tf.log | sed 's/^.*Error: //')
    echo "$zone | FAILED | $error" >> $results_file
    echo " $zone failed — $error"
  fi
done

echo
echo " GPU Deployment Summary:"
printf "%-25s | %-10s | %-60s\n" "Zone" "Status" "Message"
echo "---------------------------------------------------------------------------------------------"
cat $results_file