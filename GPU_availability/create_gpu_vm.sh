#!/bin/bash
set -e

echo "Fetching all zones..."
all_zones=$(gcloud compute zones list --format="value(name)")

echo "Fetching GPU zones for nvidia-tesla-t4..."
gpu_zones=$(gcloud compute accelerator-types list \
              --filter="name:nvidia-tesla-t4" \
              --format="value(zone)")

echo
echo "All Zones Available:"
echo "$all_zones" | column
echo
echo "Zones Supporting T4 GPU:"
echo "$gpu_zones" | column
echo

results_file="/tmp/gpu_results.txt"
> $results_file

printf "%-25s | %-15s | %-10s | %-60s\n" "Zone" "GPU Available" "VM Created" "Message" > $results_file
printf "%s\n" "--------------------------------------------------------------------------------------------------------------" >> $results_file

for zone in $all_zones; do
  if echo "$gpu_zones" | grep -q "$zone"; then
    gpu_available="Yes"
    echo "Testing zone: $zone"
    if terraform apply -auto-approve -var="zone=$zone" > /tmp/tf.log 2>&1; then
      vm_created="Yes"
      message="VM created successfully"
    else
      vm_created="No"
      message=$(grep -E "Error:|quota|resources|accelerator" /tmp/tf.log | head -1 | sed 's/^.*Error: //')
      message=${message:-"Unknown error"}
    fi
  else
    gpu_available="No"
    vm_created="No"
    message="GPU not available in this zone"
  fi

  printf "%-25s | %-15s | %-10s | %-60s\n" "$zone" "$gpu_available" "$vm_created" "$message" >> $results_file
done

echo
cat $results_file