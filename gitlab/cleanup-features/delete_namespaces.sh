#!/bin/bash

RED='\e[1;31m'
GREEN='\e[1;32m'
YELLOW='\e[1;33m'
BLUE='\e[1;34m'
BOLD='\e[1m'
NC='\e[0m'

if [ -z "$1" ]; then
  echo -e "${RED}ERROR:${NC} ${BOLD}No namespaces provided.${NC}"
  echo -e "Usage: ${BLUE}./delete_feature_namespaces.sh feature-123,feature-456,...${NC}"
  exit 1
fi

IFS=',' read -ra NAMESPACES <<< "$1"

delete_namespace() {
  local ns="$1"
  
  if [[ "$ns" != feature-* ]]; then
    echo -e "${YELLOW}WARNING:${NC} Namespace '${BOLD}$ns${NC}' does not start with '${GREEN}feature-${NC}'. ${YELLOW}Skipping...${NC}"
    return
  fi

  echo -e "${BLUE}Deleting namespace:${NC} ${BOLD}$ns${NC}"

  if kubectl --kubeconfig=/root/.kube/config get namespace "$ns" > /dev/null 2>&1; then
    kubectl --kubeconfig=/root/.kube/config delete namespace "$ns" --wait=false
    
    if [ $? -eq 0 ]; then
      echo -e "${GREEN}Successfully initiated deletion of namespace:${NC} ${BOLD}$ns${NC}"
    else
      echo -e "${RED}ERROR:${NC} Failed to delete namespace: ${BOLD}$ns${NC}"
    fi
  else
    echo -e "${YELLOW}Namespace${NC} ${BOLD}$ns${NC} ${YELLOW}does not exist, skipping...${NC}"
  fi
}

echo -e "${BOLD}=== Starting namespace cleanup ===${NC}"
for ns in "${NAMESPACES[@]}"; do
  delete_namespace "$ns"
done
echo -e "${GREEN}✔ Namespace deletion process completed.${NC}"