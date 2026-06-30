param(
    [Parameter(Mandatory)]
    [string]$Name
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path

$extensions = @(
    "*.cmake",
    "*.cpp",
    "*.txt",
    "*.json"
)

$files = foreach ($extension in $extensions) {
    Get-ChildItem `
        -Path $root `
        -Recurse `
        -File `
        -Filter $extension
}

foreach ($file in $files | Sort-Object FullName -Unique) {
    $content = Get-Content $file.FullName -Raw

    $newContent = $content `
        -replace [regex]::Escape("@PROJECT_NAME@"), $Name

    if ($newContent -ne $content) {
        Set-Content `
            -Path $file.FullName `
            -Value $newContent `
            -NoNewline
    }
}

Write-Host "Initialized project '$Name'."
Write-Host "You can now delete init-project.ps1 if desired."
