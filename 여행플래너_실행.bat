@echo off
cd /d "%~dp0"
start "" cmd /c "timeout /t 1 >nul & start http://localhost:5500"
echo 여행 플래너를 시작합니다... (이 창을 닫으면 종료돼요)
python -m http.server 5500
