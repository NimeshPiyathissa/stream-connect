# stream-connect

Connects a streaming server to your admin portal. You run one command on the server, you get one key, and you paste that
key in the portal.

[සිංහල උපදෙස් පහතින්](#sinhala)

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash
```

## What it does

- On an empty server it installs the streaming platform with the platform's own setup, then makes the key.
- On a server that already has the platform it checks that everything runs, then makes the key.
- It shows the key and waits. When the portal has used the key, it says **Connected** by itself.

The streaming platform is private. This project does not contain it. You need a read-only GitHub token to install it.

## Before you start

| You need | Notes |
|---|---|
| A server | Ubuntu **22.04** or **24.04**. For a new installation: empty, 2 or more CPU cores, 4 GB memory or more. |
| Open ports | TCP 22, 80 and 443 in your provider's firewall |
| A domain name | For example `stream.example.com`. You need access to its DNS settings. |
| A GitHub token | Only to install or update the platform. [How to make it](#how-to-make-the-read-only-github-token). |
| A settings passphrase | Only for a new installation. The platform's setup asks for it. Use 12 characters or more and keep it safe. |

## The menu

Sign in to the server with SSH, paste the command, and type a number.

| Item | When to use it | Without the menu |
|---|---|---|
| **1) Install and connect** | The server is empty. It asks for the GitHub token, starts the platform's setup, then makes the key. If it stops, choose 1 again: it continues. | `--install` |
| **2) Connect only** | The platform is already installed. It shows the version, checks the services and HTTPS, then makes the key. | `--connect` |
| **3) New key** | The last key expired or was lost. | `--new-key` |
| **4) Check** | You want to see what works: services, HTTPS, portal, last webhook, version, settings backup. It changes nothing and shows no secrets. | `--check` |
| **5) Help** | Shows all options. | `--help` |

To use an option, add `-s --` and the option at the end:

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash -s -- --check
```

Other options:

- `--repo OWNER/NAME` and `--branch NAME` choose where the platform comes from.
- After `--install`, everything that follows `--` goes to the platform's setup, for example
  `--install -- --domain stream.example.com --new`.

## Paste the key

1. Copy the whole line that starts with `ZSC1.`
2. Open **Admin portal > Streaming servers > Connect a server** and paste it.
3. Look at the server window. It shows **Connected**.

The key works **once** and for **30 minutes**. A new key cancels the older one that was not used.

**Older platform versions** cannot make this key. The script then gives you a choice: update the platform, or show the older
pair code (`ZS-XXXX-XXXX-XXXX`) with the server address. Paste both at the same place in the portal.

## How to make the read-only GitHub token

You must be signed in to GitHub with the account that owns the private platform repository.

1. Open github.com. Click your picture at the top right, then **Settings**.
2. Click **Developer settings** at the bottom of the left side.
3. Click **Personal access tokens**, then **Fine-grained tokens**, then **Generate new token**.
4. **Token name**: for example `streaming server`. **Expiration**: for example 90 days.
5. **Resource owner**: the owner of the platform repository.
6. **Repository access**: choose **Only select repositories**, and select only the platform repository.
7. **Permissions**: add **Contents** and set it to **Read-only**. GitHub adds *Metadata: Read-only* itself. Add nothing else.
8. Click **Generate token** and copy it. GitHub shows it only once. Keep it in a password manager.

Type or paste the token only when the script asks for it. You will not see it while you type. The platform's setup keeps it
on the server for updates, in a file that only root can read. When the token expires, make a new one in the same way.

## Problems and answers

| Message | What to do |
|---|---|
| There is no terminal | Run the command in a normal SSH window. For a remote command use `ssh -t`. |
| Only Ubuntu 22.04 and 24.04 are supported | Rebuild the empty server with one of these versions in your provider's panel. |
| GitHub does not accept this token | It is wrong, expired or deleted. Make a new one. |
| The token may not read the repository | Make the token for exactly the platform repository, with *Contents: Read-only*. |
| The platform's setup did not finish | Read its message, do what it says, run the command again and choose 1. |
| Service ... is not running | Run the command that is shown next to it, wait a minute, and try again. |
| ... does not answer | The DNS record must point to this server, and TCP 80 and 443 must be open. A new certificate can take a few minutes. |
| ... answers inside this server, but not at its public address | Some providers block this test. If the address opens in your browser, answer `y`. |
| The key has expired | Press Enter to make a new one. |
| The portal says that the key is locked | After 5 wrong tries a key is locked. This window cannot see that. Press Ctrl+C and choose 3. |
| The portal does not accept the key, but it is new | Check that the DNS record points to this server and not to an older one. |
| already running in another window | Finish it there, or press Ctrl+C there. |

You can press **Ctrl+C** at any time, and you can run the command again at any time. While the platform is being updated,
Ctrl+C is switched off, because a half-finished update would be worse than waiting.

## Safety

- The token is typed hidden. The token and the key are never written to a log, a command line, an address or the shell history.
- The token is handed to the platform's setup in a file in memory (`/run`) that only root can read. It is deleted afterwards.
- The key is shown on the terminal only. It is not in the output if you save the output to a file.
- An incomplete download of the script runs nothing.
- You can read the script before you run it: [connect.sh](connect.sh).

## For developers

```bash
bash -n connect.sh
shellcheck connect.sh tests/*.sh tests/fakes/*.sh tests/fakes/bin/*
bash tests/public-safety.sh
python3 tests/run.py
```

The tests need Linux or WSL. They use fake commands: no root, no network and no real server. Before you publish, run
`PLATFORM_DIR=/path/to/the/platform bash tests/public-safety.sh`: it also looks for lines copied from the private platform.
Put your client and brand names, one per line, in `tests/private-words.txt` (git ignores this file) and in the GitHub Actions
secret `STREAM_CONNECT_PRIVATE_WORDS`. Without this list the check cannot know them.

License: [MIT](LICENSE)

---

<a id="sinhala"></a>

# සිංහල

මෙයින් ඔබේ streaming server එක admin portal එකට සම්බන්ධ කරයි. Server එකේ එක command එකක් run කරන්න. ඔබට එක key එකක්
ලැබේ. එය portal එකේ paste කරන්න.

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash
```

## මෙයින් කරන දේ

- හිස් server එකක: platform එකේම setup එකෙන් streaming platform එක install කර, key එක සාදයි.
- Platform එක දැනටමත් ඇති server එකක: සියල්ල ක්‍රියා කරනවාදැයි බලා, key එක සාදයි.
- Key එක පෙන්වා බලා සිටී. Portal එක key එක භාවිත කළ විට **Connected** කියා ඉබේම පෙන්වයි.

Streaming platform එක private එකකි. එය මෙහි නැත. එය install කිරීමට read-only GitHub token එකක් අවශ්‍යයි.

## පටන් ගැනීමට පෙර

| අවශ්‍ය දේ | විස්තර |
|---|---|
| Server එකක් | Ubuntu **22.04** හෝ **24.04**. අලුත් install එකකට: හිස් server එකක්, CPU core 2ක් හෝ වැඩි, memory 4 GB හෝ වැඩි. |
| විවෘත ports | Provider ගේ firewall එකේ TCP 22, 80 සහ 443 |
| නමක් | උදාහරණයක් ලෙස `stream.example.com`. එහි DNS record එක වෙනස් කිරීමට ඔබට හැකි විය යුතුයි. |
| GitHub token එකක් | Platform එක install හෝ update කිරීමට පමණි. [සාදන හැටි](#token-sinhala). |
| Settings passphrase එකක් | අලුත් install එකකට පමණි. Platform එකේ setup එක එය අසයි. අකුරු 12ක් හෝ වැඩි එකක් යොදා, ආරක්ෂිතව තබා ගන්න. |

## Menu එක

SSH වලින් server එකට sign in වී, command එක paste කර, අංකයක් type කරන්න.

| අංකය | භාවිත කරන්නේ කවදාද | Menu එක නැතිව |
|---|---|---|
| **1) Install and connect** | Server එක හිස් නම්. GitHub token එක අසා, platform එකේ setup එක පටන් ගෙන, පසුව key එක සාදයි. අතරමග නැවතුණොත් නැවත 1 තෝරන්න: එතැන් සිට ඉදිරියට යයි. | `--install` |
| **2) Connect only** | Platform එක දැනටමත් install කර ඇත්නම්. Version එක පෙන්වා, services සහ HTTPS බලා, key එක සාදයි. | `--connect` |
| **3) New key** | කලින් key එක කල් ඉකුත් වී හෝ නැති වී ඇත්නම්. | `--new-key` |
| **4) Check** | ක්‍රියා කරන දේ බැලීමට: services, HTTPS, portal, අන්තිම webhook, version, settings backup. කිසිවක් වෙනස් නොකරයි. රහස් නොපෙන්වයි. | `--check` |
| **5) Help** | සියලු options පෙන්වයි. | `--help` |

Option එකක් භාවිත කිරීමට, අගට `-s --` සහ option එක එකතු කරන්න:

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash -s -- --check
```

## Key එක paste කිරීම

1. `ZSC1.` වලින් පටන් ගන්නා පේළිය සම්පූර්ණයෙන්ම copy කරන්න.
2. **Admin portal > Streaming servers > Connect a server** විවෘත කර එය paste කරන්න.
3. Server window එක බලන්න. එහි **Connected** කියා පෙන්වයි.

Key එක ක්‍රියා කරන්නේ **එක වරක්** පමණි, **විනාඩි 30ක්** ඇතුළත. අලුත් key එකක් සෑදූ විට, භාවිත නොකළ පරණ key එක අවලංගු වේ.

**Platform එකේ පරණ version වලට** මේ key එක සෑදිය නොහැක. එවිට script එක තේරීම් දෙකක් දෙයි: platform එක update කිරීම, හෝ
පරණ pair code එක (`ZS-XXXX-XXXX-XXXX`) server address එක සමග පෙන්වීම. ඒ දෙකම portal එකේ එම තැනම paste කරන්න.

<a id="token-sinhala"></a>

## Read-only GitHub token එක සාදන හැටි

Private platform repository එක අයිති GitHub account එකෙන් sign in වී සිටිය යුතුයි.

1. github.com විවෘත කරන්න. දකුණු පස ඉහළ ඇති ඔබේ පින්තූරය click කර, **Settings** click කරන්න.
2. වම් පස පහළම ඇති **Developer settings** click කරන්න.
3. **Personal access tokens**, පසුව **Fine-grained tokens**, පසුව **Generate new token** click කරන්න.
4. **Token name**: උදාහරණයක් ලෙස `streaming server`. **Expiration**: උදාහරණයක් ලෙස දින 90.
5. **Resource owner**: platform repository එකේ අයිතිකරු.
6. **Repository access**: **Only select repositories** තෝරා, platform repository එක පමණක් තෝරන්න.
7. **Permissions**: **Contents** එකතු කර, එය **Read-only** කරන්න. *Metadata: Read-only* GitHub විසින්ම එකතු කරයි. වෙන කිසිවක්
   එකතු නොකරන්න.
8. **Generate token** click කර, එය copy කරන්න. GitHub එය පෙන්වන්නේ එක වරක් පමණි. Password manager එකක තබා ගන්න.

Script එක අසන විට පමණක් token එක paste කරන්න. Type කරන විට එය නොපෙනේ. Updates සඳහා platform එකේ setup එක එය server එකේ
තබා ගනී. එම file එක කියවිය හැක්කේ root ට පමණි. Token එක කල් ඉකුත් වූ විට, මේ විදියටම අලුත් එකක් සාදන්න.

## ප්‍රශ්න සහ පිළිතුරු

| පණිවිඩය | කළ යුතු දේ |
|---|---|
| There is no terminal | සාමාන්‍ය SSH window එකක command එක run කරන්න. Remote command එකකට `ssh -t` භාවිත කරන්න. |
| Only Ubuntu 22.04 and 24.04 are supported | Provider ගේ panel එකෙන්, හිස් server එක මේ version එකකින් නැවත සාදන්න. |
| GitHub does not accept this token | Token එක වැරදියි, කල් ඉකුත් වී ඇත, හෝ මකා ඇත. අලුත් එකක් සාදන්න. |
| The token may not read the repository | Platform repository එකටම, *Contents: Read-only* සමග token එකක් සාදන්න. |
| The platform's setup did not finish | එහි පණිවිඩය කියවා, එහි කියන දේ කර, command එක නැවත run කර 1 තෝරන්න. |
| Service ... is not running | ළඟ පෙන්වන command එක run කර, විනාඩියක් සිට, නැවත උත්සාහ කරන්න. |
| ... does not answer | DNS record එක මේ server එකට යොමු විය යුතුයි. TCP 80 සහ 443 විවෘත විය යුතුයි. අලුත් certificate එකකට විනාඩි කිහිපයක් ගත විය හැක. |
| ... answers inside this server, but not at its public address | සමහර providers මේ පරීක්ෂාව අවහිර කරයි. Address එක ඔබේ browser එකේ විවෘත වේ නම් `y` type කරන්න. |
| The key has expired | අලුත් එකක් සෑදීමට Enter ඔබන්න. |
| Key එක lock වී ඇතැයි portal එක කියයි | වැරදි උත්සාහ 5කට පසු key එකක් lock වේ. එය මේ window එකේ නොපෙනේ. Ctrl+C ඔබා 3 තෝරන්න. |
| Key එක අලුත් වුවත් portal එක එය පිළිගන්නේ නැත | DNS record එක යොමු වන්නේ පරණ server එකකට නොව මේ server එකටදැයි බලන්න. |
| already running in another window | එම window එකේ වැඩේ අවසන් කරන්න, හෝ එහි Ctrl+C ඔබන්න. |

ඕනෑම වෙලාවක **Ctrl+C** ඔබන්න පුළුවන්. ඕනෑම වෙලාවක command එක නැවත run කරන්නත් පුළුවන්. Platform එක update වන අතරතුර
පමණක් Ctrl+C ක්‍රියා නොකරයි, මන්ද අඩක් කළ update එකක් බලා සිටීමට වඩා නරක නිසා.

## ආරක්ෂාව

- Token එක type කරන විට නොපෙනේ. Token එක සහ key එක log එකක, command line එකක, address එකක හෝ shell history එකේ ලියන්නේ නැත.
- Token එක platform එකේ setup එකට දෙන්නේ memory එකේ (`/run`) ඇති, root ට පමණක් කියවිය හැකි file එකකිනි. පසුව එය මකා දමයි.
- Key එක පෙන්වන්නේ terminal එකේ පමණි. Output එක file එකකට save කළත් එහි key එක නැත.
- Script එක සම්පූර්ණයෙන් download නොවුණොත් කිසිවක් run නොවේ.
