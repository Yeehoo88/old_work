#!/bin/bash

if [ -z "$1" ]; then
  echo "Usage: $0 <string>"
  exit 1
fi

input="$1"

decoded=$(echo "$input" | base64 --decode 2>/dev/null)

if [ $? -eq 0 ]; then
  re_encoded=$(echo -n "$decoded" | base64 | tr -d '\n')
  clean_input=$(echo -n "$input" | tr -d '\n')
  
  if [ "$re_encoded" == "$clean_input" ] && [ -n "$decoded" ]; then
    echo "Base64 found. Decoding:"
    echo "$decoded"
    exit 0
  fi
fi

echo "Not a base64 string. Encoding:"
echo -n "$input" | base64