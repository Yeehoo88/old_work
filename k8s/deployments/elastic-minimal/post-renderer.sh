#!/bin/bash
set -euo pipefail

yq eval '
  select(.kind != "Service" or .metadata.name != "elastic-single-node-master-headless") |
  select(.kind != "Secret" or .metadata.name != "elastic-single-node-master-certs") |
  del(.spec.template.spec.containers[].env[] | select(.name == "cluster.initial_master_nodes" or .name == "discovery.seed_hosts" or .name == "xpack.security.http.ssl.*" or .name == "xpack.security.transport.ssl.*")) |
  del(.spec.template.spec.containers[].volumeMounts[] | select(.name == "elasticsearch-certs")) |
  del(.spec.template.spec.volumes[] | select(.name == "elasticsearch-certs")) |
  del(.spec.ports[] | select(.name == "transport")) |
  del(.spec.template.spec.containers[].ports[] | select(.name == "transport"))
' -| sed 's|https://127\.0\.0\.1:9200|http://127.0.0.1:9200|g'
