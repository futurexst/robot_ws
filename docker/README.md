# robot_ws Docker 운영 가이드

## 1. 구조 개요

### 1.1 폴더 트리

```
docker/
├── docker-compose.yml          # 통합 base compose (5개 서비스)
├── docker-compose.dev.yml      # 통합 dev override
├── docker-compose.prod.yml     # 통합 prod override
├── .env.example                # 통합 환경변수 템플릿
├── .env                        # 실제 환경변수 (git 제외)
├── up-all.sh                   # 기동 스크립트
├── down-all.sh                 # 종료 스크립트
├── gazebo/                     # Gazebo 시뮬레이션 (NVIDIA GPU)
│   ├── Dockerfile
│   ├── docker-compose.yml      # 개별 운영용
│   └── entrypoint.sh
├── rc_robot_pkg/               # RC 로봇 패키지 (카메라 + ArUco 인식)
│   ├── Dockerfile
│   ├── docker-compose.yml      # 개별 운영용
│   └── entrypoint.sh
├── uros/                       # micro-ROS Agent (ESP32 UDP 브릿지)
│   ├── Dockerfile
│   ├── docker-compose.yml      # 개별 운영용
│   └── entrypoint.sh
└── web/                        # Flask 관제 웹 + MariaDB
    ├── Dockerfile
    ├── docker-compose.yml      # 개별 운영용 base
    ├── docker-compose.override.yml  # 개별 dev (자동 병합)
    ├── docker-compose.prod.yml      # 개별 prod
    ├── .env.example
    ├── .env
    └── app.py, templates/, static/, ...
```

### 1.2 서비스 목록

| 서비스명 | 이미지 | 컨테이너명 | 역할 |
|---|---|---|---|
| `gazebo` | `rc_gaze:jazzy-harmonic` | `rc_gaze_sim` | Gazebo Harmonic 시뮬레이션 |
| `rc_robot` | `rc_robot_pkg:jazzy` | `rc_robot_pkg` | 카메라 + ArUco 인식 |
| `uros` | `micro_ros_agent:jazzy` | `micro_ros_agent` | ESP32 Wi-Fi UDP 8888 브릿지 |
| `db` | `mariadb:11` | `wsl_mariadb` | 관제 데이터 저장소 |
| `web` | `wsl-control-web:latest` | `wsl_web` | Flask 관제 대시보드 |

---

## 2. 빠른 시작

### 2.1 최초 설정

```bash
cd ~/robot_ws/docker

# 환경변수 설정
cp .env.example .env
cp web/.env.example web/.env
# web/.env 열어서 ESP32_IP, SECRET_KEY 등 수정

# 실행 권한
chmod +x up-all.sh down-all.sh
```

### 2.2 개별 서비스 기동 (개발 — 가장 자주 사용)

```bash
# 해당 폴더에서 직접
cd ~/robot_ws/docker/rc_robot_pkg && docker compose up -d
cd ~/robot_ws/docker/uros         && docker compose up -d
cd ~/robot_ws/docker/gazebo       && docker compose up -d
cd ~/robot_ws/docker/web          && docker compose up -d   # dev 자동
cd ~/robot_ws/docker/web          && docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d

# 재빌드
cd ~/robot_ws/docker/rc_robot_pkg && docker compose up -d --build
```

### 2.3 스크립트로 묶음 기동

```bash
cd ~/robot_ws/docker

./up-all.sh                      # rc_robot + uros (개별 compose)
./up-all.sh --with-gazebo        # + gazebo
./up-all.sh --with-web           # + db + web
./up-all.sh --all                # 전체 (개별 compose)

./up-all.sh --unified            # 통합 compose dev 모드 전체
./up-all.sh --unified --prod     # 통합 compose prod 모드 전체
./up-all.sh --unified --build    # 통합 + 이미지 재빌드

./down-all.sh                    # 전체 종료
./down-all.sh -v                 # 전체 종료 + named volume 삭제
./down-all.sh --unified          # 통합 compose down
./down-all.sh --unified -v       # 통합 compose down + volume 삭제
```

### 2.4 통합 compose 서비스 선택 기동

```bash
cd ~/robot_ws/docker

# rc_robot + uros만 dev 모드로
docker compose -f docker-compose.yml -f docker-compose.dev.yml up -d rc_robot uros

# db + web만 prod 모드로
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d db web
```

---

## 3. 서비스별 상세

### 3.1 gazebo

- **베이스**: `ubuntu:24.04` (ROS 2 Jazzy + Gazebo Harmonic 직접 설치)
- **요구사항**: NVIDIA GPU + nvidia-container-toolkit
- **소스 마운트**: `~/robot_ws/src/rc_gaze` → `/root/robot_ws/src/rc_gaze`
- **빌드**: entrypoint 최초 실행 시 `colcon build --packages-select rc_gaze`

### 3.2 rc_robot_pkg

- **베이스**: `ros:jazzy-ros-base`
- **소스 마운트**: `~/robot_ws/src/rc_robot_pkg` → `/root/robot_ws/src/rc_robot_pkg`
- **디바이스**: `/dev/video0` (WSL2 usbipd 웹캠)
- **빌드**: entrypoint 최초 실행 시 colcon build (Python, 수 초)

### 3.3 uros (micro-ROS Agent)

- **베이스**: `ros:jazzy-ros-base`
- **소스 마운트**: `src/uros/{micro-ROS-Agent, drive_base, micro_ros_msgs}`
- **⚠ 최초 빌드**: micro-ROS-Agent C++ superbuild → 외부 라이브러리 다운로드로 **10~20분** 소요
- **빌드 캐시**: named volume (`robot_ws_uros_build`, `robot_ws_uros_install`)으로 재시작 시 재빌드 없음
- **재빌드 방법**: `docker volume rm robot_ws_uros_build robot_ws_uros_install robot_ws_uros_log`

### 3.4 db (MariaDB)

- **이미지**: `mariadb:11`
- **영속 데이터**: named volume `robot_ws_mariadb_data`
- **healthcheck**: `healthcheck.sh --connect --innodb_initialized` (web 서비스 의존)

### 3.5 web (Flask)

- **베이스**: `ros:jazzy-ros-base`
- **WORKDIR**: `/app`
- **dev**: 소스 마운트 + `python3 app.py`
- **prod**: gunicorn (`-w 2 --threads 2`)
- **설정**: `web/.env` (ESP32_IP, DB 접속 정보, SECRET_KEY 등)

---

## 4. 환경변수 설정

### 4.1 `docker/.env`

통합 compose의 `db` 서비스 compose-level 변수 치환용.

```
MYSQL_ROOT_PASSWORD=rootpass
MYSQL_DATABASE=wsl_rdb
MYSQL_USER=wslmaster
MYSQL_PASSWORD=123
```

### 4.2 `docker/web/.env`

Flask 서비스 컨테이너 내부 환경변수. 상세 설정은 `web/.env.example` 참고.

```
FLASK_PORT=5000
ESP32_IP=http://192.168.0.10
SECRET_KEY=...
ROS_DOMAIN_ID=0
RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
...
```

> **동기화 주의**: `docker/.env`의 `MYSQL_*` 값과 `docker/web/.env`의 `MYSQL_*` 값이 일치해야 합니다.

---

## 5. Named Volume 관리

### 5.1 목록

| Docker Volume 이름 | 용도 |
|---|---|
| `robot_ws_uros_build` | micro-ROS-Agent C++ 빌드 결과 |
| `robot_ws_uros_install` | micro-ROS-Agent install |
| `robot_ws_uros_log` | colcon log |
| `robot_ws_mariadb_data` | MariaDB 데이터 영속 |

> `name: robot_ws` 설정으로 개별/통합 compose 모두 같은 볼륨을 공유합니다.

### 5.2 uros 재빌드

```bash
# 볼륨 삭제 후 재기동하면 자동 재빌드 (10~20분)
docker volume rm robot_ws_uros_build robot_ws_uros_install robot_ws_uros_log
cd ~/robot_ws/docker/uros && docker compose up -d
```

---

## 6. 운영 (prod)

### 6.1 prod 기동

```bash
cd ~/robot_ws/docker

# 통합 prod (전체)
./up-all.sh --unified --prod

# 선택적 prod
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d db web
```

### 6.2 로그 확인

```bash
docker logs -f wsl_web
docker logs -f wsl_mariadb
docker logs -f rc_robot_pkg
docker logs -f micro_ros_agent
```

### 6.3 자동 재시작

prod override 적용 시 `restart: always` → 호스트 재부팅 후 자동 복구.
개별 compose는 `restart` 없음 (개발 중 의도치 않은 재시작 방지).

---

## 7. 트러블슈팅

| 증상 | 원인 | 조치 |
|---|---|---|
| uros 기동 후 바로 종료 | 최초 빌드 중 에러 | `docker logs micro_ros_agent` 확인, 빌드 실패 시 볼륨 삭제 후 재시도 |
| web이 db 기다리다 종료 | MariaDB 초기화 지연 | healthcheck retries=20 (100초) 내 정상 → 대기, 초과 시 `docker logs wsl_mariadb` |
| rc_robot 웹캠 못 찾음 | /dev/video0 미연결 | WSL2: `usbipd attach --wsl --busid <ID>` 후 재기동 |
| ROS 토픽 안 보임 | DDS 도메인 불일치 | 모든 서비스 `ROS_DOMAIN_ID=0` 확인 |
| volume 이름 충돌 | name: 없는 구 버전 실행 | `docker volume ls`로 확인, 불필요 볼륨 삭제 |
