$ErrorActionPreference='Stop'
$fw=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$metadata=Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\UnionMetadata'
$md=Get-ChildItem $metadata -Directory | Where-Object Name -Match '^10\.0\.\d+\.0$' |
    Sort-Object { [version]$_.Name } -Descending | ForEach-Object { Join-Path $_.FullName 'Windows.winmd' } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (!$md) {throw 'Install the Windows 10 SDK (17763 or later).'}
& "$fw\csc.exe" /nologo /optimize+ /target:exe /platform:x64 "/r:$fw\System.Runtime.WindowsRuntime.dll" "/r:$md" "/r:$fw\System.Runtime.dll" "/out:$PSScriptRoot\WindowEdges.bin" /r:System.IO.Compression.dll "/resource:$PSScriptRoot\release-public.xml,release-public.xml" "$PSScriptRoot\WindowEdges.cs.txt" "$PSScriptRoot\ReleaseUpdate.cs.txt"
if ($LASTEXITCODE) {throw "Build failed"}
