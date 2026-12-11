#!/bin/bash
#
# /opt/stac_api_staging/bin/deploy_stac_api_staging.sh

ARTEFACT_BASE=/opt/stac_api_staging/artefacts/_build
DEPLOY_TARGET=/home/stacapi/run/

echo "running deploy of staging"

echo "stopping app"

sudo /usr/bin/systemctl stop stac_api_ex.service

echo "syncing files"

rsync --delete -avz $ARTEFACT_BASE $DEPLOY_TARGET

echo "running migration"

# Export everything in .env: the service gets the same file via EnvironmentFile,
# and runtime.exs needs STAC_API_KEY and STAC_API_KEY_RO for the migration too.
set -a
source $DEPLOY_TARGET/.env
set +a

migrate_status=0
${DEPLOY_TARGET}/_build/prod/rel/stac_api/bin/migrate || migrate_status=$?

echo "restarting app"

sudo /usr/bin/systemctl start stac_api_ex.service

if [ "$migrate_status" -ne 0 ]; then
  echo "MIGRATION FAILED (exit $migrate_status), the app runs on the old schema" >&2
  exit 1
fi
