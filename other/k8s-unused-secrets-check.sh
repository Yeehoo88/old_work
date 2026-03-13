#!/bin/bash

secrets=$(kubectl get secrets --all-namespaces -o jsonpath="{range .items[*]}{.metadata.namespace} {.metadata.name}{'\n'}{end}")

used_secrets=()

pods=$(kubectl get pods --all-namespaces -o jsonpath="{range .items[*]}{.metadata.namespace} {.spec.volumes[*].secret.secretName}{'\n'}{end}")
while read -r namespace secret; do
    if [[ -n "$secret" ]]; then
        used_secrets+=("$namespace $secret")
    fi
done <<< "$pods"

env_secrets=$(kubectl get pods --all-namespaces -o jsonpath="{range .items[*]}{.metadata.namespace} {.spec.containers[*].env[*].valueFrom.secretKeyRef.name}{'\n'}{end}")
while read -r namespace secret; do
    if [[ -n "$secret" ]]; then
        used_secrets+=("$namespace $secret")
    fi
done <<< "$env_secrets"

sa_secrets=$(kubectl get serviceaccounts --all-namespaces -o jsonpath="{range .items[*]}{.metadata.namespace} {.secrets[*].name}{'\n'}{end}")
while read -r namespace secret; do
    if [[ -n "$secret" ]]; then
        used_secrets+=("$namespace $secret")
    fi
done <<< "$sa_secrets"

cronjob_secrets=$(kubectl get cronjobs --all-namespaces -o jsonpath="{range .items[*]}{.metadata.namespace} {.spec.jobTemplate.spec.template.spec.volumes[*].secret.secretName}{'\n'}{end}")
while read -r namespace secret; do
    if [[ -n "$secret" ]]; then
        used_secrets+=("$namespace $secret")
    fi
done <<< "$cronjob_secrets"

ingress_secrets=$(kubectl get ingress --all-namespaces -o jsonpath="{range .items[*]}{.metadata.namespace} {.spec.tls[*].secretName}{'\n'}{end}")
while read -r namespace secret; do
    if [[ -n "$secret" ]]; then
        used_secrets+=("$namespace $secret")
    fi
done <<< "$ingress_secrets"

used_secrets=($(echo "${used_secrets[@]}" | sort | uniq))

echo "Unused secrets:"
while read -r namespace secret; do
    if [[ -z "$(echo "${used_secrets[@]}" | grep "$namespace $secret")" ]]; then
        echo "$namespace/$secret"
    fi
done <<< "$secrets"