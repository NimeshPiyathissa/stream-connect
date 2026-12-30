<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/banner-dark.svg">
    <img src="assets/banner-light.svg" alt="stream-connect. One command. One key. Connected. Server එකක් සහ portal එකක් දිලිසෙන රේඛාවකින් යා කර ඇති චිත්‍රයක්. රේඛාව මැද key එකක් ඇත.">
  </picture>
</p>

<p align="center">
  Streaming server එකේ එක command එකක් run කර, ලැබෙන key එක admin portal එකේ paste කරන්න. එවිට ඒ දෙක සම්බන්ධ වේ.
</p>

<p align="center">
  <a href="https://github.com/NimeshPiyathissa/stream-connect/actions/workflows/check.yml"><img src="https://github.com/NimeshPiyathissa/stream-connect/actions/workflows/check.yml/badge.svg?branch=main" alt="GitHub Actions checks වල තත්ත්වය"></a>
  <a href="#before"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/badge-ubuntu-dark.svg"><img src="assets/badge-ubuntu-light.svg" alt="Ubuntu 22.04 සහ 24.04"></picture></a>
  <a href="connect.sh"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/badge-bash-dark.svg"><img src="assets/badge-bash-light.svg" alt="Shell: Bash"></picture></a>
  <a href="LICENSE"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/badge-license-dark.svg"><img src="assets/badge-license-light.svg" alt="License: MIT"></picture></a>
</p>

<p align="center"><a href="README.md">English</a> | <b>සිංහල</b></p>

<a id="start"></a>

## ඉක්මන් ආරම්භය

SSH වලින් server එකට sign in වී, මෙය run කරන්න:

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash
```

1. Command එක **run** කර, menu එකෙන් අංකයක් type කරන්න. හිස් server එකකට `1`. Platform එක දැනටමත් install කර ඇත්නම් `2`.
2. Key එක **copy** කරන්න. එය `ZSC1.` වලින් පටන් ගන්නා සම්පූර්ණ පේළියයි.
3. එය **Admin portal > Streaming servers > Connect a server** තුළ **paste** කරන්න.

ඉන්පසු server window එකේ **Connected** කියා ඉබේම පෙන්වයි:

<p align="center">
  <picture>
    <source media="(max-width: 1011px) and (prefers-color-scheme: dark)" srcset="assets/connected-phone-dark.svg">
    <source media="(max-width: 1011px)" srcset="assets/connected-phone-light.svg">
    <source media="(prefers-color-scheme: dark)" srcset="assets/connected-dark.svg">
    <img src="assets/connected-light.svg" alt="Terminal window එකක්. CONNECTION KEY - copy the whole line යන කොටුවේ උදාහරණ key එකක් (ඇත්ත එකක් නොවේ), ඉතිරි කාලය සහ paste කළ යුතු තැන ඇත. කොටුවට පහළින්: Connected. The portal has used the connection key.">
  </picture>
</p>

> [!NOTE]
> Streaming platform එක private එකකි. එය මෙහි නැත. එය install කිරීමට
> [read-only GitHub token](#token) එකක් අවශ්‍යයි.

## ක්‍රියා කරන හැටි

```mermaid
flowchart LR
  S["Server"] -->|makes| K["One-time key"]
  K -->|you paste it| P["Admin portal"]
  classDef box fill:#0c1730,stroke:#4590ff,stroke-width:2px,color:#eef3ff
  class S,K,P box
```

Script එක server එකේ ප්‍රධාන services, domain name එක සහ HTTPS බලා, key එකක් සාදන ලෙස platform එකට කියයි.
ඔබ key එක portal එකේ paste කළ විට, portal එක එය එක වරක් භාවිත කර server එකට සම්බන්ධ වේ.
Script එක ඒ තෙක් බලා සිට, සම්බන්ධ වූ විට ඔබට කියයි.

## Menu එක

<p align="center">
  <picture>
    <source media="(max-width: 1011px) and (prefers-color-scheme: dark)" srcset="assets/menu-phone-dark.svg">
    <source media="(max-width: 1011px)" srcset="assets/menu-phone-light.svg">
    <source media="(prefers-color-scheme: dark)" srcset="assets/menu-dark.svg">
    <img src="assets/menu-light.svg" alt="Stream Connect menu එක ඇති terminal window එකක්: 1 Install and connect, 2 Connect only, 3 New key, 4 Check, 5 Help, 0 Exit. පහළින්: Your choice.">
  </picture>
</p>

| තේරීම | භාවිත කරන්නේ කවදාද | Option |
|---|---|---|
| **1) Install and connect** | Server එක හිස් නම්. Platform එකේ setup එකට විනාඩි 15ත් 25ත් අතර කාලයක් ගත වේ. අතරමග නැවතුණොත් නැවත 1 තෝරන්න: නැවතුණු තැන සිට ඉදිරියට යයි. | `--install` |
| **2) Connect only** | Platform එක දැනටමත් install කර ඇත්නම්. | `--connect` |
| **3) New key** | අන්තිම key එක කල් ඉකුත් වී හෝ නැති වී ඇත්නම්. | `--new-key` |
| **4) Check** | ක්‍රියා කරන දේ බැලීමට. කිසිවක් වෙනස් නොකරයි. | `--check` |
| **5) Help** | සියලු options බැලීමට. | `--help` |

Menu එක නැතිව භාවිත කිරීමට, command එකේ අගට `-s --` සහ option එකක් එකතු කරන්න:

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash -s -- --check
```

> [!TIP]
> **Check** මගින් version එක, services, HTTPS, portal සම්බන්ධතාව, අන්තිම webhook එක සහ settings backup එක පෙන්වයි.
> යමක් වැරදී ඇති බව පෙනේ නම්, මුලින්ම එය run කරන්න.

<details>
<summary>තවත් options</summary>

- `--repo OWNER/NAME`: platform එකේ repository එක.
- `--branch NAME`: එහි branch එක. මේ option එක නැත්නම් `main`.
- `--install -- ...`: දෙවන `--` එකට පසුව ඇති සියල්ල platform එකේම setup එකට යයි. උදාහරණයක් ලෙස
  `--install -- --domain stream.example.com --new`.

</details>

## Key එක

- **එක වරක් පමණක් ක්‍රියා කරයි.** Portal එක එය භාවිත කළ පසු, කිසිවෙකුට එය නැවත භාවිත කළ නොහැක.
- **විනාඩි 30ක් වලංගුයි.** මේ කාලය තීරණය කරන්නේ platform එකයි. ඉතිරි කාලය screen එකේ `Time left:` ළඟ සැමවිටම පෙනේ.
- **කල් ඉකුත් වුවහොත්,** එය තවත් ක්‍රියා නොකරයි. Script එක `Make a new one now? [Y/n]` කියා අසයි. ඔව් කීමට Enter ඔබන්න.
- **අලුත් key එකක් සෑදුවහොත්,** භාවිත නොකළ පරණ key එක අවලංගු වේ.
- **වැරදි උත්සාහ නිසා key එක lock වී ඇතැයි portal එක කියනවා නම්,** අලුත් එකක් සාදන්න. Lock වූ බව server window එකට නොපෙනේ. එය
  තවමත් බලා සිටී. Ctrl+C ඔබා, command එක නැවත run කර, 3 තෝරන්න.
- **අලුත් key එකක් portal එක පිළිගන්නේ නැත්නම්,** DNS record එක යොමු වන්නේ පරණ server එකකට නොව මේ server එකටදැයි බලන්න.

Script එක බලා සිටින විට Ctrl+C ඔබන්න පුළුවන්. කාලය අවසන් වන තෙක් key එක වලංගුයි.

<a id="before"></a>

## පටන් ගැනීමට පෙර

| අවශ්‍ය දේ | විස්තර |
|---|---|
| Server එකක් | Ubuntu 22.04 හෝ 24.04. අලුත් install එකකට: හිස් server එකක්, CPU core 2ක් හෝ වැඩි, memory 4 GB හෝ වැඩි. |
| විවෘත ports | Provider ගේ firewall එකේ TCP 80 සහ 443. SSH සඳහා TCP 22. |
| Domain name එකක් | උදාහරණයක් ලෙස `stream.example.com`. එහි DNS record එක server එකට යොමු විය යුතුයි. |
| GitHub token එකක් | Platform එක install කිරීමට පමණි. Server එකේ ක්‍රියා කරන token එකක් save වී නැත්නම්, update කිරීමටත් අවශ්‍යයි. |
| Settings passphrase එකක් | අලුත් install එකකට පමණි. Platform එකේ setup එක එය අසයි. අකුරු 12ක් හෝ වැඩි එකක් යොදා, ආරක්ෂිතව තබා ගන්න. |

<a id="token"></a>

### Read-only GitHub token එක

<details>
<summary>සාදන හැටි, පියවරෙන් පියවර</summary>

Private platform repository එක අයිති GitHub account එකෙන් sign in වන්න.

1. දකුණු පස ඉහළ ඇති ඔබේ පින්තූරය click කර, **Settings** click කරන්න.
2. වම් පස පහළම ඇති **Developer settings** click කරන්න.
3. **Personal access tokens**, පසුව **Fine-grained tokens**, පසුව **Generate new token** click කරන්න.
4. **Token name**: උදාහරණයක් ලෙස `streaming server`. **Expiration**: උදාහරණයක් ලෙස දින 90.
5. **Resource owner**: platform repository එකේ අයිතිකරු.
6. **Repository access**: **Only select repositories** තෝරා, platform repository එක පමණක් තෝරන්න.
7. **Permissions**: **Contents** එකතු කර, එය **Read-only** කරන්න. *Metadata: Read-only* GitHub විසින්ම එකතු කරයි. වෙන කිසිවක්
   එකතු නොකරන්න.
8. **Generate token** click කර, එය copy කරන්න. එය `github_pat_` වලින් පටන් ගනී. GitHub එය පෙන්වන්නේ එක වරක් පමණි. එය password
   manager එකක තබා ගන්න.

Script එක `GitHub token (not shown):` කියා අසන විට පමණක් token එක paste කරන්න. Type කරන විට එය නොපෙනේ. Platform එක තම updates
සඳහා එය server එකේ තබා ගනී. එය කල් ඉකුත් වූ විට, මේ විදියටම අලුත් එකක් සාදන්න.

</details>

## ආරක්ෂාව

- Token එක හෝ key එක log එකක, command line එකක හෝ address එකක කිසිවිටෙක ලියන්නේ නැත.
- ඔබ token එක type කරන විට එය කිසිවිටෙක පෙන්වන්නේ නැත.
- Save කළ output එකක key එක කිසිවිටෙක නැත. Key එක යන්නේ terminal එකට පමණි.
- Script එක තමන්ගේ token පිටපත ඉතිරි කරන්නේ නැත. එය memory එකේ (`/run`) ඇත, කියවිය හැක්කේ root ට පමණි, පසුව එය මකා දමයි.
- ඔබෙන් නොඅසා platform එක කිසිවිටෙක update කරන්නේ නැත.
- සම්පූර්ණයෙන් download නොවූ script එකක් කිසිවිටෙක run වන්නේ නැත.

Token එකක්, key එකක් හෝ passphrase එකක් command line එකේ කිසිවිටෙක ලියන්න එපා. අවශ්‍ය දේ script එක අසයි.

Run කිරීමට පෙර script එක කියවීමට, එය download කර, විවෘත කර බලා, පසුව පටන් ගන්න:

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh -o connect.sh
less connect.sh
sudo bash connect.sh
```

`less` එකෙන් පිටවීමට `q` ඔබන්න. [connect.sh](connect.sh) මෙහි GitHub එකේම කියවන්නත් පුළුවන්.

## ප්‍රශ්න සහ පිළිතුරු

මේ ඕනෑම පණිවිඩයකට පසු එම command එකම නැවත run කිරීම ආරක්ෂිතයි.

<details>
<summary><code>There is no terminal to ask questions and to show the key.</code></summary>

සාමාන්‍ය window එකක SSH වලින් sign in වී, command එක එහි run කරන්න. Remote command එකකට `ssh -t` භාවිත කරන්න.
Terminal එකක් නැතිව ක්‍රියා කරන්නේ `--check` සහ `--help` පමණි.

</details>

<details>
<summary><code>This needs administrator rights.</code></summary>

[ඉක්මන් ආරම්භය](#start) කොටසේ command එකේ මෙන්, `bash` ට පෙර `sudo` යොදන්න.

</details>

<details>
<summary><code>This server runs debian 12. Only Ubuntu 22.04 and 24.04 are supported. Nothing was changed.</code></summary>

පණිවිඩයේ ඇත්තේ ඔබේ server එකේ system එකේ නමයි. Ubuntu 22.04 හෝ 24.04 ඇති server එකක් භාවිත කරන්න. හිස් server එකක් provider ගේ
panel එකෙන් නැවත සෑදිය හැක.

</details>

<details>
<summary><code>stream-connect is already running in another window.</code></summary>

එම window එකේ වැඩේ අවසන් කරන්න, හෝ එහි Ctrl+C ඔබන්න. පසුව command එක නැවත run කරන්න.

</details>

<details>
<summary><code>The streaming platform is not installed on this server. Nothing was changed.</code></summary>

හිස් server එකක නම්, command එක නැවත run කර 1 (Install and connect) තෝරන්න.

</details>

<details>
<summary><code>The platform's setup did not finish. Its own message is above.</code></summary>

ඊට ඉහළින් ඇති පණිවිඩයේ කියන දේ කරන්න. පසුව එම command එකම නැවත run කර 1 තෝරන්න. නැවතුණු තැන සිට ඉදිරියට යයි.

</details>

<details>
<summary><code>GitHub does not accept this token: it is wrong, expired or deleted.</code></summary>

අලුත් [read-only token](#token) එකක් සාදන්න.

</details>

<details>
<summary><code>The token may not read the repository OWNER/NAME.</code></summary>

හරියටම මේ repository එකට, *Contents: Read-only* සමග token එකක් සාදන්න. [Read-only GitHub token එක](#token) බලන්න.

</details>

<details>
<summary><code>GitHub cannot be reached from this server.</code></summary>

Server එකේ internet සම්බන්ධතාව බලන්න. පසුව එම command එකම නැවත run කරන්න.

</details>

<details>
<summary><code>A service that the connection needs is not running. No key was made.</code></summary>

එය කුමන service එකද, එය පටන් ගන්නා command එක කුමක්ද යන්න screen එකේ පෙන්වයි. එම command එක run කර, විනාඩියක් සිට, මෙය නැවත run
කරන්න.

</details>

<details>
<summary><code>This server has no domain name yet, so the portal cannot reach it. No key was made.</code></summary>

Screen එකේ ඇති command එකෙන් server එකට domain name එකක් දෙන්න. පසුව මෙය නැවත run කරන්න.

</details>

<details>
<summary><code>https://stream.example.com does not answer. No key was made.</code></summary>

DNS record එක මේ server එකට යොමු වී ඇත්ද, provider ළඟ TCP 80 සහ 443 විවෘතද යන්න බලන්න. අලුත් certificate එකකට විනාඩි කිහිපයක් ගත
විය හැක. පසුව මෙය නැවත run කරන්න.

</details>

<details>
<summary><code>https://stream.example.com answers inside this server, but not at its public address.</code></summary>

සියල්ල හරි වුවත් සමහර providers මේ පරීක්ෂාව අවහිර කරයි. Address එක ඔබේ browser එකේ විවෘත වේ නම්, `Make the key anyway? [y/N]` ට `y`
type කරන්න. නැත්නම් DNS record එක හෝ provider ගේ firewall එක (TCP 80 සහ 443) වැරදියි.

</details>

<details>
<summary><code>https://stream.example.com has only a test certificate, which the portal does not accept. No key was made.</code></summary>

Screen එකේ ඇති command එකෙන් ඇත්ත certificate එකක් ගන්න. පසුව මෙය නැවත run කරන්න.

</details>

<details>
<summary><code>This platform version is too old for the new key</code></summary>

Platform එක update කර අලුත් key එක සෑදීමට 1 තෝරන්න. Platform එකේ updater එක මුලින්ම backup එකක් සාදයි. යමක් වැරදුණොත් ඉබේම පරණ
තත්ත්වයට යයි. එය අවසන් වන තෙක් Ctrl+C ක්‍රියා නොකරයි.

Screen එකේ 2 ත් ඇත්නම්, පරණ version එක තබා ගත හැක. එවිට script එක පරණ pair code එකක් (`ZS-XXXX-XXXX-XXXX`) සහ server address එක
පෙන්වයි. ඒ දෙකම portal එකේ එම තැනම paste කරන්න. Pair code එකත් ක්‍රියා කරන්නේ එක වරක් පමණි, විනාඩි 30ක් ඇතුළත.

</details>

<details>
<summary><code>The connection key has expired. It was not used and does not work any more.</code></summary>

අලුත් එකක් සෑදීමට Enter ඔබන්න.

</details>

<details>
<summary><code>The connection key was cancelled: a newer one was made on this server.</code></summary>

අලුත්ම key එක භාවිත කරන්න. එය ඔබ ළඟ නැත්නම්, තවත් එකක් සෑදීමට Enter ඔබන්න.

</details>

<details>
<summary><code>Something unexpected went wrong (line 123).</code></summary>

අංකය වෙනස් විය හැක. එම command එකම නැවත run කරන්න. එය ආරක්ෂිතයි. නැවත එතැනම නැවතුණොත්, 4 (Check) තෝරා ✗ ඇති පේළි බලන්න.

</details>

## අලුත් server එකකට මාරු වීම

> [!WARNING]
> Settings backup එක සාදා, අලුත් server එක සම්බන්ධ වන තෙක් පරණ server එක මකන්න එපා.

1. **පරණ** server එකේ command එක run කර **4) Check** තෝරන්න. `Settings backup:` පේළිය බලන්න.
2. එහි `off` කියා ඇත්නම්, එම පේළියේ ඇති command එකෙන් backup එක on කරන්න. මේ version එකේ එය නැතැයි කියනවා නම්, මුලින්ම platform එක
   update කරන්න.
3. `Settings backup: last made` සහ අලුත් දිනයක් පෙන්වන තෙක් නැවත **Check** run කරන්න. Backup එකේ passphrase එක පරණ server එකේ නොව,
   වෙනත් ආරක්ෂිත තැනක තබා ගන්න.
4. ඔබේ domain එකේ DNS record එක **අලුත්** server එකට යොමු කරන්න.
5. අලුත් server එකේ command එක run කර **1) Install and connect** තෝරන්න. Platform එකේ setup එක තමන්ගේ ප්‍රශ්න අසයි.
6. අලුත් key එක **Admin portal > Streaming servers > Connect a server** තුළ paste කරන්න.
7. අලුත් server එකේ **Check** run කරන්න. `Portal connected: yes` කියා පෙන්වා, ඔබේ settings ද එහි ඇත්නම්, පරණ server එක මකන්න පුළුවන්.

## Developers සඳහා

Checks වලට Linux හෝ WSL අවශ්‍යයි. Tests භාවිත කරන්නේ බොරු commands ය: root, network හෝ ඇත්ත server එකක් අවශ්‍ය නැත.

```bash
for file in connect.sh tests/*.sh tests/fakes/*.sh tests/fakes/bin/*; do bash -n "$file"; done
shellcheck connect.sh tests/*.sh tests/fakes/*.sh tests/fakes/bin/*
bash tests/public-safety.sh
python3 tests/run.py
```

```text
stream-connect/
├── connect.sh                   script එක
├── README.md                    මේ පිටුව ඉංග්‍රීසියෙන්
├── README.si.md                 මේ පිටුව
├── LICENSE
├── assets/                      පින්තූර, light සහ dark
├── tests/
│   ├── run.py                   tests
│   ├── public-safety.sh         රහස් සහ private නම් සොයයි
│   └── fakes/                   බොරු commands සහ බොරු platform එකක්
└── .github/workflows/check.yml  Ubuntu 22.04 සහ 24.04 මත සියලු checks run කරයි
```

- Publish කිරීමට පෙර `PLATFORM_DIR=/path/to/the/platform bash tests/public-safety.sh` run කරන්න. එය private platform එකෙන් copy වූ
  පේළිත් සොයයි.
- Client සහ brand නම්, පේළියකට එක බැගින්, `tests/private-words.txt` තුළ (git මේ file එක ගණන් නොගනී) සහ
  `STREAM_CONNECT_PRIVATE_WORDS` නම් GitHub Actions secret එකේ ලියන්න. මේ list එක නැතිව check එකට ඒ නම් හඳුනාගත නොහැක.
- පින්තූර වල සම්මත XML නමේ එක තිතක් `&#46;` ලෙස ලියා ඇත. Safety check එක නොදන්නා සියලු web addresses ප්‍රතික්ෂේප කරන නිසාය.

## License

[MIT](LICENSE), Nimesh Piyathissa.
