@echo off
REM Autonomous one-step chaining tick. Registered as a scheduled task.
cd /d "%~dp0.."
echo ==== tick %DATE% %TIME% ==== >> logs\cycle.log
".venv\Scripts\python.exe" kaggle\cycle.py >> logs\cycle.log 2>&1
echo ---- tick end %DATE% %TIME% ---- >> logs\cycle.log
