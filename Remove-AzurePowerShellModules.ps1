<#
.SYNOPSIS
    A robust script to completely remove all Azure PowerShell modules.
    This includes MSI-installed versions, modules from the PowerShell Gallery
    (Az and AzureRM), and any leftover files and folders.

.DESCRIPTION
    This script performs a comprehensive "scorched earth" removal in four stages:
    1. Checks for and requests Administrator privileges.
    2. Finds and uninstalls any MSI-based "Azure PowerShell" installations.
    3. Finds and uninstalls ALL versions of 'Az.*' and 'AzureRM.*' modules
       from the PowerShell Gallery.
    4. Scans all PowerShell module paths for any leftover 'Az.*' or 'AzureRM.*'
       folders and deletes them.

.NOTES
    Run this script as an Administrator.
    This script is destructive and will remove all Azure PowerShell components.
    It may not remove modules installed via other means (e.g., custom scripts, manual copy).
#>

# ===================================================================
# ONE-CLICK FULL UNINSTALL SCRIPT
# Removes ALL Az and AzureRM modules (MSI and PowerShellGet)
# --- MUST be run as Administrator ---
# ===================================================================

# -----------------------------------------------------
# 1. CHECK FOR ADMINISTRATOR PRIVILEGES
# -----------------------------------------------------
Write-Host "Checking for Administrator privileges..." -ForegroundColor Yellow
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Warning "This script must be run as an Administrator."
    Write-Warning "Please right-click the script and 'Run as Administrator'."
    # Pause to allow user to read the message
    if ($Host.Name -eq "ConsoleHost") {
        Read-Host "Press Enter to exit..."
    }
    Exit
}
Write-Host "Administrator privileges confirmed." -ForegroundColor Green


Write-Host "=== START: Full Az + AzureRM Uninstall ==(This may take several minutes) ===" -ForegroundColor Cyan

# -----------------------------------------------------
# 2. UNINSTALL MSI VERSION (if installed)
# -----------------------------------------------------
Write-Host "`n[Step 1/3] Checking for MSI-installed Azure PowerShell..." -ForegroundColor Yellow

$msiNames = @(
    "Azure PowerShell",
    "Microsoft Azure PowerShell"
)

# Search 32-bit and 64-bit Uninstall registry keys
$registryKeys = @(
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
    "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
)

$msiApps = Get-ItemProperty -Path $registryKeys -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -in $msiNames -and $_.UninstallString } |
    Select-Object -Unique DisplayName, UninstallString

if ($msiApps) {
    foreach ($app in $msiApps) {
        Write-Host "MSI version found: $($app.DisplayName). Attempting uninstall..." -ForegroundColor Red
        try {
            # Start the uninstaller process and wait for it to complete
            $uninstallProcess = Start-Process "cmd.exe" -ArgumentList "/c $($app.UninstallString) /quiet /norestart" -Wait -PassThru
            if ($uninstallProcess.ExitCode -ne 0) {
                Write-Warning "Uninstaller for '$($app.DisplayName)' finished with a non-zero exit code: $($uninstallProcess.ExitCode). Manual uninstallation may be required."
            } else {
                Write-Host "Successfully uninstalled MSI: $($app.DisplayName)." -ForegroundColor Green
            }
        } catch {
            Write-Error "Failed to uninstall MSI: $($app.DisplayName). Error: $_.Exception.Message"
            Write-Warning "You may need to uninstall this program manually from 'Add or remove programs'."
        }
    }
} else {
    Write-Host "No MSI-installed Azure PowerShell detected." -ForegroundColor Green
}

# -----------------------------------------------------
# 3. UNINSTALL PowerShellGet MODULES (Az and AzureRM)
# -----------------------------------------------------
Write-Host "`n[Step 2/3] Scanning for PowerShellGet modules (Az.*, AzureRM.*)..." -ForegroundColor Yellow

# Get all modules first, then filter. This is more reliable.
$allModules = Get-InstalledModule -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "Az.*" -or $_.Name -like "AzureRM.*" }

if ($allModules) {
    # Sort to get main modules (Az, AzureRM) last, in case of dependency issues
    $sortedModules = $allModules | Sort-Object -Property @{Expression = { $_.Name -eq 'Az' -or $_.Name -eq 'AzureRM' }}

    $moduleNames = $sortedModules | Select-Object -ExpandProperty Name -Unique
    Write-Host "Found modules: $($moduleNames -join ', ')" -ForegroundColor Cyan

    foreach ($mod in $sortedModules) {
        Write-Host "Uninstalling module: $($mod.Name) (Version: $($mod.Version))" -ForegroundColor Red
        try {
            # Unload from session in case it's in use
            Remove-Module -Name $mod.Name -Force -ErrorAction SilentlyContinue
            
            # Uninstall all versions of this specific module
            Uninstall-Module -Name $mod.Name -AllVersions -Force -ErrorAction Stop
            Write-Host "Successfully uninstalled $($mod.Name)." -ForegroundColor Green
        } catch {
            Write-Warning "Could not uninstall module: $($mod.Name). Error: $_.Exception.Message"
            Write-Warning "This can happen if files are in use or locked. A reboot may be required before running this script again."
        }
    }
} else {
    Write-Host "No Az or AzureRM modules found in PowerShellGet paths." -ForegroundColor Green
}


# -----------------------------------------------------
# 4. REMOVE LEFTOVER MODULE FOLDERS
# -----------------------------------------------------
Write-Host "`n[Step 3/3] Cleaning leftover module folders..." -ForegroundColor Yellow

# Split the PSModulePath environment variable to get all possible module locations
$modulePaths = $env:PSModulePath -split [System.IO.Path]::PathSeparator | Where-Object { $_ -and (Test-Path $_) }

foreach ($path in $modulePaths) {
    Write-Host "Scanning path: $path" -ForegroundColor Gray

    try {
        $leftoverFolders = Get-ChildItem -Path $path -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like "Az.*" -or $_.Name -like "AzureRM.*" }

        foreach ($folder in $leftoverFolders) {
            Write-Host "Deleting folder: $($folder.FullName)" -ForegroundColor Red
            try {
                Remove-Item -Recurse -Force -Path $folder.FullName -ErrorAction Stop
            } catch {
                Write-Error "FAILED to delete folder: $($folder.FullName). Error: $_.Exception.Message"
                Write-Warning "Files may be in use. A reboot may be required to delete this folder manually."
            }
        }
    } catch {
        Write-Warning "Could not scan path '$path'. Error: $_.Exception.Message"
    }
}

Write-Host "`n=== DONE: Complete removal of Az & AzureRM modules ===" -ForegroundColor Green
Write-Host "Please close and re-open all PowerShell windows to ensure modules are fully unloaded."