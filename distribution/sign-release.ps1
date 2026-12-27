param([switch]$Initialize)
$ErrorActionPreference='Stop'
$name='V1Desktop-Release-v1'
$public=Join-Path $PSScriptRoot '../native/release-public.xml'
if($Initialize){
    if((Test-Path $public) -or [System.Security.Cryptography.CngKey]::Exists($name)){throw 'Existing key. Do not replace it.'}
    $settings=[System.Security.Cryptography.CngKeyCreationParameters]::new()
    $settings.KeyUsage=[System.Security.Cryptography.CngKeyUsages]::Signing
    $settings.ExportPolicy=[System.Security.Cryptography.CngExportPolicies]::None
    $settings.Parameters.Add([System.Security.Cryptography.CngProperty]::new('Length',[BitConverter]::GetBytes(3072),[System.Security.Cryptography.CngPropertyOptions]::None))
    $key=[System.Security.Cryptography.CngKey]::Create([System.Security.Cryptography.CngAlgorithm]::Rsa,$name,$settings)
}else{
    $key=[System.Security.Cryptography.CngKey]::Open($name)
}
$rsa=[System.Security.Cryptography.RSACng]::new($key)
try{
    if($Initialize){
        $rsa.ToXmlString($false)|Set-Content $public -Encoding ascii
        return
    }
    if($rsa.ToXmlString($false) -cne (Get-Content $public -Raw).Trim()){throw 'Wrong release key'}
    $exe=Join-Path $PSScriptRoot 'out/V1-Desktop.exe'
    $signature=$rsa.SignData([IO.File]::ReadAllBytes($exe),[System.Security.Cryptography.HashAlgorithmName]::SHA256,[System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
    [IO.File]::WriteAllBytes("$exe.sig",$signature)
    $files=$exe,"$exe.sig","$PSScriptRoot/../NOTICE.txt","$PSScriptRoot/../LICENSE","$PSScriptRoot/Godot-LICENSE.txt","$PSScriptRoot/Godot-COPYRIGHT.txt"
    Compress-Archive -LiteralPath $files -DestinationPath "$PSScriptRoot/out/V1-Desktop-Portable.zip" -Force
}finally{
    $rsa.Dispose()
    $key.Dispose()
}
