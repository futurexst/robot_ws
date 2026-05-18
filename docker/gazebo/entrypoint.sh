#!/bin/bash
set -e

# ROS 2 환경
source /opt/ros/jazzy/setup.bash

WS_DIR=/root/robot_ws

cd "${WS_DIR}"

# install/setup.bash이 없으면 최초 1회 colcon build
if [ ! -f "${WS_DIR}/install/setup.bash" ]; then
    echo "[entrypoint] 최초 빌드 수행: colcon build --symlink-install"
    colcon build --symlink-install --packages-select rc_gaze || true
fi

# 워크스페이스 overlay
if [ -f "${WS_DIR}/install/setup.bash" ]; then
    source "${WS_DIR}/install/setup.bash"
fi

# Gazebo resource path (mount된 rc_gaze 안의 models/worlds 인식)
export GZ_SIM_RESOURCE_PATH="${WS_DIR}/src/rc_gaze/models:${WS_DIR}/src/rc_gaze/worlds:${GZ_SIM_RESOURCE_PATH}"

# 자동완성용 alias
cat <<'EOF' >> /root/.bashrc
source /opt/ros/jazzy/setup.bash
[ -f /root/robot_ws/install/setup.bash ] && source /root/robot_ws/install/setup.bash
export GZ_SIM_RESOURCE_PATH=/root/robot_ws/src/rc_gaze/models:/root/robot_ws/src/rc_gaze/worlds:${GZ_SIM_RESOURCE_PATH}
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
alias cb='cd /root/robot_ws && colcon build --symlink-install --packages-select rc_gaze'
alias cba='cd /root/robot_ws && colcon build --symlink-install'
alias sim='ros2 launch rc_gaze gazebo_lane.launch.py'
EOF

exec "$@"