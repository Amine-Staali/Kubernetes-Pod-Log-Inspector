#!/usr/bin/env bash

set -euo pipefail

KUBE_CONTEXT="$1"
NAMESPACE="$2"

# If $3 looks like a kubectl flag (starts with -), treat it as LOG_ARGS
if [[ "${3:-}" == -* ]]; then
  LOG_LEVEL="ERROR"
  LOG_ARGS="${3:-}"
else
  LOG_LEVEL="${3:-ERROR}"
  LOG_ARGS="${4:-}"
fi

# Append --tail=1 if not already provided
if [[ ! "$LOG_ARGS" =~ --tail ]]; then
  LOG_ARGS="${LOG_ARGS} --tail=1"
fi

if [[ -z "$KUBE_CONTEXT" || -z "$NAMESPACE" ]]; then
  echo "Usage: $0 <kube_context> <namespace> [log_level] [log_args]"
  echo "log_level defaults to ERROR (e.g. INFO, WARN, ERROR)"
  exit 1
fi

echo "Kube context: $KUBE_CONTEXT"
echo "Namespace: $NAMESPACE"
echo "Log level: $LOG_LEVEL"
echo "-------------------------------------"

kubectl config use-context "$KUBE_CONTEXT"

# Get pods
PODS=$(kubectl get pods -n "$NAMESPACE" \
        -o jsonpath='{.items[*].metadata.name}')

# if no pods found, exit
if [[ -z "$PODS" ]]; then
  echo "No pods found in namespace: $NAMESPACE"
  exit 0
else  
  echo "🔎 Starting pod error check..."
fi

for POD in $PODS; do
  # Get container names (handles multi-container pods)
  CONTAINERS=$(kubectl get pod "$POD" -n "$NAMESPACE" \
      -o jsonpath='{.spec.containers[*].name}')

  for CONTAINER in $CONTAINERS; do
    LOGS=$(kubectl logs "$POD" \
      -n "$NAMESPACE" \
      -c "$CONTAINER" \
      $LOG_ARGS 2>/dev/null \
      | grep '"level":"'"$LOG_LEVEL"'"' || true)

    if [[ -n "$LOGS" ]]; then
      echo "🚨 Found $LOG_LEVEL logs in pod: $POD, container $CONTAINER:"
      echo ""
      while IFS= read -r LOG; do
          TIMESTAMP=$(echo "$LOG" | jq -r '.mdc.timestamp // .timestamp // empty' 2>/dev/null)

          if [[ -n "$TIMESTAMP" ]]; then
              if [[ "$TIMESTAMP" =~ ^[0-9]+$ ]]; then
                  # Epoch timestamp
                  if (( ${#TIMESTAMP} > 10 )); then
                      TS=$((TIMESTAMP / 1000))
                  else
                      TS=$TIMESTAMP
                  fi

                  UTC1=$(TZ="Etc/GMT-1" date -d "@$TS" "+%Y-%m-%dT%H:%M:%S (UTC+1)" 2>/dev/null)
              else
                  # ISO timestamp
                  UTC1=$(TZ="Etc/GMT-1" date -d "$TIMESTAMP" "+%Y-%m-%dT%H:%M:%S (UTC+1)" 2>/dev/null)
              fi

              [[ -n "$UTC1" ]] && echo "🕐 Time (UTC+1): $UTC1"
          fi

          echo "$LOG" | jq '.' 2>/dev/null || echo "$LOG"
          echo ""

      done <<< "$LOGS"
      echo "-------------------------------------"
    else
      echo ""
      echo "✅ No $LOG_LEVEL logs found in pod: $POD, container $CONTAINER"
      echo "-------------------------------------"
    fi
  done
done
