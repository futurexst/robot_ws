FROM ros:jazzy-ros-base

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Seoul
ENV RMW_IMPLEMENTATION=rmw_cyclonedds_cpp

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    git \
    libssl-dev \
    libtinyxml2-dev \
    python3-colcon-common-extensions \
    python3-rosdep \
    ros-jazzy-rmw-cyclonedds-cpp \
    ros-jazzy-ament-cmake \
    ros-jazzy-rosidl-default-generators \
    ros-jazzy-rosidl-default-runtime \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /root/uros_ws

# RUN을 bash로 실행 (setup.bash는 bash 전용 문법 사용)
SHELL ["/bin/bash", "-c"]

# ── 소스를 이미지에 포함 + 빌드 (pull만으로 즉시 실행) ──
COPY src/ /root/uros_ws/src/
RUN . /opt/ros/jazzy/setup.bash && \
    rosdep update && \
    (rosdep install --from-paths src --ignore-src -r -y || true) && \
    colcon build --symlink-install \
        --packages-select drive_base_msgs micro_ros_msgs micro_ros_agent


# 문서용: network_mode: host 환경에서는 포트 매핑 불필요
EXPOSE 8888/udp

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
CMD ["ros2", "run", "micro_ros_agent", "micro_ros_agent", "udp4", "--port", "8888"]
