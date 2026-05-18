#!/bin/bash
# 사용법:
#   ./up-all.sh                         → rc_robot_pkg + uros 기동 (개별 compose)
#   ./up-all.sh --with-gazebo           → + gazebo
#   ./up-all.sh --with-web              → + db + web
#   ./up-all.sh --all                   → 전체 (gazebo + rc_robot + uros + db + web)
#   ./up-all.sh --build                 → 이미지 재빌드 (위 옵션과 조합 가능)
#
#   ./up-all.sh --unified               → 통합 compose dev 모드 (전체 서비스)
#   ./up-all.sh --unified --prod        → 통합 compose prod 모드
#   ./up-all.sh --unified --build       → 통합 compose + 이미지 재빌드
#   ※ --unified 시 --with-gazebo, --with-web, --all 옵션은 무시됨 (통합=전체)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

WITH_GAZEBO=false
WITH_WEB=false
UNIFIED=false
PROD=false
EXTRA_ARGS=()

for arg in "$@"; do
    case "$arg" in
        --with-gazebo) WITH_GAZEBO=true ;;
        --with-web)    WITH_WEB=true ;;
        --all)         WITH_GAZEBO=true; WITH_WEB=true ;;
        --unified)     UNIFIED=true ;;
        --prod)        PROD=true ;;
        *)             EXTRA_ARGS+=("$arg") ;;
    esac
done

if $UNIFIED; then
    if $PROD; then
        echo "[up-all] 통합 compose prod 모드 기동 중..."
        docker compose \
            -f "${SCRIPT_DIR}/docker-compose.yml" \
            -f "${SCRIPT_DIR}/docker-compose.prod.yml" \
            up -d "${EXTRA_ARGS[@]}"
    else
        echo "[up-all] 통합 compose dev 모드 기동 중..."
        docker compose \
            -f "${SCRIPT_DIR}/docker-compose.yml" \
            -f "${SCRIPT_DIR}/docker-compose.dev.yml" \
            up -d "${EXTRA_ARGS[@]}"
    fi
    echo "[up-all] 완료"
    exit 0
fi

# 개별 compose 모드
if $WITH_GAZEBO; then
    echo "[up-all] gazebo 기동 중..."
    docker compose -f "${SCRIPT_DIR}/gazebo/docker-compose.yml" up -d "${EXTRA_ARGS[@]}"
fi

echo "[up-all] rc_robot_pkg 기동 중..."
docker compose -f "${SCRIPT_DIR}/rc_robot_pkg/docker-compose.yml" up -d "${EXTRA_ARGS[@]}"

echo "[up-all] micro_ros_agent 기동 중..."
docker compose -f "${SCRIPT_DIR}/uros/docker-compose.yml" up -d "${EXTRA_ARGS[@]}"

if $WITH_WEB; then
    echo "[up-all] db + web 기동 중..."
    docker compose -f "${SCRIPT_DIR}/web/docker-compose.yml" up -d "${EXTRA_ARGS[@]}"
fi

echo "[up-all] 완료"
