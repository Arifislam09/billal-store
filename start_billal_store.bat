@echo off
title Billal Store Server (8000)
cd /d "%~dp0backend"
start "" "http://127.0.0.1:8000"
"F:\NOC Monitoring\.venv\Scripts\python.exe" -m uvicorn app.main:app --host 0.0.0.0 --port 8000
pause
