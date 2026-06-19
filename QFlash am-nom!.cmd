@echo off
setlocal
title QFlash doesn't let your mods through?!

:: ANSI escape codes for coloring text
set "RED=[91m"
set "RESET=[0m"

:: 1. Check if a file was provided as an argument (dragged onto the script icon)
set "TARGET_FILE=%~1"

:: 2. If not, show header and ask the user to input the path
if "%TARGET_FILE%"=="" (
    cls
    call :HEADER
    echo No file provided at launch.
    echo Please drag and drop a file into this window, or paste the path, then press Enter.
    set /p "TARGET_FILE=Path: "
)

:: 3. Remove double quotes if added by CMD drag-and-drop
if defined TARGET_FILE set "TARGET_FILE=%TARGET_FILE:"=%"

:: 4. Check if the variable is still empty after pressing Enter
if "%TARGET_FILE%"=="" (
    cls
    call :HEADER
    echo %RED%Error: No path entered.%RESET%
    echo Press any key to exit . . .
    pause >nul
    exit /b 1
)

:: 5. Check if the file actually exists
if not exist "%TARGET_FILE%" (
    cls
    call :HEADER
    echo %RED%Error: File "%TARGET_FILE%" not found.%RESET%
    echo Press any key to exit . . .
    pause >nul
    exit /b 1
)

:: 6. Get original filename and extension for later use
for %%F in ("%TARGET_FILE%") do (
    set "FILE_NAME=%%~nF"
    set "FILE_EXT=%%~xF"
)

:: 7. Clear screen for analysis to hide previous input text
cls
call :HEADER
echo Analyzing file structure: "%TARGET_FILE%"...
echo.

:: Run PowerShell inside CMD: Strict 8MB limit, local window pattern check, layout-immune key loops with forced English visual echo
powershell -NoProfile -ExecutionPolicy Bypass -Command "$filePath = '%TARGET_FILE%'; $origName = '%FILE_NAME%'; $origExt = '%FILE_EXT%'; Write-Host 'Reading file into RAM and verifying strict 8MB limit...' -ForegroundColor Green; $bytes = [System.IO.File]::ReadAllBytes($filePath); $len = $bytes.Length; if ($len -ne 8388608) { Write-Host ('[-] ERROR: Invalid file size ({0} bytes)! File must be EXACTLY 8,388,608 bytes.' -f $len) -ForegroundColor Red; exit 1; }; $hex = [System.BitConverter]::ToString($bytes); if ($hex.IndexOf('5F-46-56-48') -eq -1) { Write-Host '[-] ERROR: This file is NOT a valid UEFI BIOS! (Missing Firmware Volume Header)' -ForegroundColor Red; exit 1; }; $bdrIdx = $hex.IndexOf('24-42-44-52'); if ($bdrIdx -eq -1) { Write-Host '[-] $BDR signature not found. I hope you gave me this by accident :/' -ForegroundColor Red; exit 1; }; $foundBdr = $bdrIdx / 3; Write-Host ('[+] Integrity verified. $BDR found at offset: 0x{0:X}' -f $foundBdr) -ForegroundColor Green; $wSize = 1536; if (($hex.Length - $bdrIdx) -lt $wSize) { $wSize = $hex.Length - $bdrIdx }; $localHex = $hex.Substring($bdrIdx, $wSize); $match01 = [regex]::Match($localHex, '50-[0-9A-F]{2}-[0-9A-F]{2}-01'); if ($match01.Success) { Write-Host '`n[?] Are you ready to make QFlash a lady of easy virtue? (Y/N): ' -NoNewline -ForegroundColor Yellow; while ($true) { $keyInfo = [Console]::ReadKey($true); $vKey = $keyInfo.Key.ToString(); if ($vKey -eq 'Y' -or $vKey -eq 'N') { Write-Host $vKey; break; } }; if ($vKey -eq 'N') { Write-Host '[-] Operation cancelled by user. No changes made.' -ForegroundColor Red; exit 0; }; $patternByteIdx = ($bdrIdx + $match01.Index) / 3; $bytes[$patternByteIdx + 3] = 0x00; Write-Host ('`n[+] Pattern found. Byte 01 changed to 00 at offset: 0x{0:X}' -f ($patternByteIdx + 3)) -ForegroundColor Green; } else { $match00 = [regex]::Match($localHex, '50-[0-9A-F]{2}-[0-9A-F]{2}-00'); if ($match00.Success) { Write-Host '[!] File is ALREADY patched! Nothing to change.' -ForegroundColor Yellow; exit 0; } else { Write-Host '[-] Pattern not found after $BDR. I hope you gave me this by accident :/' -ForegroundColor Red; exit 1; } }; Write-Host '`n[!] Select where you want to save the patched file...' -ForegroundColor Yellow; Add-Type -AssemblyName System.Windows.Forms; $dialog = New-Object System.Windows.Forms.FolderBrowserDialog; $dialog.Description = 'Select target folder to save the patched BIOS file'; $dialog.ShowNewFolderButton = $true; if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { Write-Host '[-] Save cancelled by user. File not saved.' -ForegroundColor Red; exit 1; }; $savePath = $dialog.SelectedPath; $cleanName = $origName -replace '[\s\u200B-\u200D\uFEFF\u00AD]', ''; $cleanExt = $origExt -replace '[\s\u200B-\u200D\uFEFF\u00AD]', ''; $newName = $cleanName + '(QFlash)' + $cleanExt; $outFile = Join-Path $savePath $newName; if (Test-Path $outFile) { Write-Host '`n[?] File already exists! Overwrite it? (Y/N): ' -NoNewline -ForegroundColor Yellow; while ($true) { $keyInfo2 = [Console]::ReadKey($true); $vKey2 = $keyInfo2.Key.ToString(); if ($vKey2 -eq 'Y' -or $vKey2 -eq 'N') { Write-Host $vKey2; break; } }; if ($vKey2 -eq 'N') { Write-Host '`n[-] Save cancelled: file already exists.' -ForegroundColor Red; exit 0; } }; [System.IO.File]::WriteAllBytes($outFile, $bytes); Write-Host '`n[!] File successfully saved as: ' -NoNewline -ForegroundColor Cyan; Write-Host $outFile -ForegroundColor White;"

echo.
echo Press any key to exit . . .
pause >nul
exit /b 0

:: Reusable header function
:HEADER
echo %RED%===========================================================================
echo NOTE: This modification is confirmed to work on GA-H110-D3A Rev 1.0.     /
echo       Compatibility with other motherboards is unknown. Use at own risk!/
echo =========================================================================%RESET%
echo.
goto :eof