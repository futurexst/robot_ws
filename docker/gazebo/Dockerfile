# Ubuntu 24.04 + ROS 2 Jazzy + Gazebo Harmonic + NVIDIA runtime
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Seoul
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# NVIDIA OpenGL/EGL 런타임 (Gazebo headless rendering용)
ENV NVIDIA_VISIBLE_DEVICES=all
ENV NVIDIA_DRIVER_CAPABILITIES=all

# 기본 패키지
RUN apt-get update && apt-get install -y --no-install-recommends \
    locales \
    curl \
    gnupg2 \
    lsb-release \
    software-properties-common \
    ca-certificates \
    sudo \
    git \
    wget \
    build-essential \
    cmake \
    python3-pip \
    python3-dev \
    python3-numpy \
    python3-opencv \
    && locale-gen en_US en_US.UTF-8 \
    && update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# ROS 2 Jazzy apt source
RUN add-apt-repository universe \
    && curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
        -o /usr/share/keyrings/ros-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main" \
        | tee /etc/apt/sources.list.d/ros2.list > /dev/null

# Gazebo Harmonic apt source (gazebosim 공식)
RUN curl -sSL https://packages.osrfoundation.org/gazebo.gpg \
        -o /usr/share/keyrings/pkgs-osrf-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg] http://packages.osrfoundation.org/gazebo/ubuntu-stable $(. /etc/os-release && echo $UBUNTU_CODENAME) main" \
        | tee /etc/apt/sources.list.d/gazebo-stable.list > /dev/null

# ROS 2 Jazzy + Gazebo Harmonic + ros_gz bridge
RUN apt-get update && apt-get install -y --no-install-recommends \
    ros-jazzy-ros-base \
    ros-jazzy-rmw-cyclonedds-cpp \
    ros-jazzy-cv-bridge \
    ros-jazzy-image-transport \
    ros-jazzy-vision-opencv \
    ros-jazzy-geometry-msgs \
    ros-jazzy-sensor-msgs \
    ros-jazzy-std-msgs \
    ros-jazzy-rclpy \
    ros-jazzy-launch \
    ros-jazzy-launch-ros \
    ros-jazzy-ament-cmake \
    ros-jazzy-ament-cmake-python \
    python3-colcon-common-extensions \
    python3-colcon-mixin \
    python3-rosdep \
    python3-vcstool \
    python3-argcomplete \
    gz-harmonic \
    ros-jazzy-ros-gz \
    ros-jazzy-ros-gz-bridge \
    ros-jazzy-ros-gz-image \
    ros-jazzy-ros-gz-sim \
    ros-jazzy-web-video-server \
    && rm -rf /var/lib/apt/lists/*

# rosdep 초기화
RUN rosdep init && rosdep update --rosdistro=jazzy

# OpenCV ArUco 등 추가 파이썬 패키지
RUN pip3 install --no-cache-dir --break-system-packages \
    opencv-contrib-python==4.10.0.84 \
    numpy

# DDS 설정 (host network 환경에서 토픽 안정성)
ENV RMW_IMPLEMENTATION=rmw_cyclonedds_cpp

# 작업 디렉터리
WORKDIR /root/robot_ws

# Gazebo resource path (host에 bind mount되는 rc_gaze의 worlds/models)
ENV GZ_SIM_RESOURCE_PATH=/root/robot_ws/src/rc_gaze/models:/root/robot_ws/src/rc_gaze/worlds

# Entrypoint
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]