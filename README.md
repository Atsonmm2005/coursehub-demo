# CourseHub

He thong dang ky lop hoc phan thuc hanh mon CSDL Web:
React/Vite (frontend) → FastAPI (backend) → PostgreSQL `coursehub` (chay tren may).

## Chay local (cach Buoi 5, dung khi debug)

```powershell
# Terminal 1 - thu muc goc
.venv\Scripts\Activate.ps1
python -m uvicorn backend.app.main:app --reload     # http://127.0.0.1:8000/docs

# Terminal 2
cd frontend
npm ci
npm run dev                                          # http://127.0.0.1:5173
```

Backend doc `backend/.env` (tao tu `backend/.env.example`, khong commit).

## Chay bang Docker Compose (Buoi 6)

PostgreSQL van nam tren may host; container Backend ket noi qua `host.docker.internal`.

```powershell
# 1. Tao file env cho container tu .env hien co, chi doi DB_HOST
Copy-Item backend/.env backend/.env.docker
# sua DB_HOST=host.docker.internal trong backend/.env.docker (khong commit file nay)

# 2. Kiem tra cau hinh va chay
docker compose config
docker compose up --build
```

- Giao dien: http://127.0.0.1:8080 (Nginx phuc vu ban build React, chuyen `/api/*` sang `backend:8000`)
- API truc tiep: http://127.0.0.1:8000/health, http://127.0.0.1:8000/docs
- Dung: `docker compose down` (khong xoa image, khong dong vao database tren host)

## Kiem thu

```powershell
python -m pip install -r backend/requirements-dev.txt
pytest backend/tests -q          # contract test OpenAPI, khong ghi database

cd frontend
npm ci
npm test
npm run build
```

GitHub Actions (`.github/workflows/ci.yml`) chay backend, frontend va docker build
moi khi push len `main` hoac mo Pull Request.
