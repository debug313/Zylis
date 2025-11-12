@echo off
REM Clone all reference repositories for Zylis development
REM Run this script from the Zylis project root directory

echo Cloning Zylis reference repositories...
echo.

REM Create references directory if it doesn't exist
if not exist references mkdir references
cd references

REM Clone adk-python (Google Agent Development Kit)
if not exist adk-python (
    echo Cloning adk-python...
    git clone https://github.com/google/adk-python.git
    echo adk-python cloned
) else (
    echo adk-python already exists, skipping...
)
echo.

REM Clone adk-samples (ADK examples)
if not exist adk-samples (
    echo Cloning adk-samples...
    git clone https://github.com/google/adk-samples.git
    echo adk-samples cloned
) else (
    echo adk-samples already exists, skipping...
)
echo.

REM Clone A2A (Agent-to-Agent Protocol)
if not exist A2A (
    echo Cloning A2A...
    git clone https://github.com/google/A2A.git
    echo A2A cloned
) else (
    echo A2A already exists, skipping...
)
echo.

REM Clone a2a-samples (A2A implementation examples)
if not exist a2a-samples (
    echo Cloning a2a-samples...
    git clone https://github.com/a2aproject/a2a-samples.git
    echo a2a-samples cloned
) else (
    echo a2a-samples already exists, skipping...
)
echo.

REM Create .gitkeep
type nul > .gitkeep

cd ..

echo.
echo All reference repositories cloned successfully!
echo.
echo Repository structure:
echo    references/
echo    ├── adk-python/       (Google Agent Development Kit)
echo    ├── adk-samples/      (ADK examples)
echo    ├── A2A/              (Agent-to-Agent Protocol)
echo    ├── a2a-samples/      (A2A implementation examples)
echo    └── .gitkeep
echo.
echo Note: These directories are gitignored and won't be committed to your repo.
echo       base44 docs are in docs/base44/ and ARE committed to the repo.
pause
