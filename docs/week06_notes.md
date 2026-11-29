# Buoi 6 - Docker, Testing, CI

## Moi truong
- OS: Windows 11 + Docker Desktop (Engine 29.9.3, Compose v5.7.0, linux/x86_64)
- Python: 3.14.7 (.venv) / 3.14.10 (image `python:3.14-slim`) / 3.14 (CI)
- Node: 26.7.0 (may), 22-alpine (image build), 22.12.0 (CI); npm 11.19.0
- PostgreSQL `coursehub` van chay tren may host, cong 5432

## Thay doi trong buoi nay
| File | Noi dung |
|---|---|
| `.dockerignore` | Khong gui `.git`, `.venv`, `node_modules`, `dist`, `backend/.env`, `backend/.env.docker`, `frontend/.env*` vao build context |
| `backend/Dockerfile` | `python:3.14-slim` (cung phien ban voi .venv), chi cai `requirements.txt`, chay Uvicorn `--host 0.0.0.0 --port 8000`, khong `--reload` |
| `backend/requirements-dev.txt` | `-r requirements.txt` + `pytest` (chi dung cho dev/CI) |
| `backend/.env.docker.example` | Ten bien `DB_*`, `DB_HOST=host.docker.internal`, khong co mat khau that |
| `frontend/Dockerfile` | Multi-stage: Node build (`npm ci`, `npm run build`, `VITE_API_BASE_URL=/api`) → Nginx chi chua `dist` |
| `frontend/nginx.conf` | Phuc vu SPA, `location /api/` → `proxy_pass http://backend:8000/` (co dau `/` cuoi de bo prefix `/api`) |
| `compose.yaml` | 2 service; backend co healthcheck `/health`; frontend `depends_on: service_healthy`; 8080:80 va 8000:8000 |
| `backend/tests/test_openapi_contract.py` | 3 test contract: cac path bat buoc, POST/DELETE enrollments, GET /sections (Bai 1) |
| `pytest.ini` | `pythonpath = .` de lenh `pytest` import duoc `backend.app` |
| `.github/workflows/ci.yml` | Job backend + frontend chay song song; job docker chay sau khi 2 job dat |
| `README.md` | Cach chay local, Docker Compose va test |

## Ket qua local (29/11/2026)
- `pytest backend/tests -q`: **3 passed**
- `npm test`: **8/8 pass**
- `npm run build`: thanh cong, 31 modules, JS ~150 kB
- `docker build -f backend/Dockerfile -t coursehub-backend:week06 .`: OK. Trong image chi co `.env.example`, `.env.docker.example`; khong co `.env` / `.env.docker`
- `docker build -f frontend/Dockerfile --build-arg VITE_API_BASE_URL=/api -t coursehub-frontend:week06 .`: OK
- `docker run` rieng backend (`--env-file backend/.env.docker --add-host host.docker.internal:host-gateway`): `/health` 200 `{"status":"ok","database":"connected"}`, `/sections` 200
- `docker compose config --quiet`: OK
- `docker compose up --build -d`: backend `healthy` → frontend start. `host.docker.internal` trong backend phan giai thanh `192.168.65.254`
- `GET 8080/api/health`, `/api/courses`, `/api/sections`: 200 (qua Nginx)
- `docker compose down`: xoa container + network, khong dong vao image va database

## Mot luong tich hop da kiem tra (trang 8080, sinh vien 22000004, lop WEB-01)
| Buoc | Request (DevTools Network) | HTTP status | SQL xac nhan (truy van cua `13_week05_verify.sql`) |
|---|---|---|---|
| Truoc khi thu | — | — | WEB-01: capacity 3, enrolled 2, remaining 1 |
| Bam "Dang ky" WEB-01 | `POST http://127.0.0.1:8080/api/enrollments` | **201** | Co dong 22000004/WEB-01; enrolled 3, remaining 0; su kien `CREATED` (id 100002) |
| Bam "Huy dang ky" | `DELETE http://127.0.0.1:8080/api/enrollments/22000004/WEB-01` | **204** | Khong con dong dang ky; enrolled 2, remaining 1; them su kien `CANCELLED` (id 100003) |
| Ma sinh vien 99999999 | `GET /api/students/99999999/enrollments` | **404** | Giao dien bao "HTTP 404: Khong tim thay sinh vien", an bang va nut ghi |
| POST vao lop het cho DM-01 | `POST /api/enrollments` | **409** | "Lop hoc phan da het cho", khong ghi du lieu |

- Moi request deu di qua `http://127.0.0.1:8080/api/...`, khong goi thang cong 8000 va khong co preflight `OPTIONS` (cung origin nen khong can CORS).
- `docker compose logs backend` thay `POST /enrollments 201`, `DELETE /enrollments/22000004/WEB-01 204`: Nginx da bo prefix `/api` truoc khi chuyen sang FastAPI.
- SQL duoc chay ben trong container backend (dung chinh engine + `.env.docker`), chi doc du lieu.

## Bai 2 - Loi cau hinh co kiem soat (DB_HOST sai)
Chay rieng backend voi `-e DB_HOST=127.0.0.1` (ghi de `.env.docker`), cong 8001:
- `GET /` → 200 (endpoint khong dung DB van chay: container va Uvicorn khong loi)
- `GET /health` → **503** "Khong ket noi duoc co so du lieu"
- `GET /sections` → **500**
- Log: `connection to server at "127.0.0.1", port 5432 failed: Connection refused`

Giai thich: trong container, `127.0.0.1` la chinh container backend, khong phai may host, nen khong co PostgreSQL o do.
Sua: tra `DB_HOST=host.docker.internal` trong `backend/.env.docker` roi chay lai container. Khong xoa database, khong sua code.
Luu y: `/health` cua CourseHub co kiem tra DB. Vi vay neu chay bang Compose voi DB host sai thi backend se **unhealthy**
va frontend khong duoc khoi dong (`depends_on: service_healthy`). Day khac vi du trong tai lieu, noi `/health` van xanh con `/sections` 500.

## Debug / AI
| Van de | Goi y cua AI (Claude) | Da dung / khong dung | Cach xac minh |
|---|---|---|---|
| `pytest` bao loi import `backend` | Them `pytest.ini` voi `pythonpath = .` | Dung | Chay `pytest backend/tests -q` khi khong co `pytest.ini` → loi collection; co `pytest.ini` → 3 passed |
| CI se loi vi `database.py` bat buoc co `DB_*` khi import | Dat bien `DB_*` gia trong job backend cua CI, khong doi code | Dung | Chay pytest khi khong co bien → `RuntimeError: Thieu bien moi truong`; co bien gia → pass (contract test khong ket noi DB) |
| Phien ban action trong workflow | Dung `actions/setup-python@v6` thay cho `@v5` (v6 chay Node 24) | Dung | Doi chieu trang releases cua `actions/setup-python` va `actions/setup-node` |

## Pull Request / CI
- PR: https://github.com/Atsonmm2005/coursehub-demo/pull/4 (`week06-docker-ci` → `main`)
- Reviewer: _(dien ten thanh vien review va nhan xet cua ho)_
- CI chay khi mo/cap nhat Pull Request (va khi push len `main`):

| Run | Commit | Ket qua |
|---|---|---|
| 46212307977 | Them Docker, test, CI | **pass**: backend 18s, frontend 16s, docker 21s |
| 46212451915 | Demo: doi `/sections` thanh `/sections-sai-demo` trong `REQUIRED_PATHS` | **fail**: job backend do o step "Test backend contract" (`AssertionError: Missing API paths: ['/sections-sai-demo']`, 1 failed, 2 passed); frontend van pass; docker **skipped** vi `needs: [backend, frontend]` |
| 46212641020 | Khoi phuc test | **pass** ca 3 job |

Doc log: Actions → run do → job `backend` → step do, doc tu tren xuong; hoac `gh run view <id> --log-failed`.

## Test dang chung minh / khong chung minh dieu gi
- `pytest` contract: app import duoc va van dang ky dung path/method ma Frontend goi. **Khong** chung minh SQL, transaction hay race condition dung.
- `npm test`: ham `api.js` xu ly dung 200/201/204/404/409/422/mat ket noi voi response gia lap. **Khong** dung Nginx, Docker hay DB that.
- `npm run build`: JSX/CSS/import tao duoc production bundle. **Khong** chung minh nghiep vu dang ky dung.
- `docker compose up` + thao tac tren 8080 + SQL: cac service noi duoc voi nhau qua API that. **Khong** bao phu moi edge case/concurrency (van dua vao test 2 worker cua Buoi 4).
