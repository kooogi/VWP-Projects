# Configuration

# Remember to update the paths
$basePath = "D:\VWP_backup_server_script\vdClientArchive"
$outputFile = "D:\VWP_backup_server_script\karo_RSE.bat"
$warningLog = "D:\VWP_backup_server_script\karo_RSE_Warning.log"

# Helper Functions
function Initialize-OutputFile {
    param($FilePath)
    
    if (Test-Path $FilePath) {
        $oldOutputFile = [System.IO.Path]::Combine([System.IO.Path]::GetDirectoryName($FilePath), "karo_RSE_old.bat")
        if (Test-Path $oldOutputFile) {
            Remove-Item -Path $oldOutputFile -Force
            Write-Host "Removed existing karo_RSE_old.bat file."
        }
        Rename-Item -Path $FilePath -NewName "karo_RSE_old.bat"
        Write-Host "Renamed existing karo_RSE.bat to karo_RSE_old.bat."
    } else {
        Write-Host "No existing karo_RSE.bat file found, creating a new one."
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

function Process-KaroFolder {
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
        "K1 - Karoseriebau" { 
            Process-KaroFolder $currentSubFolder $outputFile $visitedFolders 
        }
    }
}

# Finalize
Write-Host "Script finished. All subfolders processed."
$windowStep7 = "`"C:\Program Files (x86)\Siemens\Step7\S7BIN\MinimizeWindow.exe`"  5000 max"
$windowStep7 | Out-File -FilePath $outputFile -Append -Width 200 -Encoding UTF8
Write-Host "Minimize command appended to RSE.bat: $windowStep7"
Read-Host -Prompt "Press Enter to exit"