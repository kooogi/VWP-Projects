# Configuration

# Remember to update the paths
$basePath = "D:\VWP_backup_server_script\vdClientArchive"
$outputFile = "D:\VWP_backup_server_script\RSE.bat"
$warningLog = "D:\VWP_backup_server_script\RSE_Warning.log"

# Helper Functions
function Initialize-OutputFile {
    param($FilePath)
    
    if (Test-Path $FilePath) {
        $oldOutputFile = [System.IO.Path]::Combine([System.IO.Path]::GetDirectoryName($FilePath), "RSE_old.bat")
        if (Test-Path $oldOutputFile) {
            Remove-Item -Path $oldOutputFile -Force
            Write-Host "Removed existing RSE_old.bat file."
        }
        Rename-Item -Path $FilePath -NewName "RSE_old.bat"
        Write-Host "Renamed existing RSE.bat to RSE_old.bat."
    } else {
        Write-Host "No existing RSE.bat file found, creating a new one."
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

function Process-MontageFolder {
    param($SubFolder, $OutputFile, $VisitedFolders)
    
    Write-Host "  -> Detected 'M1 - Montage'. Using special S7P file logic."
    
    $montageTargetFolders = Get-ChildItem -Path $SubFolder.FullName -Directory | 
                           Get-ChildItem -Directory | 
                           Get-ChildItem -Directory | 
                           Where-Object { $_.Name -match '^M1[A-Z0-9]+$' }

    if ($montageTargetFolders.Count -eq 0) {
        Write-Host "  WARNING: No target folders matching '^M1[A-Z0-9]+$' found."
        Write-ErrorCommand "No target folders matching '^M1[A-Z0-9]+$' found in `"$($SubFolder.FullName)`"" $OutputFile

        "$($SubFolder.FullName)" | Out-File -FilePath $warningLog -Append -Width 200 -Encoding UTF8
        return
    }
    
    foreach ($targetFolder in $montageTargetFolders) {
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

function Process-StandardFolder {
    param($SubFolder, $OutputFile, $VisitedFolders)
    
    Write-Host "  -> Using standard CSV file logic."
    
    $targetFolders = @()
    $targetFolders += Get-ChildItem -Path $SubFolder.FullName -Directory -Filter '1e*' -Recurse
    $targetFolders += Get-ChildItem -Path $SubFolder.FullName -Directory -Filter 'Kam*' -Recurse
    $targetFolders += Get-ChildItem -Path $SubFolder.FullName -Directory -Filter 'K1f*' -Recurse

    if ($targetFolders.Count -eq 0) {
        Write-Host "  WARNING: No standard target folders found in '$($SubFolder.FullName)' to process."
        Write-ErrorCommand "No target folders found in `"$($SubFolder.FullName)`"" $OutputFile

        "$($SubFolder.FullName)" | Out-File -FilePath $warningLog -Append -Width 200 -Encoding UTF8
        return
    }

    foreach ($targetFolder in $targetFolders) {
        if ($VisitedFolders.ContainsKey($targetFolder.FullName)) {
            Write-Host "  Skipping already visited folder: $($targetFolder.FullName)"
            continue
        }
        $VisitedFolders[$targetFolder.FullName] = $true

        Write-Host "  Processing found target folder: $($targetFolder.FullName)"

        $csvFile = Get-ChildItem -Path $targetFolder.FullName -File -Filter 'K*-*.csv' -Recurse | Select-Object -First 1
        
        if ($csvFile) {
            Write-Host "    SUCCESS: Found CSV file: $($csvFile.FullName)"
            $csvFileName = ($csvFile.Name -split '-')[0]
            Write-Command $targetFolder.Name $OutputFile $csvFileName.ToUpper()
        } else {
            Write-Host "    WARNING: No CSV file matching 'K*-*.csv' found in folder: $($targetFolder.FullName)"
            Write-ErrorCommand "Missing CSV in `"$($targetFolder.FullName)`"" $OutputFile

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
        "M1 - Montage" { 
            Process-MontageFolder $currentSubFolder $outputFile $visitedFolders 
        }
        "L1 - Lackiererei" { 
            Process-LackierereiFolder $currentSubFolder $outputFile $visitedFolders 
        }
        default { 
            Process-StandardFolder $currentSubFolder $outputFile $visitedFolders 
        }
    }
}

# Finalize
Write-Host "Script finished. All subfolders processed."
$windowStep7 = "`"C:\Program Files (x86)\Siemens\Step7\S7BIN\MinimizeWindow.exe`"  5000 max"
$windowStep7 | Out-File -FilePath $outputFile -Append -Width 200 -Encoding UTF8
Write-Host "Minimize command appended to RSE.bat: $windowStep7"
Read-Host -Prompt "Press Enter to exit"