<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/banner-dark.svg">
    <img src="assets/banner-light.svg" alt="stream-connect. One command. One key. Connected. A drawing of a server joined to a portal by a glowing line, with a key in the middle.">
  </picture>
</p>

<p align="center">
  Run one command on your streaming server, get one key, and paste it in your admin portal to connect the two.
</p>

<p align="center">
  <a href="https://github.com/NimeshPiyathissa/stream-connect/actions/workflows/check.yml"><img src="https://github.com/NimeshPiyathissa/stream-connect/actions/workflows/check.yml/badge.svg?branch=main" alt="Status of the checks on GitHub Actions"></a>
  <a href="#before-you-start"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/badge-ubuntu-dark.svg"><img src="assets/badge-ubuntu-light.svg" alt="Ubuntu 22.04 and 24.04"></picture></a>
  <a href="connect.sh"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/badge-bash-dark.svg"><img src="assets/badge-bash-light.svg" alt="Shell: Bash"></picture></a>
  <a href="LICENSE"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/badge-license-dark.svg"><img src="assets/badge-license-light.svg" alt="License: MIT"></picture></a>
</p>

<p align="center"><b>English</b> | <a href="README.si.md">සිංහල</a></p>

## Quick start

Sign in to the server with SSH and run:

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash
```

1. **Run** the command and type a number from the menu: `1` for an empty server, `2` if the platform is already installed.
2. **Copy** the key. It is the whole line that starts with `ZSC1.`
3. **Paste** it in **Admin portal > Streaming servers > Connect a server**.

The server window then shows **Connected** by itself:

<p align="center">
  <picture>
    <source media="(max-width: 1011px) and (prefers-color-scheme: dark)" srcset="assets/connected-phone-dark.svg">
    <source media="(max-width: 1011px)" srcset="assets/connected-phone-light.svg">
    <source media="(prefers-color-scheme: dark)" srcset="assets/connected-dark.svg">
    <img src="assets/connected-light.svg" alt="Terminal window. A box with the title CONNECTION KEY - copy the whole line, an example key that is not real, the time left, and where to paste it. Below the box: Connected. The portal has used the connection key.">
  </picture>
</p>

> [!NOTE]
> The streaming platform itself is private and is not in this project. To install it you need a
> [read-only GitHub token](#the-read-only-github-token).

## How it works

```mermaid
flowchart LR
  S["Server"] -->|makes| K["One-time key"]
  K -->|you paste it| P["Admin portal"]
  classDef box fill:#0c1730,stroke:#4590ff,stroke-width:2px,color:#eef3ff
  class S,K,P box
```

The script checks the server's main services, its domain name and HTTPS, then asks the platform to make a key.
You paste the key in the portal, and the portal uses it once to connect to the server.
The script waits for that moment and tells you when it has happened.

## The menu

<p align="center">
  <picture>
    <source media="(max-width: 1011px) and (prefers-color-scheme: dark)" srcset="assets/menu-phone-dark.svg">
    <source media="(max-width: 1011px)" srcset="assets/menu-phone-light.svg">
    <source media="(prefers-color-scheme: dark)" srcset="assets/menu-dark.svg">
    <img src="assets/menu-light.svg" alt="Terminal window with the Stream Connect menu: 1 Install and connect, 2 Connect only, 3 New key, 4 Check, 5 Help, 0 Exit. Below it: Your choice.">
  </picture>
</p>

| Choice | When to use it | Option |
|---|---|---|
| **1) Install and connect** | The server is empty. The platform's setup takes about 15 to 25 minutes. If it stops, choose 1 again: it continues where it stopped. | `--install` |
| **2) Connect only** | The platform is already installed. | `--connect` |
| **3) New key** | The last key expired or was lost. | `--new-key` |
| **4) Check** | You want to see what works. It changes nothing. | `--check` |
| **5) Help** | You want to see all options. | `--help` |

To skip the menu, add `-s --` and an option at the end of the command:

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash -s -- --check
```

> [!TIP]
> **Check** shows the version, the services, HTTPS, the portal connection, the last webhook and the settings backup.
> Run it first when something looks wrong.

<details>
<summary>More options</summary>

- `--repo OWNER/NAME` is the platform's repository.
- `--branch NAME` is its branch. Without this option it is `main`.
- `--install -- ...` gives everything after the second `--` to the platform's own setup, for example
  `--install -- --domain stream.example.com --new`.

</details>

## The key

- **It works once.** After the portal has used it, nobody can use it again.
- **It lasts 30 minutes.** The platform sets this time. `Time left:` on the screen always shows how much is left.
- **If it expires,** it does not work any more. The script asks `Make a new one now? [Y/n]`. Press Enter to say yes.
- **If you make a newer key,** the older unused key is cancelled.
- **If the portal says that the key is locked** after wrong tries, make a new one. The server window cannot see the lock and
  keeps waiting: press Ctrl+C, run the command again and choose 3.
- **If the portal does not accept a new key,** check that the DNS record points to this server and not to an older one.

You can press Ctrl+C while the script waits. The key stays valid until its time is over.

## Before you start

| You need | Notes |
|---|---|
| A server | Ubuntu 22.04 or 24.04. For a new installation: an empty server with 2 or more CPU cores and 4 GB of memory or more. |
| Open ports | TCP 80 and 443 in your provider's firewall, and TCP 22 for SSH. |
| A domain name | For example `stream.example.com`, with a DNS record that points to the server. |
| A GitHub token | Only to install the platform, or to update it when no working token is saved on the server. |
| A settings passphrase | Only for a new installation. The platform's setup asks for it. Use 12 characters or more and keep it safe. |

### The read-only GitHub token

<details>
<summary>How to make it, step by step</summary>

Sign in to GitHub with the account that owns the private platform repository.

1. Click your picture at the top right, then **Settings**.
2. Click **Developer settings** at the bottom of the left side.
3. Click **Personal access tokens**, then **Fine-grained tokens**, then **Generate new token**.
4. **Token name**: for example `streaming server`. **Expiration**: for example 90 days.
5. **Resource owner**: the owner of the platform repository.
6. **Repository access**: choose **Only select repositories**, and select only the platform repository.
7. **Permissions**: add **Contents** and set it to **Read-only**. GitHub adds *Metadata: Read-only* itself. Add nothing else.
8. Click **Generate token** and copy it. It starts with `github_pat_`. GitHub shows it only once, so keep it in a password
   manager.

Paste the token only when the script asks `GitHub token (not shown):`. You will not see it while you type. The platform keeps
it on the server for its updates. When it expires, make a new one in the same way.

</details>

## Safety

- It never writes the token or the key to a log, a command line or an address.
- It never shows the token while you type it.
- It never puts the key in saved output. The key goes to the terminal only.
- It never leaves its own copy of the token behind. That copy is in memory (`/run`), only root can read it, and it is deleted.
- It never updates the platform without asking you.
- It never runs an incomplete download.

Never put a token, key or passphrase on the command line. The script asks for what it needs.

To read the script before you run it, download it, open it, and then start it:

```bash
curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh -o connect.sh
less connect.sh
sudo bash connect.sh
```

Press `q` to leave `less`. You can also read [connect.sh](connect.sh) here on GitHub.

## Problems and answers

It is safe to run the same command again after any of these messages.

<details>
<summary><code>There is no terminal to ask questions and to show the key.</code></summary>

Sign in with SSH in a normal window and run the command there. For a remote command use `ssh -t`.
Only `--check` and `--help` work without a terminal.

</details>

<details>
<summary><code>This needs administrator rights.</code></summary>

Put `sudo` before `bash`, as in the [Quick start](#quick-start) command.

</details>

<details>
<summary><code>This server runs debian 12. Only Ubuntu 22.04 and 24.04 are supported. Nothing was changed.</code></summary>

The message names the system that your server has. Use a server with Ubuntu 22.04 or 24.04. Your provider's panel can rebuild an
empty one.

</details>

<details>
<summary><code>stream-connect is already running in another window.</code></summary>

Finish it there, or press Ctrl+C there. Then run the command again.

</details>

<details>
<summary><code>The streaming platform is not installed on this server. Nothing was changed.</code></summary>

On an empty server, run the command again and choose 1 (Install and connect).

</details>

<details>
<summary><code>The platform's setup did not finish. Its own message is above.</code></summary>

Do what the message above it says. Then run the same command again and choose 1. It continues where it stopped.

</details>

<details>
<summary><code>GitHub does not accept this token: it is wrong, expired or deleted.</code></summary>

Make a new [read-only token](#the-read-only-github-token).

</details>

<details>
<summary><code>The token may not read the repository OWNER/NAME.</code></summary>

Make a token for exactly this repository with *Contents: Read-only*. See
[The read-only GitHub token](#the-read-only-github-token).

</details>

<details>
<summary><code>GitHub cannot be reached from this server.</code></summary>

Check the server's internet connection. Then run the same command again.

</details>

<details>
<summary><code>A service that the connection needs is not running. No key was made.</code></summary>

The screen shows which service it is, and the command that starts it. Run that command, wait a minute, then run this again.

</details>

<details>
<summary><code>This server has no domain name yet, so the portal cannot reach it. No key was made.</code></summary>

Give the server a domain name with the command on the screen. Then run this again.

</details>

<details>
<summary><code>https://stream.example.com does not answer. No key was made.</code></summary>

Check that the DNS record points to this server, and that TCP 80 and 443 are open at your provider. A new certificate can take a
few minutes. Then run this again.

</details>

<details>
<summary><code>https://stream.example.com answers inside this server, but not at its public address.</code></summary>

Some providers block this test although everything is fine. If the address opens in your browser, answer `y` to
`Make the key anyway? [y/N]`. Otherwise the DNS record or the provider's firewall (TCP 80 and 443) is wrong.

</details>

<details>
<summary><code>https://stream.example.com has only a test certificate, which the portal does not accept. No key was made.</code></summary>

Get a real certificate with the command on the screen. Then run this again.

</details>

<details>
<summary><code>This platform version is too old for the new key</code></summary>

Choose 1 to update the platform and then make the new key. The platform's updater makes a backup first and goes back by itself if
something fails. Ctrl+C is switched off until it has finished.

If the screen also offers 2, you can keep the old version. The script then shows an older pair code (`ZS-XXXX-XXXX-XXXX`) and the
server address. Paste both at the same place in the portal. The pair code also works once, for 30 minutes.

</details>

<details>
<summary><code>The connection key has expired. It was not used and does not work any more.</code></summary>

Press Enter to make a new one.

</details>

<details>
<summary><code>The connection key was cancelled: a newer one was made on this server.</code></summary>

Use the newer key. If you do not have it, press Enter to make another one.

</details>

<details>
<summary><code>Something unexpected went wrong (line 123).</code></summary>

The number can be different. Run the same command again; that is safe. If it stops at the same place again, choose 4 (Check) and
look at the lines with ✗.

</details>

## Moving to a new server

> [!WARNING]
> Do not delete the old server before its settings backup is made and the new server is connected.

1. On the **old** server, run the command and choose **4) Check**. Look at the line `Settings backup:`.
2. If it says `off`, switch the backup on with the command on that line. If it says that this version has none, update the
   platform first.
3. Run **Check** again until it says `Settings backup: last made` with a new date. Keep the passphrase of the backup in a safe
   place that is not on the old server.
4. Point the DNS record of your domain to the **new** server.
5. On the new server, run the command and choose **1) Install and connect**. The platform's setup asks its own questions.
6. Paste the new key in **Admin portal > Streaming servers > Connect a server**.
7. Run **Check** on the new server. When it says `Portal connected: yes` and your settings are there, you can delete the old
   server.

## For developers

The checks need Linux or WSL. The tests use fake commands: no root, no network and no real server.

```bash
for file in connect.sh tests/*.sh tests/fakes/*.sh tests/fakes/bin/*; do bash -n "$file"; done
shellcheck connect.sh tests/*.sh tests/fakes/*.sh tests/fakes/bin/*
bash tests/public-safety.sh
python3 tests/run.py
```

```text
stream-connect/
├── connect.sh                   the script
├── README.md                    this page
├── README.si.md                 this page in Sinhala
├── LICENSE
├── assets/                      pictures, each for light and dark
├── tests/
│   ├── run.py                   the tests
│   ├── public-safety.sh         looks for secrets and private names
│   └── fakes/                   fake commands and a fake platform
└── .github/workflows/check.yml  runs all checks on Ubuntu 22.04 and 24.04
```

- Before you publish, run `PLATFORM_DIR=/path/to/the/platform bash tests/public-safety.sh`. It also looks for lines copied from
  the private platform.
- Put client and brand names, one per line, in `tests/private-words.txt` (git ignores this file) and in the GitHub Actions secret
  `STREAM_CONNECT_PRIVATE_WORDS`. Without this list the check cannot know them.
- The pictures write one dot in their standard XML name as `&#46;`, because the safety check refuses every web address that it does
  not know.

## License

[MIT](LICENSE), Nimesh Piyathissa.
