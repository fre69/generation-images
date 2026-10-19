# Retelecharge tout ce que git ne contient pas : koboldcpp.exe et les modeles (~38 Go).
# Usage : powershell -ExecutionPolicy Bypass -File Telecharger-modeles.ps1
# Les fichiers deja presents avec la bonne taille sont sautes ; un telechargement interrompu reprend.
# Fichier en ASCII : Windows PowerShell 5.1 lit un .ps1 sans BOM dans la page de code ANSI.

$ErrorActionPreference = 'Stop'
$racine = $PSScriptRoot
$hf = 'https://huggingface.co'

# koboldcpp.exe : empreinte publiee par GitHub pour cette version (C:\PROJETS n'est pas scanne par l'antivirus).
$kcpp = @{
    Url    = 'https://github.com/LostRuins/koboldcpp/releases/download/v1.123.1/koboldcpp.exe'
    Sha256 = '5619a9de2b694a3f8ea7c28b0f9f61f73e6bded17c00c214cdde80f8ac9f0512'
}

# Nom local, URL, taille exacte en octets (controle de fin de telechargement).
$modeles = @(
    @('qwen_image_2.1-Q8_0.gguf',              "$hf/leejet/Qwen-Image-2.1-GGUF/resolve/main/qwen_image_2.1-Q8_0.gguf", 7687155744),
    @('Qwen3VL-8B-Instruct-Q4_K_M.gguf',       "$hf/Qwen/Qwen3-VL-8B-Instruct-GGUF/resolve/main/Qwen3VL-8B-Instruct-Q4_K_M.gguf", 5027784800),
    @('mmproj-Qwen3VL-8B-Instruct-Q8_0.gguf',  "$hf/Qwen/Qwen3-VL-8B-Instruct-GGUF/resolve/main/mmproj-Qwen3VL-8B-Instruct-Q8_0.gguf", 752289728),
    @('qwen_image_2.1_vae_bf16.safetensors',   "$hf/Comfy-Org/Qwen-Image-2.1/resolve/main/vae/qwen_image_2.1_vae_bf16.safetensors", 675509688),
    @('Qwen3-4B-Instruct-2507-Q4_K_M.gguf',    "$hf/unsloth/Qwen3-4B-Instruct-2507-GGUF/resolve/main/Qwen3-4B-Instruct-2507-Q4_K_M.gguf", 2497281120),
    @('z_image_turbo-Q8_0.gguf',               "$hf/leejet/Z-Image-Turbo-GGUF/resolve/main/z_image_turbo-Q8_0.gguf", 6577440704),
    @('Qwen3-4B-Instruct-2507-Q8_0.gguf',      "$hf/unsloth/Qwen3-4B-Instruct-2507-GGUF/resolve/main/Qwen3-4B-Instruct-2507-Q8_0.gguf", 4280405600),
    @('ae.safetensors',                        "$hf/camenduru/FLUX.1-dev/resolve/main/ae.safetensors", 335304388),
    @('RealESRGAN_x4plus.safetensors',         "$hf/Comfy-Org/Real-ESRGAN_repackaged/resolve/main/RealESRGAN_x4plus.safetensors", 66857836)
)

function Telecharger($url, $dest) {
    # curl.exe (livre avec Windows) : -C - reprend un fichier partiel.
    & curl.exe -L --fail --retry 3 -C - -o $dest $url
    if ($LASTEXITCODE -ne 0) { throw "echec du telechargement : $url" }
}

$exe = Join-Path $racine 'koboldcpp.exe'
if (-not (Test-Path $exe) -or (Get-FileHash $exe -Algorithm SHA256).Hash.ToLower() -ne $kcpp.Sha256) {
    Write-Host "koboldcpp.exe..."
    Remove-Item $exe -ErrorAction SilentlyContinue
    Telecharger $kcpp.Url $exe
    if ((Get-FileHash $exe -Algorithm SHA256).Hash.ToLower() -ne $kcpp.Sha256) {
        Remove-Item $exe; throw 'koboldcpp.exe : empreinte SHA-256 differente de celle publiee, fichier supprime'
    }
} else { Write-Host 'koboldcpp.exe : deja present et verifie' }

$dossier = Join-Path $racine 'models'
New-Item -ItemType Directory -Force $dossier | Out-Null
foreach ($m in $modeles) {
    $dest = Join-Path $dossier $m[0]
    if ((Test-Path $dest) -and (Get-Item $dest).Length -eq $m[2]) { Write-Host "$($m[0]) : deja present"; continue }
    Write-Host "$($m[0])..."
    Telecharger $m[1] $dest
    if ((Get-Item $dest).Length -ne $m[2]) { throw "$($m[0]) : taille inattendue, relancer le script pour reprendre" }
}
Write-Host 'Tout est en place. Lancer Generer-images.bat.'
