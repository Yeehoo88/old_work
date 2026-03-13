#!/bin/bash

CI_BOT_TOKEN=$1
BRANCH_NAME=$2
FILE_PATTERN=$3
GITLAB_API_URL=$4

CI_BOT_TOKEN=$(echo "$CI_BOT_TOKEN" | tr -d '"')
BRANCH_NAME=$(echo "$BRANCH_NAME" | tr -d '"')
FILE_PATTERN=$(echo "$FILE_PATTERN" | tr -d '"')
GITLAB_API_URL=$(echo "$GITLAB_API_URL" | tr -d '"')

error_exit() {
  echo "Error: $1"
  exit 1
}

get_all_projects() {
  local page=1
  local per_page=100
  local all_projects=()

  while true; do
    projects=$(curl --silent --header "PRIVATE-TOKEN: $CI_BOT_TOKEN" "$GITLAB_API_URL/projects?page=$page&per_page=$per_page")
    
    if [ -z "$projects" ] || [ "$projects" == "[]" ]; then
      break
    fi

    all_projects+=("$projects")

    page=$((page + 1))
  done

  echo "${all_projects[@]}"
}

echo "Fetching all projects..."
PROJECTS=$(get_all_projects)

if [ -z "$PROJECTS" ] || [ "$PROJECTS" == "[]" ]; then
  error_exit "Failed to retrieve project list. Check your GitLab API access."
fi

echo "$PROJECTS" | jq -c '.[]' | while read -r project; do
  PROJECT_ID=$(echo "$project" | jq -r '.id')
  PROJECT_HTTP_URL=$(echo "$project" | jq -r '.http_url_to_repo')
  PROJECT_PATH=$(echo "$project" | jq -r '.path_with_namespace')

  echo "Processing project: $PROJECT_PATH (ID: $PROJECT_ID)"

  if [ "$PROJECT_HTTP_URL" == "null" ] || [ "$PROJECT_PATH" == "null" ]; then
    echo "Skipping invalid project: $PROJECT_PATH"
    continue
  fi

  AUTHENTICATED_REPO_URL=$(echo "$PROJECT_HTTP_URL" | sed "s|https://|https://oauth2:$CI_BOT_TOKEN@|")
  echo "Cloning repository..."

  TEMP_DIR=$(mktemp -d)
  if ! git clone --branch "$BRANCH_NAME" "$AUTHENTICATED_REPO_URL" "$TEMP_DIR"; then
    echo "Failed to clone repository: $PROJECT_PATH. Skipping..."
    continue
  fi

  cd "$TEMP_DIR" || { echo "Failed to enter directory $TEMP_DIR. Skipping..."; rm -rf "$TEMP_DIR"; continue; }

  echo "Searching for files matching: $FILE_PATTERN"
  FILES_TO_DELETE=$(find . -type f -name "$FILE_PATTERN")

  if [ -z "$FILES_TO_DELETE" ]; then
    echo "No files found matching '$FILE_PATTERN' in project: $PROJECT_PATH."
  else
    echo "Deleting files:"
    echo "$FILES_TO_DELETE"

    git rm -f $FILES_TO_DELETE
    git add -u

    if ! git diff --cached --quiet || ! git diff HEAD --quiet; then
      git config user.email "ci-bot@ci.bot"
      git config user.name "CI bot"
      git commit -m "Automatic cleanup of files matching: "$FILE_PATTERN""

      echo "Pushing changes..."
      if ! git push "$AUTHENTICATED_REPO_URL" "$BRANCH_NAME"; then
        echo "Failed to push changes to project: $PROJECT_PATH. Skipping..."
      else
        echo "Changes pushed to repository: $PROJECT_PATH"
      fi
    else
      echo "No changes to commit in project: $PROJECT_PATH"
    fi
  fi

  cd ..
  rm -rf "$TEMP_DIR"
  echo "Cleanup completed for project: $PROJECT_PATH"
done

echo "All projects processed."