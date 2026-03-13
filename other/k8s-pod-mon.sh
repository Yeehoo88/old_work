#!/bin/bash

NAMESPACE="namespace"
POD_NAMES=("pod1" "pod2" "pod3")    
CHECK_INTERVAL=5

get_pod_status() {
    local pod_name=$1
    kubectl --kubeconfig /tmp/kubeconfig get pod "$pod_name" -n "$NAMESPACE" -o json 2>/dev/null
}

analyze_pod_restart_reason() {
    local pod_name=$1
    local pod_data=$2

    restart_count=$(echo "$pod_data" | jq '.status.containerStatuses[0].restartCount')
    last_state=$(echo "$pod_data" | jq -r '.status.containerStatuses[0].lastState')

    if [[ "$last_state" != "null" ]]; then
        terminated_reason=$(echo "$pod_data" | jq -r '.status.containerStatuses[0].lastState.terminated.reason // empty')
        terminated_message=$(echo "$pod_data" | jq -r '.status.containerStatuses[0].lastState.terminated.message // empty')
        if [[ -n "$terminated_reason" ]]; then
            echo "Под $pod_name перезапущен из-за ошибки завершения контейнера:"
            echo "  Причина: $terminated_reason"
            echo "  Сообщение: $terminated_message"
            return
        fi

        oom_killed=$(echo "$pod_data" | jq -r '.status.containerStatuses[0].lastState.terminated.reason // empty')
        if [[ "$oom_killed" == "OOMKilled" ]]; then
            echo "Под $pod_name перезапущен из-за нехватки памяти (OOMKilled)."
            return
        fi
    fi

    events=$(kubectl --kubeconfig /tmp/kubeconfig describe pod "$pod_name" -n "$NAMESPACE" 2>/dev/null)
    if echo "$events" | grep -q "Liveness probe failed"; then
        echo "Под $pod_name перезапущен из-за сбоя livenessProbe."
    elif echo "$events" | grep -q "Readiness probe failed"; then
        echo "Под $pod_name не готов из-за сбоя readinessProbe."
    fi
}

check_cpu_usage() {
    local pod_name=$1
    local pod_data=$2

    cpu_usage=$(kubectl --kubeconfig /tmp/kubeconfig top pod "$pod_name" -n "$NAMESPACE" --no-headers 2>/dev/null | awk '{print $2}')
    if [[ -z "$cpu_usage" ]]; then
        return
    fi

    cpu_limit=$(echo "$pod_data" | jq -r '.spec.containers[0].resources.limits.cpu // empty')
    if [[ -z "$cpu_limit" ]]; then
        return
    fi

    cpu_usage_value=${cpu_usage%m}
    cpu_limit_value=${cpu_limit%m}

    if (( cpu_usage_value >= cpu_limit_value )); then
        echo "Под $pod_name испытывает нехватку CPU (использование: ${cpu_usage}, лимит: ${cpu_limit})."
    fi
}

monitor_pods() {
    echo "Начало мониторинга подов..."
    declare -A previous_states

    while true; do
        for pod_name in "${POD_NAMES[@]}"; do
            pod_data=$(get_pod_status "$pod_name")
            if [[ -z "$pod_data" ]]; then
                echo "Ошибка при получении статуса пода $pod_name."
                continue
            fi

            current_restart_count=$(echo "$pod_data" | jq '.status.containerStatuses[0].restartCount')

            if [[ -n "${previous_states[$pod_name]}" ]] && (( current_restart_count > previous_states[$pod_name] )); then
                echo "Обнаружен перезапуск пода $pod_name. Анализ причин..."
                analyze_pod_restart_reason "$pod_name" "$pod_data"
            fi

            previous_states[$pod_name]=$current_restart_count

            check_cpu_usage "$pod_name" "$pod_data"
        done

        sleep "$CHECK_INTERVAL"
    done
}

if ! command -v jq &> /dev/null; then
    echo "Установите jq"
    exit 1
fi

monitor_pods
