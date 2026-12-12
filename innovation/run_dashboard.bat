@echo off
REM TelcoRetain - David Nyirinkindi 29180 Group C - start the live dashboard
cd /d "%~dp0.."
python -m streamlit run innovation\app\telcoretain_dashboard.py
pause
