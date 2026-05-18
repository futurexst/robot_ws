#!/bin/bash
set -e

source /opt/ros/jazzy/setup.bash

WS_DIR=/root/robot_ws

cd "${WS_DIR}"

# install/setup.bash 없으면 최초 1회 colcon build (Python 패키지, 수 초 소요)
if [ ! -f "${WS_DIR}/install/setup.bash" ]; then
    echo "[entrypoint] 최초 빌드: colcon build --symlink-install --packages-select rc_robot_pkg"
    colcon build --symlink-install --packages-select rc_robot_pkg || true
fi

if [ -f "${WS_DIR}/install/setup.bash" ]; then
    source "${WS_DIR}/install/setup.bash"
fi

cat <<'EOF' >> /root/.bashrc
source /opt/ros/jazzy/setup.bash
[ -f /root/robot_ws/install/setup.bash ] && source /root/robot_ws/install/setup.bash
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
alias cb='cd /root/robot_ws && colcon build --symlink-install --packages-select rc_robot_pkg'
alias cba='cd /root/robot_ws && colcon build --symlink-install'
EOF

exec "$@"
