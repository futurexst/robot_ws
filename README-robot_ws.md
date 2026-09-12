# robot_ws — ROS 2 RC카 자율주행 시스템 Docker 인프라

ROS 2 Jazzy 기반 RC카 자율주행 시스템을 **Docker 컨테이너 5개로 재구성**한 운영 환경입니다.

시뮬레이션, 인지 노드, ESP32 브리지, DB, 관제 웹을 각각 컨테이너로 분리하고 하나의 compose로 묶었습니다.

> 1차 프로젝트의 ROS 2 시스템을 컨테이너 환경으로 옮긴 버전입니다.
> 인지 노드와 ESP32 펌웨어 소스는 별도 저장소에 있습니다 → [SkyTrack-RC](https://github.com/futurexst/SkyTrack-RC)
> 이 저장소는 **인프라 구성과 관제 웹**에 집중합니다.

---

## 왜 컨테이너로 옮겼는가

ROS 2 개발에서 반복적으로 겪은 문제가 세 가지였습니다.

**환경 재현이 안 됩니다.** ROS 2 배포판, Gazebo 버전, Python 패키지 버전이 조금씩 달라지면 어제 되던 빌드가 오늘 깨집니다.

**Gazebo와 실기기 환경이 섞입니다.** 시뮬레이션용 패키지와 실물 드라이버가 같은 워크스페이스에 있으면 어느 쪽 문제인지 구분이 어렵습니다.

**GPU와 GUI 설정이 매번 다릅니다.** Gazebo를 컨테이너에서 띄우려면 X11과 NVIDIA 런타임을 넘겨줘야 하고, 이 설정을 매번 손으로 맞추면 실수가 납니다.

각 역할을 컨테이너로 분리하고 compose에 고정하면, 어느 머신에서든 `docker compose up` 한 번으로 같은 환경이 뜹니다.

---

## 서비스 구성

| 서비스 | 이미지 | 역할 |
|---|---|---|
| `gazebo` | `rc_gaze:jazzy-harmonic` | Gazebo Harmonic 시뮬레이션 (NVIDIA GPU) |
| `rc_robot` | `rc_robot_pkg:jazzy` | 카메라 + ArUco 인식 |
| `uros` | `micro_ros_agent:jazzy` | ESP32 Wi-Fi UDP 8888 브리지 |
| `db` | `mariadb:11` | 관제 데이터 저장소 |
| `web` | `wsl-control-web` | Flask 관제 대시보드 |

```
ESP32 ──(Wi-Fi UDP)── uros ──┐
                             ├── ROS 2 토픽 ──┬── rc_robot (카메라·ArUco)
Gazebo ──────────────────────┘                └── web (Flask 관제) ── db (MariaDB)
```

---

## 구조

```
robot_ws/
├── docker/
│   ├── docker-compose.yml            통합 base (5개 서비스)
│   ├── docker-compose.dev.yml        dev override
│   ├── docker-compose.prod.yml       prod override
│   ├── .env.example                  환경변수 템플릿
│   ├── up-all.sh / down-all.sh       일괄 기동·종료
│   │
│   ├── gazebo/                       Dockerfile · entrypoint
│   ├── rc_robot_pkg/                 Dockerfile · entrypoint
│   ├── uros/                         Dockerfile · entrypoint + micro-ROS Agent
│   └── web/                          Flask 관제 웹 + MariaDB
│       ├── app.py                    관제 서버
│       ├── templates/  static/
│       └── docker-compose.override.yml
│
├── src/uros/                         micro-ROS 메시지 정의
└── docker/README.md                  상세 운영 가이드
```

**운영 가이드 전문은 [docker/README.md](docker/README.md)** 에 있습니다. 폴더 트리, 서비스별 개별 기동, 환경변수, 문제 해결까지 정리돼 있습니다.

---

## 설계 판단

### base / dev / prod compose 3단 분리

compose 파일 하나에 개발용 설정과 운영용 설정을 함께 넣으면, 개발 중 바꾼 값이 그대로 운영에 나갑니다.

공통 정의는 `docker-compose.yml`에 두고, 소스 볼륨 마운트나 디버그 로그 같은 개발 전용 설정은 `docker-compose.dev.yml`로 분리했습니다. 실행할 때 두 파일을 겹쳐 쓰는 방식입니다.

```bash
docker compose -f docker-compose.yml -f docker-compose.dev.yml up -d
```

### 통합 기동과 개별 기동을 모두 지원

개발 중에는 한 서비스만 재시작하는 경우가 훨씬 많습니다. 인지 노드를 고칠 때마다 Gazebo까지 내렸다 올리면 시간이 낭비됩니다.

그래서 각 서비스 폴더에 개별 `docker-compose.yml`을 따로 두고, 전체 기동은 상위 통합 compose와 `up-all.sh`로 처리했습니다.

```bash
# 개발 — 해당 서비스만
cd docker/rc_robot_pkg && docker compose up -d

# 전체 기동
cd docker && ./up-all.sh
```

### 시크릿 분리

ESP32 IP, Flask SECRET_KEY, DB 비밀번호를 `.env`로 빼고 `.gitignore`에 넣었습니다. 저장소에는 `.env.example`만 올려 어떤 값이 필요한지 알 수 있게 했습니다.

### GUI·GPU 패스스루

Gazebo 컨테이너에 X11 소켓과 `DISPLAY`를 넘기고 NVIDIA 런타임을 지정해, 호스트 화면에 시뮬레이터 창이 그대로 뜨도록 구성했습니다.

---

## 관제 대시보드

`docker/web/app.py` (약 900줄)

Flask 서버가 ROS 2 토픽 상태와 주행 로그를 웹으로 노출하고 MariaDB에 기록합니다. 터미널 여러 개를 띄우지 않고 브라우저 한 화면에서 로봇 상태를 보기 위해 만들었습니다.

---

## 빠른 시작

```bash
git clone https://github.com/futurexst/robot_ws.git
cd robot_ws/docker

# 환경변수 설정
cp .env.example .env
cp web/.env.example web/.env
# web/.env 에서 ESP32_IP, SECRET_KEY 등 수정

chmod +x up-all.sh down-all.sh

# 전체 기동
./up-all.sh

# 종료
./down-all.sh
```

---

## 환경

- Ubuntu 24.04 / WSL2
- ROS 2 Jazzy
- Gazebo Harmonic
- Docker / Docker Compose
- NVIDIA Container Toolkit (Gazebo GPU 렌더링)
- ESP32-WROOM-32 + micro-ROS (Wi-Fi UDP)
- MariaDB 11 / Flask

### 이미지 배포

빌드한 이미지는 Docker Hub([kws86dockerhub](https://hub.docker.com/u/kws86dockerhub))에 올려
팀원들이 같은 환경을 내려받아 쓰도록 했습니다.

| 이미지 | 역할 |
|---|---|
| `rc_robot_pkg` | 카메라 + ArUco 인식 노드 |
| `micro_ros_agent` | ESP32 Wi-Fi UDP 브리지 |
| `wsl-control-web` | Flask 관제 대시보드 |

---

## 관련 저장소

| 저장소 | 내용 |
|---|---|
| [SkyTrack-RC](https://github.com/futurexst/SkyTrack-RC) | 이 시스템의 ROS 2 노드·ESP32 펌웨어 소스 |
| [ros2-nav-hardware-bridge](https://github.com/futurexst/ros2-nav-hardware-bridge) | ESP32 UART 브리지, LiDAR 장애물 인지·경로 추종 |
