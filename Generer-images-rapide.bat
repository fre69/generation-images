@echo off
rem Generation d'images en local : KoboldCpp + Z-Image Turbo, page generer.html.
rem Fermer cette fenetre arrete le serveur et libere la carte graphique.
rem Fichier en ASCII pur : cmd lit les .bat dans la page de code OEM, un accent casse la lecture.
title Generation d'images - fermer cette fenetre pour arreter
cd /d "%~dp0"

rem Ouvre la page des que le serveur repond (le chargement prend quelques secondes).
start "" /b powershell -NoProfile -WindowStyle Hidden -Command "while (-not (Test-NetConnection localhost -Port 5001 -InformationLevel Quiet -WarningAction SilentlyContinue)) { Start-Sleep 1 }; Start-Process '%~dp0generer.html'"

rem Qwen3-4B sert deux fois : encodeur de texte de l'image et traducteur francais -> anglais.
"%~dp0koboldcpp.exe" --skiplauncher --quiet --port 5001 ^
  --model "%~dp0models\Qwen3-4B-Instruct-2507-Q8_0.gguf" --contextsize 2048 --gpulayers 99 ^
  --sdmodel "%~dp0models\z_image_turbo-Q8_0.gguf" ^
  --sdllm "%~dp0models\Qwen3-4B-Instruct-2507-Q8_0.gguf" ^
  --sdvae "%~dp0models\ae.safetensors" ^
  --sdflashattention --sdtiledvae 768
