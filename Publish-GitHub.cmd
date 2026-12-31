@echo off
setlocal
cd /d "%~dp0"
where git >nul 2>&1 || goto missing
where gh >nul 2>&1 || goto missing
if not exist ".git\HEAD" goto missing
echo This will create a NEW PRIVATE GitHub repository named dvor17.
choice /m "Continue"
if errorlevel 2 exit /b 0
gh auth status --hostname github.com || gh auth login --web --hostname github.com --git-protocol https
if errorlevel 1 goto fail
gh repo create dvor17 --private --source=. --remote=origin --push
if errorlevel 1 goto fail
if not exist "..\Dvor17-v2-Windows-x64.zip" goto done
if not exist "..\Dvor17-v2-Linux-x64.zip" goto done
gh release create v2.0.0 "..\Dvor17-v2-Windows-x64.zip" "..\Dvor17-v2-Linux-x64.zip" --title "Dvor 17 v2.0" --notes "Windows and Linux x64. Server included."
if errorlevel 1 goto fail
:done
echo Published. Invite your friend under Settings / Collaborators.
pause
exit /b 0
:missing
echo Use the original source archive with Git and GitHub CLI installed.
:fail
echo Please check the message above. Existing remote branches are never overwritten.
pause
exit /b 1
