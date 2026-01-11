# VWP Backup Server Script

A comprehensive PowerShell-based automation system for processing Siemens Step7 backup folders and generating batch files to run Siemens tools with appropriate parameters.

## Overview

This repository contains multiple specialized scripts that scan backup directories, find specific project files (CSV and S7P), and generate batch files to execute Siemens Step7 tools (`CCPUMStart.exe`) with the correct parameters for different production areas:

- **Karoseriebau (Body Shop)** - `K1` folders
- **Lackiererei (Paint Shop)** - `L1` folders
- **Montage (Assembly)** - `M1` folders

## Scripts Overview

### Main Scripts

1. **`all_path_creator.ps1`** - Processes all production areas (K1, L1, M1) in one comprehensive script
2. **`karo_path_creator.ps1`** - Specialized for Karoseriebau (K1) areas only
3. **`lack_path_creator.ps1`** - Specialized for Lackiererei (L1) areas only
4. **`mont_path_creator.ps1`** - Specialized for Montage (M1) areas only

### Generated Output Files

Each script generates its own batch file and warning log:

- `RSE.bat` / `RSE_Warning.log` (all_path_creator.ps1)
- `karo_RSE.bat` / `karo_RSE_Warning.log` (karo_path_creator.ps1)
- `lack_RSE.bat` / `lack_RSE_Warning.log` (lack_path_creator.ps1)
- `mont_RSE.bat` / `mont_RSE_Warning.log` (mont_path_creator.ps1)

## Directory Structure

The scripts expect the following directory structure under `vdClientArchive/`:

```
vdClientArchive/
├── K1 - Karoseriebau/
│   ├── AB - Aufbau/
│   │   ├── A1G1/
│   │   │   ├── ARG1/
│   │   │   │   └── Projects/
│   │   │   │       └── Siemens/
│   │   │   │           └── S7_**/
│   │   │   │               └── 1e*/ (target folders with K*-*.csv files)
│   │   │   └── ARG3/
│   │   └── A2G1/
│   └── ST - Seitenteile/
│       ├── STAR/
│       └── STVL/
├── L1 - Lackiererei/
│   ├── 10 VBH/
│   ├── 20 KTL/
│   └── 50 DL1/
│       └── (4 levels deep with L1*/C1* folders containing *.s7p files)
└── M1 - Montage/
    ├── M1-300-FS-Finisz/
    ├── M1-302-FS/
    └── M1-600-WAB/
        └── (3 levels deep with M1* folders containing *.s7p files)
```

## Processing Logic by Area

### Karoseriebau (K1) Processing

- Searches for folders matching pattern `1e*`
- Looks for CSV files matching pattern `K*-*.csv`
- Extracts folder name and CSV prefix for command parameters
- Command format: `CCPUMStart.exe "folder_name" "CSV_PREFIX" 0 2`

### Lackiererei (L1) Processing

- Searches 4 directory levels deep for folders matching `^L1.+$` or `^C1.+$`
- Looks for S7P project files (`*.s7p`)
- Command format: `CCPUMStart.exe "FOLDER_NAME" 0 2`

### Montage (M1) Processing

- Searches 3 directory levels deep for folders matching `^M1[A-Z0-9]+$`
- Looks for S7P project files (`*.s7p`)
- Command format: `CCPUMStart.exe "FOLDER_NAME" 0 2`

## Features

- **File Backup**: Automatically backs up existing batch files as `*_old.bat` before generating new ones
- **Error Handling**: Missing folders/files are logged with REM comments in batch files
- **Warning Logs**: Detailed warning logs track problematic directories
- **Duplicate Prevention**: Visited folders tracking prevents duplicate processing
- **Configurable Ignore Lists**: Easy configuration of folders to ignore
- **UTF-8 Encoding**: Proper handling of special characters in file paths

## Usage

### Prerequisites

- Windows PowerShell
- Siemens Step7 installed at: `C:\Program Files (x86)\Siemens\Step7\S7BIN\`
- Backup folders placed in `vdClientArchive/` directory

### Running the Scripts

1. **Process all areas:**

   ```powershell
   .\all_path_creator.ps1
   ```

2. **Process only Karoseriebau:**

   ```powershell
   .\karo_path_creator.ps1
   ```

3. **Process only Lackiererei:**

   ```powershell
   .\lack_path_creator.ps1
   ```

4. **Process only Montage:**
   ```powershell
   .\mont_path_creator.ps1
   ```

### Execution Policy

If you encounter execution policy restrictions:

```powershell
powershell -ExecutionPolicy Bypass -File "script_name.ps1"
```

## Configuration

### Path Configuration

Update the following variables in each script as needed:

```powershell
$basePath = "D:\VWP_backup_server_script\vdClientArchive"
$outputFile = "D:\VWP_backup_server_script\[script]_RSE.bat"
$warningLog = "D:\VWP_backup_server_script\[script]_RSE_Warning.log"
```

### Ignored Folders

The `karo_path_creator.ps1` script includes configuration for ignoring specific folders:

```powershell
$ignoredFolders = @("L1 - Lackiererei", "M1 - Montage")
```

## Generated Batch Files

Each generated batch file contains:

1. **Command sequences** for each found project
2. **REM comments** for missing or problematic folders
3. **Window minimization command** at the end

Example generated command:

```batch
"C:\Program Files (x86)\Siemens\Step7\S7BIN\CCPUMStart.exe" "1e400311" "KAA1G11" 0 2
```

## Error Handling and Logging

- **Missing folders**: Added as REM comments in batch files
- **Missing project files**: Logged in warning files
- **Processing errors**: Detailed console output with timestamps
- **Duplicate prevention**: Tracks visited folders to avoid reprocessing

## File Patterns and Matching

| Area         | Folder Pattern       | File Pattern | Depth    |
| ------------ | -------------------- | ------------ | -------- |
| Karoseriebau | `1e*`                | `K*-*.csv`   | Variable |
| Lackiererei  | `^L1.+$` or `^C1.+$` | `*.s7p`      | 4 levels |
| Montage      | `^M1[A-Z0-9]+$`      | `*.s7p`      | 3 levels |

## Troubleshooting

### Common Issues

1. **"No target folders found"** - Check directory structure and naming conventions
2. **"Missing CSV/S7P"** - Verify project files exist in expected locations
3. **Execution Policy Error** - Use `-ExecutionPolicy Bypass` parameter
4. **Path Not Found** - Update `$basePath` variable in script configuration

### Debug Information

- Check console output for detailed processing information
- Review warning log files for specific error details
- Verify `vdClientArchive` directory structure matches expectations

## Version History

The repository maintains old versions of generated files:

- `RSE_old.bat`, `karo_RSE_old.bat`, etc. - Previous batch file versions
- Warning logs accumulate entries across multiple runs

## Notes

- Scripts use UTF-8 encoding to handle special characters in German folder names
- All file paths support spaces and special characters through proper quoting
- The system is designed for Siemens Step7 integration in industrial automation environments
- Each script can run independently or as part of a larger automation workflow

## Support

For issues or questions regarding the backup server scripts, check:

1. Console output for immediate error information
2. Warning log files for detailed error tracking
3. Directory structure alignment with expected patterns
