# Génération d'images en local

Création et retouche d'images sur la RTX 5060 Ti, sans installation : **KoboldCpp** (un seul
exécutable, moteur stable-diffusion.cpp) et deux modèles au choix. Remplace InvokeAI, trop
lourd et trop complexe pour un usage ponctuel.

François ne connaît pas la génération d'images : l'interface doit rester « une phrase, un
bouton ». Les réglages techniques sont fixés ici, pas demandés à l'utilisateur. Il génère
rarement : **la qualité prime sur le temps de génération**.

| Choix dans la page | Configuration | Modèle | Création | Retouche | Usage |
|---|---|---|---|---|---|
| **Qualité** (au démarrage) | `configs/qualite.kcpps` | Qwen-Image 2.1 Q8 | ~2 min | ~5-6 min | le plus fidèle au prompt, sait retoucher |
| **Rapide** | `configs/rapide.kcpps` | Z-Image Turbo Q8 | ~18 s | — | brouillons, essais d'idées |

## Lancer

Raccourci bureau « Générer des images » → `Generer-images.bat` (fenêtre réduite). Le serveur
démarre sur la configuration qualité, puis ouvre **`generer.html`**. **Fermer la fenêtre de
commande arrête le serveur** et libère la VRAM — à faire avant de relancer Ollama sur un gros
modèle.

- **Bascule de modèle à chaud** : le lanceur démarre KoboldCpp en mode admin
  (`--admin --admindir configs`). Les boutons Qualité / Rapide **ne font que choisir** ; au clic
  sur Générer, si le modèle choisi n'est pas celui en place (ou si la carte est libérée), la page
  appelle `POST /api/admin/reload_config {"filename": "rapide.kcpps"}` : KoboldCpp décharge le
  modèle et recharge l'autre configuration (~11 s), sur le même port ; la page attend que
  `/sdapi/v1/options` annonce le nouveau modèle. Charger dès le clic sur le bouton occupait la
  carte pour un simple choix.
- ⚠️ `reload_config` **ne remet pas à zéro le délai d'inactivité** : après plus de 5 min sans
  génération, KoboldCpp redéchargeait le modèle 3 s après l'avoir rechargé (sablier sans fin).
  La page appelle donc d'abord `POST /api/admin/check_state`, qui remet le délai à zéro et
  répond même sans modèle chargé. Dans `koboldcpp.py`, la branche `reload_config` est traitée
  avant la mise à jour de `last_active_timestamp`, `check_state` après. Port, hôte et mode admin sont conservés d'une
  configuration à l'autre (`protected_args` dans `koboldcpp.py`) : ils restent dans le lanceur,
  le reste (modèles, couches GPU, `usecuda`, `quiet`) vit dans les `.kcpps`.
- **Libérer la VRAM** sans fermer le serveur : bouton « Libérer la carte graphique » de la page
  (`reload_config {"filename": "unload_model"}`), et automatiquement **5 min après la fin de la
  dernière génération** (`--adminunloadtimeout 300` dans le lanceur). Seules les requêtes POST
  (générations, traductions) remettent ce délai à zéro, et à leur fin : une retouche de 6 min
  n'est pas coupée, et la vérification d'état de la page (GET toutes les 30 s) ne l'empêche
  pas. Modèle déchargé → `sd_model_checkpoint` vaut `"inactive"` ; la page recharge alors le
  dernier modèle choisi avant de générer (~15 s). KoboldCpp sait se réveiller seul, mais
  seulement en mode routeur, d'où le rechargement fait par la page.
- **Onglet fermé** (ou rechargé) : la page envoie `unload_model` par `navigator.sendBeacon`
  sur `pagehide` (seul envoi qui aboutit pendant la fermeture ; KoboldCpp lit le JSON même en
  `text/plain`). Pas pendant un travail (génération, agrandissement, chargement) : la fermeture
  ne doit rien interrompre, le délai de 5 min prend le relais. Vérifié par navigation ; le
  panneau navigateur de Claude ne déclenche pas `pagehide` quand il ferme un onglet, Firefox si.
- **Conflit avec Ollama** : l'extension mail charge gemma (13 Go) à chaque tri. Si gemma est
  sur la carte, Qwen-Image se charge quand même mais en grande partie en RAM (+0,4 Go de VRAM
  seulement, 8 Go de RAM) : génération très lente, RAM saturée. Inversement, gemma déborde si le
  générateur occupe la carte. Le déchargement à 5 min limite le chevauchement ; sinon
  `ollama stop gemma-4-26b:iq4xs-texte` (il se recharge à la demande).
- **Un seul serveur** : le lanceur rouvre seulement la page si un processus `koboldcpp` tourne
  déjà. Il teste le processus et non le port, qui ne répond qu'après ~15 s de chargement : un
  double-clic pendant ce délai créait un doublon qui ne prenait pas le port mais chargeait le
  modèle (13 Go de RAM perdus).
- ⚠️ **Ne pas modifier `Generer-images.bat` pendant qu'il tourne** : `cmd` relit le fichier au
  fil de l'exécution ; à l'arrêt de KoboldCpp, il a poursuivi dans la nouvelle version et relancé
  un serveur. Fermer la fenêtre d'abord.
- **`--host 127.0.0.1`** : le mode admin n'a pas de mot de passe, il ne doit pas être joignable
  du réseau local (par défaut KoboldCpp écoute sur toutes les interfaces). La page appelle donc
  `127.0.0.1`, pas `localhost` (qui peut se résoudre en IPv6).
- Régénérer un `.kcpps` : relancer `koboldcpp.exe` avec les options voulues et
  `--exportconfig configs\<nom>.kcpps` (chemins absolus), puis remettre `quiet`, `skiplauncher`
  et `usecuda: ["normal","mmq"]` (l'export écrit `usecuda: []`, que le code teste comme faux).
- `generer.html` est la page maison, en français. Elle lit le modèle chargé
  (`/sdapi/v1/options`) et applique ses réglages (`PROFILS`). Onglet **Créer** : description +
  format (ratio et résolution affichés). Onglet **Retoucher** : image (clic, glisser ou
  Ctrl + V) + consigne ; « Retoucher cette image » enchaîne sur un résultat. Grisé en rapide.
- Ouverte en `file://` : KoboldCpp accepte l'origine `null` (CORS). Pour la piloter dans le
  navigateur de Claude, la servir en HTTP (`python -m http.server`) : le panneau ne manipule pas
  les fichiers locaux.
- La page Stable UI de KoboldCpp (`http://localhost:5001/sdui`) existe toujours, mais ses valeurs
  par défaut sont codées en dur (20 étapes, 512×512, CFG 5) : mauvais pour nos deux modèles.
- Les `.bat` doivent rester en **ASCII et fins de ligne CRLF** (`.gitattributes`) : un accent
  ou des fins de ligne LF font sauter des lignes à `cmd` (« koboldcpp.exe n'est pas reconnu »).
- `koboldcpp.exe` lance un processus enfant : pour l'arrêter à la main, tuer **tous** les
  processus `koboldcpp`, sinon l'enfant garde le port 5001 et la VRAM.
- `/sdapi/v1/progress` reste à zéro pendant la génération : la page affiche le temps écoulé et
  une estimation par modèle (`PROFILS[].duree`).

## Traduction automatique en anglais

Les deux encodeurs comprennent mal le français, vérifié sur le même prompt :
« une cerise sur un gâteau » → des fraises (Z-Image), un gâteau sans cerise (Qwen-Image) ;
en anglais, une cerise dans les deux cas. `generer.html` fait donc traduire la description par
**Qwen3-4B**, chargé comme modèle de texte (`--model`, `/v1/chat/completions`, < 1 s).

- Le texte **entre guillemets** est à écrire dans l'image : il est remplacé par des repères
  `[[1]]` avant la traduction puis remis tel quel (le traducteur le traduisait malgré la
  consigne : « Robots & impression 3D » → "Robots & 3D printing"). Repère perdu → description
  envoyée sans traduction.
- La traduction s'affiche sous le bouton (« Envoyé au modèle : … »).
- Consigne « anglais idiomatique » : sans elle, « chat roux » → "red cat" au lieu de
  "ginger cat". Limite connue du Qwen3-4B Q4 sur le vocabulaire pointu : « cheval bai » →
  "white horse" (un bai est brun). Piste : un traducteur plus gros sur le processeur, si la RAM
  le permet (la VM Hyper-V en prend une bonne part).

## Mémoire (16 Go de VRAM, RAM juste à cause de la VM Hyper-V)

| | VRAM | Où tournent les morceaux |
|---|---|---|
| Qwen-Image | ~10 Go au repos, **~15,2 Go au pic d'une retouche** | diffusion + VAE sur la carte ; encodeur Qwen3-VL sur le processeur (par défaut de KoboldCpp) ; traducteur Qwen3-4B **Q4 sur le processeur** (`--gpulayers 0`) |
| Z-Image | ~13,4 Go en génération | tout sur la carte, traducteur Qwen3-4B Q8 compris (le même fichier sert d'encodeur, chargé deux fois par deux moteurs) |

⚠️ Avec `--gpulayers 0`, KoboldCpp désactive CUDA pour **tout**, image comprise (15,5 Go en
RAM, carte vide) : **`usecuda` est indispensable** dans `qualite.kcpps`.

Le temps d'une retouche vient de la diffusion (8,9 s/étape contre 3,6 en création : l'image de
référence allonge la séquence), pas de l'encodeur : le passer sur la carte ne gagnerait rien et
ne tiendrait pas.

## Réglages par modèle

| | Qwen-Image 2.1 | Z-Image Turbo |
|---|---|---|
| Étapes | **20 / 30 / 50** selon la finition choisie (Brouillon / Normale / Soignée) | **8**, fixe (distillé : plus n'améliore rien ; finition grisée) |
| CFG | **6** | **1** (au-delà l'image brûle) |
| Échantillonneur | euler | euler |
| Taille | ~1 Mpx, **multiples de 32** | ~1 Mpx, multiples de 16 |
| Retouche | image en `extra_images` (base64) + consigne dans `prompt` | non |

Durée affichée sous chaque finition et pendant l'attente : `fixe + étapes × s/étape` (`PROFILS`),
mesuré à 3,6 s/étape en création et 8,9 en retouche (Brouillon : 1 min 32 estimée, 1 min 31
mesurée). Au-delà de 50 étapes, Qwen-Image ne gagne plus rien de visible.

**Agrandir x4** (ESRGAN, `--sdupscaler` dans les deux `.kcpps`) : case sous la finition
(agrandit le résultat juste après la génération), bouton sous un résultat, et bouton « Agrandir
x4 sans retoucher » dans l'onglet Retoucher (l'image fournie, sans retouche, pour une petite
image pixelisée). `POST /sdapi/v1/extra-single-image {"image": b64}`. KoboldCpp **ignore
`upscaling_resize`** et agrandit toujours x4, le facteur du modèle : 1024 → 4096 (~20 Mo en
PNG) ; choix de François, on garde le x4 sans réduire. ~30 s pour 1 Mpx, 3 s pour 278×416 ;
pic de VRAM 10,8 Go en Qualité. L'agrandissement seul envoie l'original non réduit, limité à
1,5 Mpx (au-delà l'image n'est pas pixelisée et le x4 dépasserait 5000 px de côté). ESRGAN
lisse un peu les textures très fines ; les contours et le texte deviennent nets.

Les formats de la page (1024×1024, 1248×832, 832×1248, 1344×768, 768×1344) conviennent aux deux.
En retouche, la sortie garde les proportions de l'image d'origine, ramenée à ~1 Mpx et aux
multiples de 32 (l'image est redimensionnée dans le navigateur avant l'envoi). Au-delà d'~1 Mpx,
KoboldCpp réduit la taille (1536×1024 → 1248×832) : pour plus grand, il faudrait un agrandisseur
(`--sdupscaler`).

Les modèles écrivent bien le texte demandé « entre guillemets », mais Z-Image recopie volontiers
d'autres mots de la description (« site web pour un informaticien » → un écran marqué
« Inuornaticient ») ou invente des sous-titres. Décrire la scène sans mots parasites.

## Reconstruire après une perte de disque

Dépôt public GitHub **`fre69/generation-images`** (aucun secret : rien à protéger) : code, page, lanceur, configurations, doc.
Les binaires et les modèles n'y sont pas (~38 Go) ; un script les retélécharge :

```powershell
git clone https://github.com/fre69/generation-images C:\PROJETS\generation-images
powershell -ExecutionPolicy Bypass -File C:\PROJETS\generation-images\Telecharger-modeles.ps1
```

Le script saute ce qui est déjà présent (contrôle de taille), reprend un téléchargement
interrompu et vérifie le SHA-256 de `koboldcpp.exe`. Puis recréer le raccourci bureau vers
`Generer-images.bat` (fenêtre réduite, icône de `koboldcpp.exe`). Les `.kcpps` contiennent des
chemins absolus en `C:\PROJETS\generation-images\` : cloner au même endroit, ou les régénérer.
Toute nouvelle version d'un fichier ou de KoboldCpp doit être reportée dans le script.

## Fichiers (non versionnés, à retélécharger si besoin)

| Fichier | Rôle | Source |
|---|---|---|
| `koboldcpp.exe` | serveur + interfaces web | <https://github.com/LostRuins/koboldcpp/releases> (vérifier le SHA-256 publié par GitHub : `C:\PROJETS` est exclu de l'antivirus) |
| `models/qwen_image_2.1-Q8_0.gguf` | Qwen-Image : diffusion | `leejet/Qwen-Image-2.1-GGUF` |
| `models/Qwen3VL-8B-Instruct-Q4_K_M.gguf` | Qwen-Image : encodeur de texte | `Qwen/Qwen3-VL-8B-Instruct-GGUF` |
| `models/mmproj-Qwen3VL-8B-Instruct-Q8_0.gguf` | Qwen-Image : vision (indispensable à la retouche, `--sdclip1`) | idem |
| `models/qwen_image_2.1_vae_bf16.safetensors` | Qwen-Image : VAE (propre à la 2.1, non interchangeable) | `Comfy-Org/Qwen-Image-2.1`, dossier `vae/` |
| `models/Qwen3-4B-Instruct-2507-Q4_K_M.gguf` | traducteur (version qualité) | `unsloth/Qwen3-4B-Instruct-2507-GGUF` |
| `models/z_image_turbo-Q8_0.gguf` | Z-Image : diffusion | `leejet/Z-Image-Turbo-GGUF` |
| `models/Qwen3-4B-Instruct-2507-Q8_0.gguf` | Z-Image : encodeur **et** traducteur | `unsloth/Qwen3-4B-Instruct-2507-GGUF` |
| `models/ae.safetensors` | Z-Image : VAE (celui de FLUX.1) | `camenduru/FLUX.1-dev` (miroir non restreint) |
| `models/RealESRGAN_x4plus.safetensors` | agrandisseur x4 (les deux modes) | `Comfy-Org/Real-ESRGAN_repackaged` — la version safetensors ; KoboldCpp propose un `.pth` (pickle), refusé ici |

Uniquement des formats **GGUF / safetensors** : de la donnée pure, rien d'exécuté au
chargement. Ne jamais ajouter de `.ckpt` / `.pt` / `.bin` PyTorch (pickle, peut contenir du
code) — d'autant que le dossier n'est pas scanné.

Références : doc Qwen-Image 2.1 de stable-diffusion.cpp
(<https://github.com/leejet/stable-diffusion.cpp/blob/master/docs/qwen_image_2.1.md>, existe aussi
en version Turbo 8 étapes) ; gabarits KoboldCpp <https://huggingface.co/koboldcpp/kcppt>
(`flux2-klein-9b`, `Qwen-Image-2.1`…, en Q4 : ici Q8 pour la qualité).

## API (pour scripter)

Compatible Automatic1111 : `POST http://localhost:5001/sdapi/v1/txt2img` avec
`{"prompt": "...", "steps": 30, "cfg_scale": 6, "width": 1024, "height": 1024}` → image en
base64 dans `images[0]`. Retouche : ajouter `"extra_images": ["<png en base64>"]`.
