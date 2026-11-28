# DreamCare

DreamCare is a Flutter application with a Django REST API backend.

## Prerequisites

- Python 3.12
- Flutter with Dart 3.13.4 or newer
- Git
- Docker Desktop (optional, for the containerized backend services)

## Quick start on Windows

1. Clone the repository and open its folder:

   ```powershell
   git clone https://github.com/Shisir313/DreamCare.git
   cd DreamCare
   ```

2. Set up the backend virtual environment and install its dependencies:

   ```powershell
   cd Backend
   py -3.12 -m venv .venv
   .\.venv\Scripts\python.exe -m pip install --upgrade pip
   .\.venv\Scripts\pip.exe install -r requirements.txt
   cd ..
   ```

3. Start the backend and frontend in separate terminals:

   ```bat
   run_backend.bat
   ```

   ```bat
   run_frontend.bat
   ```

   The backend script applies migrations, loads demo data, and starts the API. The frontend script fetches Flutter packages and prompts you to choose Windows Desktop, Chrome, or Android. You can also run `run_all.bat` to launch both scripts in separate windows.

## Manual setup

### Backend

From the repository root, create the environment and install dependencies as shown above. Then start the API:

```powershell
cd Backend
.\.venv\Scripts\python.exe manage.py migrate
.\.venv\Scripts\python.exe manage.py seed_nepal_demo
.\.venv\Scripts\python.exe manage.py runserver 0.0.0.0:8000
```

The development settings use SQLite by default, so no separate database setup is needed.

Every account starts with Rs 5,000 in non-withdrawable appointment credit. The
database migration grants this balance to existing accounts, and newly created
accounts receive it automatically. Active membership consultation entitlements
are used first; fees are deducted from this balance when plan consultations are
unavailable. Credit-funded appointments cancelled at least two hours in advance
are refunded.
Membership checkout and Rs 5,000 appointment-credit top-ups use the eSewa
EPAYTEST sandbox; payments must be verified in the app after returning from checkout.

Product scanning supports photo capture/gallery upload and visible label text. Set
`OPENAI_API_KEY` in `Backend/.env` to enable OpenAI vision analysis. Without a key,
the app uses its built-in offline skincare ingredient analyzer.

### Frontend

In another terminal:

```powershell
cd Frontend
flutter pub get
flutter run -d windows
```

You can use `flutter run -d chrome` for the web app, or `flutter run` for a connected device. The app uses `http://127.0.0.1:8000/api/v1` on Windows and web, and `http://10.0.2.2:8000/api/v1` on the Android emulator.

## Optional Docker backend

Docker Compose starts the SQLite-backed backend with Redis and MinIO:

```powershell
docker compose up --build -d
docker compose exec backend python manage.py migrate
docker compose exec backend python manage.py seed_nepal_demo
```

Run the Flutter frontend separately using the steps above. Stop the containers with:

```powershell
docker compose down
```

## Useful URLs

- API health check: <http://127.0.0.1:8000/api/v1/health/>
- Interactive API documentation: <http://127.0.0.1:8000/api/docs/>
- Django admin: <http://127.0.0.1:8000/admin/>

See [docs/backend/ENDPOINTS.md](docs/backend/ENDPOINTS.md) for the API endpoint reference.
