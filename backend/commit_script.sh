#!/bin/bash
set -e

# Group 1
git add alembic/versions/20260828_1631_281e6676c641_add_areamodel.py
git add alembic/versions/20260828_2339_6ecb99776c5b_add_area_provider_mappings.py
git add app/domain/entities/area_mapping.py
git add app/domain/interfaces/area_mapping_repository.py
git add app/domain/interfaces/area_repository.py
git add app/domain/exceptions/area_exceptions.py
git add app/prediction/exceptions.py
git add app/persistence/models/area.py
git add app/persistence/models/area_mapping.py
git add app/persistence/repositories/area_mapping_repository.py
git add app/persistence/repositories/area_repository.py
git add app/persistence/repositories/prediction_repository.py
git add app/api/v1/mappers/prediction_mapper.py
git add app/api/v1/services/area_service.py
git add app/api/v1/services/prediction_generation_service.py
git add app/api/v1/dependencies/area.py
git add app/api/v1/dependencies/prediction.py
git add app/api/v1/routers/areas.py
git add app/api/v1/routers/flood_status.py
git add app/api/v1/schemas/area.py
git add app/api/v1/schemas/prediction.py
git add app/api/v1/error_handler.py
git add app/collectors/providers/bmkg/collector.py
git add app/collectors/providers/bmkg/config.py
git commit -m "feat(area): implement dynamic provider mapping and fix legacy prediction schemas"

# Group 2
git add app/persistence/models/scheduler_state.py
git add app/persistence/registry.py
git add alembic/versions/20260829_0055_0cf9f2085577_add_scheduler_state.py
git commit -m "feat(db): add scheduler_state for continuous heartbeat election"

# Group 3 & 4
git add app/scheduler/tasks.py
git add app/lifespan.py
git add app/config/settings.py
git commit -m "feat(scheduler): implement continuous heartbeat election with postgresql clock authority and partial cycle resume"

echo "All commits done successfully."
