# Génération d'images en local

Texte → image sur la RTX 5060 Ti, sans installation : **KoboldCpp** (un seul exécutable, moteur
stable-diffusion.cpp) et le modèle **Z-Image Turbo** (Alibaba Tongyi, 6B). Remplace InvokeAI,
trop lourd et trop complexe pour un usage ponctuel.

François ne connaît pas la génération d'images : l'interface doit rester « une phrase, un
bouton ». Les réglages techniques sont fixés ici, pas demandés à l'utilisateur.

## Lancer

Raccourci bureau « Générer des images » → `Generer-images.bat` (fenêtre réduite). Le serveur
charge le modèle, puis ouvre **`generer.html`** : une description, un format, un bouton. **Fermer
la fenêtre de commande arrête le serveur** et libère la VRAM — à faire avant de relancer Ollama
sur un gros modèle : les deux ensemble ne tiennent pas dans 16 Go.

- `generer.html` est la page maison, en français, qui fixe les réglages du modèle et n'expose que
  les formats (ratio et résolution affichés). Ouverte en `file://` : KoboldCpp accepte l'origine
  `null` (CORS). Pour la piloter dans le navigateur de Claude, la servir en HTTP
  (`python -m http.server`), le panneau ne manipule pas les fichiers locaux.
- La page Stable UI de KoboldCpp (`http://localhost:5001/sdui`) existe toujours, mais ses valeurs
  par défaut sont codées en dur pour les anciens modèles (20 étapes, 512×512, CFG 5) : mauvais
  résultats avec Z-Image Turbo si on ne les change pas.
- `Generer-images.bat` doit rester en **ASCII et fins de ligne CRLF** : un accent ou des fins
  de ligne LF font sauter des lignes à `cmd` (« koboldcpp.exe n'est pas reconnu »).
- `koboldcpp.exe` lance un processus enfant : pour l'arrêter à la main, tuer **tous** les
  processus `koboldcpp`, sinon l'enfant garde le port 5001 et la VRAM.

## Réglages qui comptent (Z-Image Turbo)

| Réglage | Valeur | Pourquoi |
|---|---|---|
| Étapes | **8** | modèle distillé « Turbo » : plus d'étapes n'améliore rien |
| CFG | **1** | idem, au-delà l'image brûle |
| Échantillonneur | euler | celui prévu par le modèle |
| Taille | ~1 Mpx, multiples de 16 (1024×1024, 1248×832, 1344×768…) | résolution native. Au-delà, KoboldCpp ramène la taille à ~1 Mpx (1536×1024 → 1248×832) : pour plus grand, il faudrait un agrandisseur (`--sdupscaler`) |
| Prompt | phrase naturelle, français accepté | pas besoin des listes de mots-clés des anciens modèles |
| Prompt négatif | vide | ignoré à CFG 1 |

**Traduction automatique en anglais** : l'encodeur de Z-Image comprend mal le français
(« une cerise sur un gâteau » → des fraises ; « a cake with a single cherry on top » → une
cerise, vérifié). `generer.html` fait donc traduire la description par le même Qwen3-4B,
chargé aussi comme modèle de texte (`--model`, `/v1/chat/completions`, ~0,5 s), en gardant tel
quel le texte entre guillemets. La traduction s'affiche sous le bouton. VRAM : ~13,4 Go en
pleine génération avec les deux rôles chargés (16 Go sur la carte).

Le modèle écrit très bien le texte demandé « entre guillemets », mais recopie volontiers
d'autres mots de la description (« site web pour un informaticien » → un écran marqué
« Inuornaticient ») ou invente des sous-titres. Décrire la scène sans mots parasites.

## Fichiers (non versionnés, à retélécharger si besoin)

| Fichier | Rôle | Source |
|---|---|---|
| `koboldcpp.exe` | serveur + interface web | <https://github.com/LostRuins/koboldcpp/releases> (vérifier le SHA-256 publié par GitHub : `C:\PROJETS` est exclu de l'antivirus) |
| `models/z_image_turbo-Q8_0.gguf` | modèle de diffusion | `leejet/Z-Image-Turbo-GGUF` |
| `models/Qwen3-4B-Instruct-2507-Q8_0.gguf` | encodeur de texte | `unsloth/Qwen3-4B-Instruct-2507-GGUF` |
| `models/ae.safetensors` | VAE (celui de FLUX.1) | `camenduru/FLUX.1-dev` (miroir non restreint) |

Uniquement des formats **GGUF / safetensors** : de la donnée pure, rien d'exécuté au
chargement. Ne jamais ajouter de `.ckpt` / `.pt` / `.bin` PyTorch (pickle, peut contenir du
code) — d'autant que le dossier n'est pas scanné.

Gabarits officiels KoboldCpp (autres modèles, réglages de référence) :
<https://huggingface.co/koboldcpp/kcppt> — `flux2-klein-9b`, `Qwen-Image-2.1` (génération et
retouche d'image), etc. Les quantifications y sont en Q4 ; ici on a pris Q8 pour la qualité.

## API (pour scripter)

Compatible Automatic1111 : `POST http://localhost:5001/sdapi/v1/txt2img` avec
`{"prompt": "...", "steps": 8, "cfg_scale": 1, "width": 1024, "height": 1024}` → image en
base64 dans `images[0]`.
