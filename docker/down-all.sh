#!/bin/bash
# 사용법:
#   ./down-all.sh             → 전체 서비스 종료 (볼륨 유지)
#   ./down-all.sh -v          → 전체 종료 + named volume 삭제 (uros 재빌드 필요)
#
#   ./down-all.sh --unified   → 통합 compose down (볼륨 유지)
#   ./down-all.sh --unified -v → 통합 compose down + named volume 삭제

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

UNIFIED=false
PASSTHROUGH_ARGS=()

for arg in "$@"; do
    case "$arg" in
        --unified) UNIFIED=true ;;
        *)         PASSTHROUGH_ARGS+=("$arg") ;;
    esac
done

if $UNIFIED; then
    echo "[down-all] 통합 compose down 중..."
    docker compose \
        -f "${SCRIPT_DIR}/docker-compose.yml" \
        down "${PASSTHROUGH_ARGS[@]}"
    echo "[down-all] 완료"
    exit 0
fi

# 개별 compose 모드
echo "[down-all] gazebo 종료 중..."
docker compose -f "${SCRIPT_DIR}/gazebo/docker-compose.yml" down "${PASSTHROUGH_ARGS[@]}" 2>/dev/null || true

echo "[down-all] rc_robot_pkg 종료 중..."
docker compose -f "${SCRIPT_DIR}/rc_robot_pkg/docker-compose.yml" down "${PASSTHROUGH_ARGS[@]}"

echo "[down-all] micro_ros_agent 종료 중..."
docker compose -f "${SCRIPT_DIR}/uros/docker-compose.yml" down "${PASSTHROUGH_ARGS[@]}"

echo "[down-all] db + web 종료 중..."
docker compose -f "${SCRIPT_DIR}/web/docker-compose.yml" down "${PASSTHROUGH_ARGS[@]}" 2>/dev/null || true

echo "[down-all] 완료"
