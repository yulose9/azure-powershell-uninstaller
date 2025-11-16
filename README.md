# Remove-AzurePowerShellModules

A robust PowerShell script to completely and aggressively remove all versions of Azure PowerShell modules from a system. This includes MSI-installed versions, modules from the PowerShell Gallery (`Az` and `AzureRM`), and any leftover files and folders.

## Description

This script performs a comprehensive "scorched earth" removal in three main stages:

1.  **Checks for Administrator Privileges**: Ensures the script has the necessary permissions to run.
2.  **Uninstalls MSI Versions**: Finds and uninstalls any system-wide "Azure PowerShell" installations.
3.  **Uninstalls PowerShellGet Modules**: Finds and uninstalls all versions of `Az.*` and `AzureRM.*` modules from all user paths.
4.  **Cleans Leftover Folders**: Scans all PowerShell module paths for any residual `Az.*` or `AzureRM.*` folders and deletes them to ensure a clean state.

## How to Use

1.  Clone this repository or download the `Remove-AzurePowerShellModules.ps1` script.
2.  Right-click the script file.
3.  Select **"Run with PowerShell"** or **"Run as Administrator"**.

> [!WARNING]
> This script is destructive and will permanently remove all Azure PowerShell components it finds. Run this with caution. It is recommended to close all PowerShell sessions before running to prevent file-locking issues.
