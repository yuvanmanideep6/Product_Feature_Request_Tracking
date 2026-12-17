param(
    [string]$Target = "CloudnestDE",
    [string[]]$Metadata,
    [switch]$Seed,
    [switch]$DemoUsers
)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)
$cli = ".tools/node_modules/.bin/sf.cmd"
if (!(Test-Path $cli)) { $cli = "sf.cmd" }
function Invoke-CloudnestCli {
    & $cli @args
    if ($LASTEXITCODE -ne 0) { throw "Salesforce command failed. See CLI output above." }
}
function Read-CloudnestQuery([string]$Query) {
    $data = & $cli data query --target-org $Target --query $Query --json | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0) { throw $data.message }
    return $data.result.records
}
$info = Read-CloudnestQuery "SELECT OrganizationType FROM Organization"
if ($info.OrganizationType -ne 'Developer Edition') { throw "Choose a Developer Edition org." }
$scheduled = Read-CloudnestQuery "SELECT Id FROM CronTrigger WHERE CronJobDetail.Name='Cloudnest nightly company count' AND State='WAITING'"
if ($Metadata) {
    Invoke-CloudnestCli project deploy start --metadata $Metadata --target-org $Target --test-level RunSpecifiedTests --tests CNTrackerTest --wait 30
} elseif (!$scheduled) {
    Invoke-CloudnestCli project deploy start --source-dir force-app --target-org $Target --test-level RunSpecifiedTests --tests CNTrackerTest --wait 30
    Invoke-CloudnestCli org assign permset --name CN_Product --target-org $Target
} else {
    Write-Host "Nightly job is active. Running verification only. Use -Metadata for targeted updates excluding CNReach."
}
Invoke-CloudnestCli apex run test --tests CNTrackerTest --target-org $Target --code-coverage --result-format human --wait 15
if ($DemoUsers) { Invoke-CloudnestCli apex run --file scripts/personas.apex --target-org $Target }
if ($Seed) {
    Invoke-CloudnestCli apex run --file scripts/sample.apex --target-org $Target
    Invoke-CloudnestCli apex run --file scripts/refresh.apex --target-org $Target
}

