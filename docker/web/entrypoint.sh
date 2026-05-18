#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# 컨테이너 시작 시 ROS 2 환경 활성화 후 메인 명령 실행
# CMD로 넘어온 명령을 그대로 exec (dev=app.py, prod=gunicorn)
# ═══════════════════════════════════════════════════════════════

set -e

# ─── ROS 2 Jazzy 환경 source ───
# (rclpy, cv_bridge 등이 PYTHONPATH/LD_LIBRARY_PATH에 등록됨)
source /opt/ros/jazzy/setup.bash

# ─── 디버깅용 정보 출력 ───
echo "════════════════════════════════════════════════"
echo " Flask 관제 컨테이너 시작"
echo "  ROS_DISTRO       = ${ROS_DISTRO}"
echo "  ROS_DOMAIN_ID    = ${ROS_DOMAIN_ID:-0}"
echo "  RMW_IMPLEMENTATION = ${RMW_IMPLEMENTATION:-default}"
echo "  FLASK_HOST       = ${FLASK_HOST:-0.0.0.0}"
echo "  FLASK_PORT       = ${FLASK_PORT:-5000}"
echo "  FORCE_MOCK_MODE  = ${FORCE_MOCK_MODE:-0}"
echo "  MYSQL_HOST       = ${MYSQL_HOST:-127.0.0.1}:${MYSQL_PORT:-3306}"
echo "  ESP32_IP         = ${ESP32_IP:-unset}"
echo "════════════════════════════════════════════════"

# ─── CMD 또는 docker run 인자 그대로 실행 ───
exec "$@"