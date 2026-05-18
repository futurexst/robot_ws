# Flask 관제 시스템 - Docker 운영 매뉴얼

ROS 2 Jazzy 기반 Flask 관제 시스템의 도커 빌드/실행 가이드.

## 📁 폴더 구조


web/
├── app.py                          # Flask 메인 (ROS subscriber + REST API)
├── templates/index.html
├── static/{script.js, style.css}
├── requirements.txt                # Python 의존성
├── .env.example                    # 환경변수 템플릿 (커밋용)
├── .env                            # 실제 환경변수 (커밋 금지)
├── .dockerignore
├── .gitignore
├── Dockerfile                      # ros:jazzy-ros-base + Flask
├── entrypoint.sh                   # ROS 환경 source 후 실행
├── docker-compose.yml              # 공통 base (db + web)
├── docker-compose.override.yml     # dev (자동 적용)
└── docker-compose.prod.yml         # prod (명시적 적용)




## 🚀 빠른 시작

### 사전 준비

호스트 PC에서:

1. **호스트 MySQL/MariaDB 끄기** (3306 포트 점유 방지)
```bash
   sudo systemctl stop mysql mariadb 2>/dev/null
   sudo systemctl disable mysql mariadb 2>/dev/null
```

2. **`.env` 파일 생성**
```bash
   cd web
   cp .env.example .env
   chmod 600 .env
   # .env 안 ESP32_IP 등 실제 값으로 수정
```

3. **호스트 ROS 노드 실행** (별도 터미널, 도커와 독립적)
```bash
   # 카메라
   ros2 run [your_pkg] camera_node
   # 인지
   ros2 run [your_pkg] perception_node
```

---

## 🛠 개발(dev) 환경

소스 코드 라이브 마운트 + Flask debug=True. 코드 수정하면 즉시 반영.

```bash
# 첫 빌드 + 실행 (5~15분)
docker compose up --build

# 두 번째부터 (캐시 사용, 빠름)
docker compose up

# 백그라운드로
docker compose up -d
```

브라우저: http://localhost:5000

---

## 🚢 배포(prod) 환경

gunicorn 멀티프로세스 + 자동 재시작 + 로그 로테이션.

```bash
# 빌드 + 백그라운드 실행
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d --build

# 로그 확인
docker compose -f docker-compose.yml -f docker-compose.prod.yml logs -f

# 중지
docker compose -f docker-compose.yml -f docker-compose.prod.yml down
```

> 💡 매번 긴 명령 치기 싫으면 alias 또는 Makefile 사용 (아래 부록 참고)

---

## 📋 자주 쓰는 명령어

### 로그 확인
```bash
docker compose logs -f          # 전체 로그 (실시간)
docker compose logs -f web      # Flask만
docker compose logs -f db       # MariaDB만
docker compose logs --tail=100  # 마지막 100줄만
```

### 컨테이너 상태
```bash
docker compose ps               # 컨테이너 목록 + 상태
docker stats                    # 실시간 CPU/메모리 사용량
```

### 컨테이너 안 들어가기
```bash
# Flask 컨테이너 bash
docker compose exec web bash

# 컨테이너 안에서 ROS 토픽 확인
docker compose exec web bash -c "source /opt/ros/jazzy/setup.bash && ros2 topic list"

# MariaDB CLI 접속
docker compose exec db mariadb -u wslmaster -p wsl_rdb
```

### 중지/정리
```bash
docker compose down              # 컨테이너 중지 (데이터 유지)
docker compose down -v           # + 볼륨 삭제 (DB 데이터 완전 삭제)
docker compose down --rmi all    # + 이미지 삭제 (재빌드 강제)
```

### 재빌드
```bash
docker compose build --no-cache  # 캐시 없이 처음부터
docker compose up --build        # 빌드 후 바로 실행
```

---

## 🌍 다른 환경 배포

### Ubuntu 서버 (x86_64)
WSL2와 동일.
```bash
git clone <repo>
cd <repo>/web
cp .env.example .env
# .env 수정
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d --build
```

### Jetson Orin Nano (ARM64)
**Jetson에서 직접 빌드** (WSL2 이미지는 ARM64에서 안 돌아감).

```bash
# Jetson에서:
git clone <repo>
cd <repo>/web
cp .env.example .env
# .env 수정 (ESP32_IP 등 환경에 맞게)
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d --build
```

베이스 이미지 `ros:jazzy-ros-base`, `mariadb:11`, pip 패키지 모두 ARM64 wheel 지원하므로 Dockerfile/compose 수정 없이 동일하게 빌드됩니다.

> ⚠ JetPack 6 = Ubuntu 22.04 기반. ROS Jazzy는 Ubuntu 24.04 권장이나 컨테이너 안 OS는 24.04라 호스트 OS 무관.

---

## 🩺 트러블슈팅

### Q. `Bind on TCP/IP port: Address already in use`
호스트의 MySQL/MariaDB가 3306 점유 중.
```bash
sudo ss -tlnp | grep 3306
sudo systemctl stop mysql mariadb 2>/dev/null
```

### Q. `ROS 2 import 실패` 또는 토픽이 안 잡힘
컨테이너 안 RMW 확인:
```bash
docker compose exec web bash -c "echo \$RMW_IMPLEMENTATION"
# → rmw_cyclonedds_cpp 가 나와야 함
```
호스트 ROS의 RMW와 일치해야 통신됨. 호스트도 동일하게 설정:
```bash
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
```

### Q. 카메라 화면이 NO SIGNAL
호스트에서 `camera_node`가 안 돌고 있거나, 토픽 이름 불일치.
```bash
# 호스트에서
ros2 topic list | grep image
ros2 topic echo /real/perception/debug_image --once
```

### Q. DB 데이터 완전 초기화하고 싶음
```bash
docker compose down -v       # 볼륨까지 삭제
docker compose up --build    # 다시 띄우면 DB 신규 생성
```

### Q. 이미지 너무 무거움 (디스크 부족)
```bash
docker system df             # 현황 확인
docker system prune -a       # 안 쓰는 이미지/컨테이너 일괄 삭제
```

### Q. WSL2에서 ESP32 접속 안 됨
WSL2 mirrored networking이 켜져있는지 확인. `~/.wslconfig`(Windows):
```ini
[wsl2]
networkingMode=mirrored
```
Windows에서 `wsl --shutdown` 후 재시작.

---

## 📊 dev vs prod 비교 요약

| 항목 | dev (`docker compose up`) | prod (`-f prod.yml up`) |
|---|---|---|
| Flask 모드 | debug=True | debug=False |
| 실행 | `python3 app.py` (개발 서버) | `gunicorn -w 2` (WSGI) |
| 소스 마운트 | ✅ 코드 수정 즉시 반영 | ❌ 이미지에 박힘 |
| 워커 수 | 1 | 2 (`.env`로 조정) |
| 재시작 정책 | `unless-stopped` | `always` |
| 로그 로테이션 | 도커 기본 | 20MB × 5개 |
| 비밀번호 | 약해도 됨 | **반드시 강하게** |

---

## 🔒 prod 배포 전 체크리스트

- [ ] `.env`의 `MYSQL_PASSWORD`, `MYSQL_ROOT_PASSWORD`, `SECRET_KEY` 강력하게 변경
- [ ] `.env` 권한 `chmod 600`
- [ ] `.env`가 `.gitignore`에 들어있는지 확인 (`git check-ignore .env`)
- [ ] `ESP32_IP`가 운영 환경 실제 IP인지 확인
- [ ] `ROS_DOMAIN_ID`가 호스트 ROS 노드와 같은지 확인
- [ ] 호스트 MySQL이 꺼져있는지 확인

---

## 📚 부록: 명령 짧게 쓰기

### Makefile 예시 (web/ 폴더에 `Makefile` 생성)
```makefile
.PHONY: dev prod down logs ps clean

dev:
	docker compose up

dev-build:
	docker compose up --build

prod:
	docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d

prod-build:
	docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d --build

down:
	docker compose down

logs:
	docker compose logs -f

ps:
	docker compose ps

clean:
	docker compose down -v
```

사용: `make dev`, `make prod-build`, `make logs`, ...

---

## 📖 환경변수 레퍼런스

`.env` 파일의 모든 키 설명은 [.env.example](.env.example) 참고.