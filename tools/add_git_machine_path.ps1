$ErrorActionPreference = "Stop"
$gitCmd = "C:\Program Files\Git\cmd"
$key = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment"
$current = (Get-ItemProperty -Path $key -Name Path).Path
if ($current -notlike "*$gitCmd*") {
    $updated = $current.TrimEnd(";") + ";" + $gitCmd
    Set-ItemProperty -Path $key -Name Path -Value $updated -Type ExpandString
}
$after = (Get-ItemProperty -Path $key -Name Path).Path
$log = "D:\project rob\tools\add_git_machine_path.log"
@(
    "MACHINE_HAS_GIT=$($after -like '*\Git\cmd*')"
    "MACHINE_PATH=$after"
) | Set-Content -LiteralPath $log -Encoding UTF8
if ($after -notlike "*\Git\cmd*") {
    exit 1
}
