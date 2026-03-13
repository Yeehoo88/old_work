#!/bin/bash
BASE_URL="https://nexus.example.com/service/rest/v1/components"
REPO="repo_name"
USER="user_name"
PASSWORD="pwd"
BLOBSTORE="blobstore"


CONTINUATION_TOKEN=""
URL="$BASE_URL?repository=$REPO&blobStoreName=$BLOBSTORE"

while true; do
  RESPONSE=$(curl -s -u "$USER:$PASSWORD" -X GET "$URL")

  echo "$RESPONSE" | jq -r '.items[] | select(.name and .version) | "\(.name):\(.version)"'

  CONTINUATION_TOKEN=$(echo "$RESPONSE" | jq -r '.continuationToken')

  if [ "$CONTINUATION_TOKEN" == "null" ]; then
    echo "All done."
    break
  fi

  URL="$BASE_URL?repository=$REPO&blobStoreName=$BLOBSTORE&continuationToken=$CONTINUATION_TOKEN"
done
