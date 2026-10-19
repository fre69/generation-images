@echo off
rem Generation et retouche d'images en local : KoboldCpp + Qwen-Image 2.1, page generer.html.
rem Fermer cette fenetre arrete le serveur et libere la carte graphique.
rem Fichier en ASCII pur et CRLF : cmd lit les .bat dans la page de code OEM, un accent casse la lecture.
rem Version rapide (Z-Image Turbo, ~18 s, sans retouche) : Generer-images-rapide.bat
title Generation d'images - fermer cette fenetre pour arreter
cd /d "%~dp0"

rem Ouvre la page des que le serveur repond (le chargement prend quelques secondes).
start "" /b powershell -NoProfile -WindowStyle Hidden -Command "while (-not (Test-NetConnection localhost -Port 5001 -InformationLevel Quiet -WarningAction SilentlyContinue)) { Start-Sleep 1 }; Start-Process '%~dp0generer.html'"

rem La carte est pleine au pic d'une retouche (~15 Go) : le traducteur francais -> anglais
rem (Qwen3-4B Q4) tourne sur le processeur (--gpulayers 0), l'encodeur Qwen3-VL aussi (par defaut).
rem --usecuda est indispensable : sans lui, --gpulayers 0 fait tout passer sur le processeur, image comprise.
"%~dp0koboldcpp.exe" --skiplauncher --quiet --port 5001 --usecuda ^
  --model "%~dp0models\Qwen3-4B-Instruct-2507-Q4_K_M.gguf" --contextsize 2048 --gpulayers 0 ^
  --sdmodel "%~dp0models\qwen_image_2.1-Q8_0.gguf" ^
  --sdllm "%~dp0models\Qwen3VL-8B-Instruct-Q4_K_M.gguf" ^
  --sdclip1 "%~dp0models\mmproj-Qwen3VL-8B-Instruct-Q8_0.gguf" ^
  --sdvae "%~dp0models\qwen_image_2.1_vae_bf16.safetensors" ^
  --sdflashattention --sdtiledvae 512