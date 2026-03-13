#!/bin/bash

KUBECONFIG="/tmp/kubeconfig"

function parse_resource() {
  local value=$1
  if [[ -z "$value" || "$value" == "null" ]]; then
    echo "0"
    return
  fi
  if [[ $value == *"m" ]]; then
    echo "$(echo "$value" | sed 's/m//') / 1000" | bc -l
  elif [[ $value == *"Gi" ]]; then
    echo "$(echo "$value" | sed 's/Gi//') * 1024" | bc -l
  elif [[ $value == *"Mi" ]]; then
    echo "$(echo "$value" | sed 's/Mi//')" | bc -l
  else
    echo "$value"
  fi
}

pods=$(kubectl --kubeconfig "$KUBECONFIG" get pods --all-namespaces -o jsonpath='{range .items[*]}{.metadata.namespace} {.metadata.name}{"\n"}{end}')

usage=$(kubectl --kubeconfig "$KUBECONFIG" top pods --all-namespaces 2>/dev/null)

declare -A usage_map
while read -r namespace pod cpu_used memory_used; do
  usage_map["$namespace/$pod"]="$cpu_used $memory_used"
done <<< "$(echo "$usage" | awk 'NR > 1 {print $1, $2, $3, $4}')"

max_pod_length=0
while read -r namespace pod; do
  pod_length=${#pod}
  if (( pod_length > max_pod_length )); then
    max_pod_length=$pod_length
  fi
done <<< "$pods"

printf "%-15s %-${max_pod_length}s %-12s %-14s %-12s %-12s %-16s %s\n" \
  "Namespace" "Pod" "CPU(used)" "CPU(requests)" "CPU(limits)" "Memory(used)" "Memory(requests)" "Memory(limits)"

while read -r namespace pod; do
  yaml=$(kubectl --kubeconfig "$KUBECONFIG" get pod "$pod" -n "$namespace" -o yaml)
  cpu_requests=$(echo "$yaml" | yq '.spec.containers[].resources.requests.cpu' 2>/dev/null || echo "null")
  cpu_limits=$(echo "$yaml" | yq '.spec.containers[].resources.limits.cpu' 2>/dev/null || echo "null")
  memory_requests=$(echo "$yaml" | yq '.spec.containers[].resources.requests.memory' 2>/dev/null || echo "null")
  memory_limits=$(echo "$yaml" | yq '.spec.containers[].resources.limits.memory' 2>/dev/null || echo "null")

  usage_data="${usage_map[$namespace/$pod]}"
  cpu_used=$(echo "$usage_data" | awk '{print $1}')
  memory_used=$(echo "$usage_data" | awk '{print $2}')

  cpu_used_num=$(parse_resource "$cpu_used")
  cpu_requests_num=$(parse_resource "$cpu_requests")
  cpu_limits_num=$(parse_resource "$cpu_limits")
  memory_used_num=$(parse_resource "$memory_used")
  memory_requests_num=$(parse_resource "$memory_requests")
  memory_limits_num=$(parse_resource "$memory_limits")

  printf "%-15s %-${max_pod_length}s %-12s %-14s %-12s %-12s %-16s %s\n" \
    "$namespace" "$pod" \
    "$cpu_used" "$cpu_requests" "$cpu_limits" \
    "$memory_used" "$memory_requests" "$memory_limits"
done <<< "$pods"