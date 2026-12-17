#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

if ! bundle check; then
  bundle install
fi

if [[ ! -x node_modules/.bin/uglifyjs ]]; then
  npm install --include=dev --no-audit --no-fund
fi

npm run build:js

exec bundle exec jekyll serve \
  --host 127.0.0.1 \
  --port 4001 \
  --livereload \
  --livereload-port 35730
