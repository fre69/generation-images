@echo off
rem Generation et retouche d'images en local : KoboldCpp + page generer.html.
rem Fermer cette fenetre arrete le serveur et libere la carte graphique.
rem Fichier en ASCII pur et CRLF : cmd lit les .bat dans la page de code OEM, un accent casse la lecture.
title Generation d'images - fermer cette fenetre pour arreter
cd /d "%~dp0"

rem Deja lance : on rouvre juste la page. Sans ce controle, un second double-clic demarrait
rem un doublon qui ne pouvait pas prendre le port mais chargeait quand meme le modele (13 Go de RAM).
rem On teste le processus et non le port : le port ne repond qu'apres ~15 s de chargement.
powershell -NoProfile -Command "if (Get-Process koboldcpp -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }"
if %errorlevel%==0 (
  start "" "%~dp0generer.html"
  exit /b
)

rem Ouvre la page des que le serveur repond (le chargement prend quelques secondes).
start "" /b powershell -NoProfile -WindowStyle Hidden -Command "while (-not (Test-NetConnection 127.0.0.1 -Port 5001 -InformationLevel Quiet -WarningAction SilentlyContinue)) { Start-Sleep 1 }; Start-Process '%~dp0generer.html'"

rem Demarre sur la version qualite (Qwen-Image 2.1). Le mode admin laisse la page basculer
rem sur configs\rapide.kcpps (Z-Image Turbo) et retour, ou liberer la carte, sans relancer.
rem --adminunloadtimeout 300 : decharge le modele 5 min apres la fin de la derniere generation ;
rem la page le recharge toute seule a la generation suivante.
rem --host 127.0.0.1 : le mode admin n'a pas de mot de passe, il ne doit pas etre joignable du reseau.
"%~dp0koboldcpp.exe" --config "%~dp0configs\qualite.kcpps" --admin --admindir "%~dp0configs" ^
  --adminunloadtimeout 300 --host 127.0.0.1 --port 5001 --skiplauncher --quiet