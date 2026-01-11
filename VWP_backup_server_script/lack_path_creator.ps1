# Configuration

# Remember to update the paths
$basePath = "D:\VWP_backup_server_script\vdClientArchive"
$outputFile = "D:\VWP_backup_server_script\lack_RSE.bat"
$warningLog = "D:\VWP_backup_server_script\lack_RSE_Warning.log"

# Helper Functions
function Initialize-OutputFile {
    param($FilePath)
    
    if (Test-Path $FilePath) {
        $oldOutputFile = [System.IO.Path]::Combine([System.IO.Path]::GetDirectoryName($FilePath), "lack_RSE_old.bat")
        if (Test-Path $oldOutputFile) {
            Remove-Item -Path $oldOutputFile -Force
            Write-Host "Removed existing lack_RSE_old.bat file."
        }
        Rename-Item -Path $FilePath -NewName "lack_RSE_old.bat"
        Write-Host "Renamed existing lack_RSE.bat to lack_RSE_old.bat."
    } else {
        Write-Host "No existing lack_RSE.bat file found, creating a new one."
    }
}

function Write-Command {
    param($TargetName, $OutputFile, $AdditionalParam = $null)
    
    $targetUpper = $TargetName.ToUpper()
    if ($AdditionalParam) {
        $commandString = "`"C:\Program Files (x86)\Siemens\Step7\S7BIN\CCPUMStart.exe`"  `"$($TargetName.ToLower())`"    `"$AdditionalParam`"  0  2"
    } else {
        $commandString = "`"C:\Program Files (x86)\Siemens\Step7\S7BIN\CCPUMStart.exe`"  `"$targetUpper`" 0  2"
    }
    $commandString | Out-File -FilePath $OutputFile -Append -Width 200 -Encoding UTF8
    Write-Host "    Appended to RSE.bat: $commandString"
}

function Write-ErrorCommand {
    param($Message, $OutputFile)
    
    $commandString = "REM $Message"
    $commandString | Out-File -FilePath $OutputFile -Append -Width 200 -Encoding UTF8
    Write-Host "    Appended error line to RSE.bat"
}

function Process-LackierereiFolder {
    param($SubFolder, $OutputFile, $VisitedFolders)
    
    Write-Host "  -> Detected 'L1 - Lackiererei'. Using special S7P file logic."
    
    $lackierereiTargetFolders = Get-ChildItem -Path $SubFolder.FullName -Directory | 
                               Get-ChildItem -Directory | 
                               Get-ChildItem -Directory | 
                               Get-ChildItem -Directory |
                               Where-Object { $_.Name -match '^L1.+$' -or $_.Name -match '^C1.+$'}

    if ($lackierereiTargetFolders.Count -eq 0) {
        Write-Host "  WARNING: No target folders like 'L1...' found at exactly 4 levels deep."
        Write-ErrorCommand "No target folders matching '^L1[A-Z0-9_]+$' found 4 levels deep in `"$($SubFolder.FullName)`"" $OutputFile

        "$($SubFolder.FullName)" | Out-File -FilePath $warningLog -Append -Width 200 -Encoding UTF8
        return
    }
    
    foreach ($targetFolder in $lackierereiTargetFolders) {
        if ($VisitedFolders.ContainsKey($targetFolder.FullName)) {
            Write-Host "  Skipping already visited folder: $($targetFolder.FullName)"
            continue
        }
        $VisitedFolders[$targetFolder.FullName] = $true

        Write-Host "  Processing found target folder: $($targetFolder.FullName)"
        
        $s7pFile = Get-ChildItem -Path $targetFolder.FullName -File -Filter '*.s7p' -Recurse | Select-Object -First 1
        
        if ($s7pFile) {
            Write-Host "    SUCCESS: Found S7P file: $($s7pFile.FullName)"
            Write-Command $targetFolder.Name $OutputFile
        } else {
            Write-Host "    WARNING: No S7P file (*.s7p) found in folder: $($targetFolder.FullName)"
            Write-ErrorCommand "Missing S7P in `"$($targetFolder.FullName)`"" $OutputFile
            "$($targetFolder.FullName)" | Out-File -FilePath $warningLog -Append -Width 200 -Encoding UTF8
        }
        Write-Host "  ---"
    }
}

# Main Script
Initialize-OutputFile $outputFile

if (-not (Test-Path $basePath)) {
    Write-Host "ERROR: Base folder with backups not found: $basePath"
    return 
}

Write-Host "Found base folder: $basePath"
Write-Host "---"

$mainSubFolders = Get-ChildItem -Path $basePath -Directory

if ($mainSubFolders.Count -eq 0) {
    Write-Host "No subfolders found directly inside $basePath to process."
    return
}

$visitedFolders = @{}

# Process each main subfolder
foreach ($currentSubFolder in $mainSubFolders) {
    Write-Host "Processing main folder: $($currentSubFolder.FullName)"

    switch ($currentSubFolder.Name) {
        "L1 - Lackiererei" { 
            Process-LackierereiFolder $currentSubFolder $outputFile $visitedFolders 
        }
    }
}

# Finalize
Write-Host "Script finished. All subfolders processed."
$windowStep7 = "`"C:\Program Files (x86)\Siemens\Step7\S7BIN\MinimizeWindow.exe`"  5000 max"
$windowStep7 | Out-File -FilePath $outputFile -Append -Width 200 -Encoding UTF8
Write-Host "Minimize command appended to RSE.bat: $windowStep7"
Read-Host -Prompt "Press Enter to exit"