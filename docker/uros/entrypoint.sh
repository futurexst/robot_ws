#!/bin/bash
set -e

source /opt/ros/jazzy/setup.bash

WS_DIR=/root/uros_ws

cd "${WS_DIR}"

# install/setup.bash 없으면 최초 1회 빌드
# micro-ROS-Agent superbuild는 외부 라이브러리 다운로드로 10~20분 소요
if [ ! -f "${WS_DIR}/install/setup.bash" ]; then
    echo "[entrypoint] 최초 빌드 시작 (drive_base_msgs, micro_ros_msgs, micro_ros_agent)"
    echo "[entrypoint] 주의: micro-ROS-Agent superbuild는 외부 라이브러리 다운로드로 10~20분 소요됩니다."
    rosdep update
    rosdep install --from-paths src --ignore-src -r -y || true
    colcon build --symlink-install \
        --packages-select drive_base_msgs micro_ros_msgs micro_ros_agent || true
fi

if [ -f "${WS_DIR}/install/setup.bash" ]; then
    source "${WS_DIR}/install/setup.bash"
fi

cat <<'EOF' >> /root/.bashrc
source /opt/ros/jazzy/setup.bash
[ -f /root/uros_ws/install/setup.bash ] && source /root/uros_ws/install/setup.bash
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
alias cb='cd /root/uros_ws && colcon build --symlink-install --packages-select micro_ros_agent'
EOF

exec "$@"
