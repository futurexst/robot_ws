# ═══════════════════════════════════════════════════════════════
# Flask 관제 시스템 Dockerfile
#
# 베이스: ros:jazzy-ros-base (Ubuntu 24.04 + ROS 2 Jazzy)
# 아키텍처: 빌드하는 호스트에 따라 자동 (WSL2=amd64, Jetson=arm64)
# 사용자: root (교육/시연용 단순 운영)
# 네트워크: host (compose에서 설정, ROS DDS + ESP32 + MariaDB 통신)
# ═══════════════════════════════════════════════════════════════

FROM ros:jazzy-ros-base

# ─── 빌드 시 출력 버퍼링 끄기 (도커 로그에서 print() 즉시 보기) ───
ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1

# ─── apt 비대화 모드 (설치 중 멈추는 프롬프트 방지) ───
ENV DEBIAN_FRONTEND=noninteractive

# ─── 시스템 패키지 설치 ───
# - python3-pip:           Python 패키지 매니저
# - ros-jazzy-rmw-cyclonedds-cpp:  ws님 호스트와 동일한 DDS 구현
# - ros-jazzy-cv-bridge:   OpenCV ↔ sensor_msgs/Image 변환
# - libgl1, libglib2.0-0:  OpenCV(headless여도 일부 .so 의존)
# - curl:                  컨테이너 내부 healthcheck/디버깅용
# - tzdata:                시간대 설정 (한국 시간 로그)
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3-pip \
    ros-jazzy-rmw-cyclonedds-cpp \
    ros-jazzy-cv-bridge \
    libgl1 \
    libglib2.0-0 \
    curl \
    tzdata \
 && ln -fs /usr/share/zoneinfo/Asia/Seoul /etc/localtime \
 && dpkg-reconfigure -f noninteractive tzdata \
 && rm -rf /var/lib/apt/lists/*

# ─── 작업 디렉토리 ───
WORKDIR /app

# ─── pip 의존성 먼저 설치 (소스 변경 시 캐시 활용) ───
COPY requirements.txt /app/requirements.txt
RUN pip install --no-cache-dir --break-system-packages \
    --prefer-binary -r /app/requirements.txt

# ─── 앱 소스 복사 ───
# (dev에서는 docker-compose가 볼륨 마운트로 덮어씀)
COPY . /app

# ─── 포트 노출 (host network 모드면 무시되지만 문서화 목적) ───
EXPOSE 5000

# ─── ROS 2 환경 진입 + Flask 실행 entrypoint ───
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]

# ─── 기본 CMD: dev 모드 (compose에서 prod는 override) ───
CMD ["python3", "app.py"]