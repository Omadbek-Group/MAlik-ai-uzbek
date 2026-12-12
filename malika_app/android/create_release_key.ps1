# Malika AI uchun release (upload) kalitini yaratadi va key.properties yozadi.
# Parolni faqat siz kiritasiz; u hech qayerga yuborilmaydi.
# Ishga tushirish:  powershell -ExecutionPolicy Bypass -File create_release_key.ps1

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$keytool = 'D:\tools\jdk-21.0.13.1+2\bin\keytool.exe'
$jks = Join-Path $here 'malika-upload.jks'
$props = Join-Path $here 'key.properties'
$alias = 'malika-upload'

if (Test-Path $jks) {
    Write-Host "Kalit allaqachon bor: $jks" -ForegroundColor Yellow
    Write-Host "Uni o'chirmang! Play Store'ga yangilanishlar faqat shu kalit bilan chiqadi."
    exit 1
}

function Read-Plain([string]$prompt) {
    $s = Read-Host -AsSecureString $prompt
    $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
    try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
}

$p1 = Read-Plain 'Kalit paroli (kamida 6 belgi, faqat lotin harf/raqam)'
$p2 = Read-Plain 'Parolni takrorlang'
if ($p1 -ne $p2) { Write-Host 'Parollar mos emas.' -ForegroundColor Red; exit 1 }
if ($p1.Length -lt 6) { Write-Host 'Parol juda qisqa.' -ForegroundColor Red; exit 1 }
if ($p1 -notmatch '^[\x21-\x7E]+$') { Write-Host "Parolda faqat lotin harflari, raqamlar va belgilar bo'lsin (bo'sh joysiz)." -ForegroundColor Red; exit 1 }

$env:MALIKA_KS_PASS = $p1
try {
    & $keytool -genkeypair -v -keystore $jks -storetype PKCS12 `
        -keyalg RSA -keysize 2048 -validity 10000 -alias $alias `
        -dname 'CN=Malika AI, O=Malika, C=UZ' `
        -storepass:env MALIKA_KS_PASS -keypass:env MALIKA_KS_PASS
    if ($LASTEXITCODE -ne 0) { throw 'keytool xato bilan tugadi' }
} finally {
    Remove-Item Env:\MALIKA_KS_PASS -ErrorAction SilentlyContinue
}

# Java Properties formati: '\' belgisi qochirilishi kerak.
$esc = $p1.Replace('\', '\\')
$text = "storePassword=$esc`nkeyPassword=$esc`nkeyAlias=$alias`nstoreFile=malika-upload.jks`n"
[IO.File]::WriteAllText($props, $text, (New-Object Text.ASCIIEncoding))

Write-Host ''
Write-Host "Tayyor: $jks" -ForegroundColor Green
Write-Host "Tayyor: $props" -ForegroundColor Green
Write-Host "MUHIM: malika-upload.jks va parolni xavfsiz joyda zaxiralang (flesh, parol menejeri)." -ForegroundColor Yellow
Write-Host "Kalit yo'qolsa, Play Store'dagi ilovani yangilab bo'lmaydi."
