#!/bin/bash

# Usage: ./restart_s6_service.sh <container_name> <service_name>

# CONTAINER_NAME="$1"
CONTAINER_NAME="duckcount_alpha0.2"
SERVICE_NAME="$1"

if [[ -z "$CONTAINER_NAME" || -z "$SERVICE_NAME" ]]; then
  echo "Usage: $0 <service_name>"
  exit 1
fi

# Path inside the container to the s6 service
SERVICE_PATH="/var/run/s6/services/$SERVICE_NAME"

# Check if the service directory exists in the container
docker exec "$CONTAINER_NAME" test -d "$SERVICE_PATH"
if [[ $? -ne 0 ]]; then
  echo "Error: Service '$SERVICE_NAME' not found in container '$CONTAINER_NAME'."
  exit 2
fi

# Restart the service using s6-svc -r (graceful restart)
docker exec "$CONTAINER_NAME" s6-svc -r "$SERVICE_PATH"
if [[ $? -eq 0 ]]; then
  echo "Service '$SERVICE_NAME' restarted in container '$CONTAINER_NAME'."
else
  echo "Failed to restart service '$SERVICE_NAME' in container '$CONTAINER_NAME'."
  exit 3
fi
