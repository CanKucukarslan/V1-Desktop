param([string]$Godot="godot",[string]$NSIS="makensis",[switch]$UIOnly)
$ErrorActionPreference="Stop"
$base=Split-Path -Parent $PSScriptRoot
$out=Join-Path $PSScriptRoot "out"
New-Item $out -ItemType Directory -Force|Out-Null
if(!$UIOnly){
    & "$base/native/build.ps1"
    & $Godot --headless --path $base --import
    if($LASTEXITCODE){throw "Import failed"}
    & $Godot --headless --path $base --export-release "Windows Desktop" "$out/V1-Desktop.exe"
    if($LASTEXITCODE){throw "Export failed"}
    & $NSIS /V2 "$PSScriptRoot/setup.nsi"
    if($LASTEXITCODE){throw "Packaging failed"}
}
$items=Get-ChildItem "$PSScriptRoot/art/*.png","$base/art/v1.png","$PSScriptRoot/strings.txt","$out/Payload.exe"
$resources=$items|ForEach-Object {"/resource:$($_.FullName),$($_.Name)"}
& "$env:WINDIR/Microsoft.NET/Framework64/v4.0.30319/csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /r:System.Windows.Forms.dll /r:System.Drawing.dll "/win32icon:$base\native\v1.ico" "/out:$out\V1-Desktop-Kurulum.exe" @resources "$PSScriptRoot\Wizard.cs"
if($LASTEXITCODE){throw "Wizard build failed"}

