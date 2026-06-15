param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$GradleArgs = @("test")
)

$ErrorActionPreference = "Stop"

if (-not $GradleArgs -or $GradleArgs.Count -eq 0) {
    $GradleArgs = @("test")
}

$Blocked = @("publish", "publishToMavenLocal", "uploadArchives", "deploy")
foreach ($Arg in $GradleArgs) {
    if ($Arg -in $Blocked) {
        throw "Blocked Gradle task: $Arg"
    }
}

$Workspace = (Get-Location).Path
$Image = "gradle:8.14.3-jdk21"

docker run --rm `
    -v "${Workspace}:/workspace" `
    -w /workspace `
    -e GRADLE_USER_HOME=/workspace/.gradle-cache `
    $Image `
    gradle @GradleArgs
