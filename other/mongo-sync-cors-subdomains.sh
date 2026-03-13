#!/bin/bash

EXCEPTIONS="exceptions with spacebar separator"
MONGO_URI="mongodb+srv://user:pwd@srv/base?authSource=authSource&replicaSet=replicaSet&tls=true"
SUFFIX="some-suffix"
namespaces=$(kubectl get ns | grep feature | awk '{print $1}')

IFS=' ' read -r -a exceptions_array <<< "$EXCEPTIONS"

final_subdomains=("${exceptions_array[@]}")

for ns in $namespaces; do
  if [[ ! " ${exceptions_array[@]} " =~ " ${ns} " ]]; then
    suffixed_ns="${SUFFIX}-${ns}"
    final_subdomains+=("$suffixed_ns")
  fi
done

new_cors_subdomains_string=$(IFS=','; echo "${final_subdomains[*]}")

echo "new_cors_subdomains_string: $new_cors_subdomains_string"

mongosh "$MONGO_URI" --tlsAllowInvalidCertificates --eval "db['db-name'].updateOne({ _id: 'hosts' },{ \$set: { 'Value.CorsSubdomains': '$new_cors_subdomains_string' } })"

cors_subdomains=$(mongosh "$MONGO_URI" --tlsAllowInvalidCertificates --eval "db['db-name'].findOne({ _id: 'hosts' }).Value.CorsSubdomains")
echo -e "Current CORS:\n$cors_subdomains"
