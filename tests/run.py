#!/usr/bin/env python3
"""Tests of connect.sh. Linux only; no root, no network, no real server:  python3 tests/run.py

The script runs unchanged, through a pipe, on a real pseudo-terminal. Its PATH holds only the fakes and a short list of
harmless tools, and all paths of the platform are inside a temporary folder.
"""
import atexit
import json
import os
import pathlib
import pty
import re
import secrets
import select
import shutil
import signal
import subprocess
import sys
import tempfile
import termios
import time
import unittest

HERE = pathlib.Path(__file__).resolve().parent
SCRIPT = pathlib.Path(os.environ.get("CONNECT_SH", HERE.parent / "connect.sh")).read_bytes()
FAKES = pathlib.Path(tempfile.mkdtemp(prefix="stream-connect-fakes-"))       # a copy: much faster on WSL
atexit.register(shutil.rmtree, FAKES)
shutil.copytree(HERE / "fakes", FAKES, dirs_exist_ok=True)
for fake in (FAKES / "bin").iterdir():
    fake.chmod(0o755)
TOOLS = ("awk basename bash cat chmod cp date dirname env flock grep head mkdir mktemp python3 rm sed sh sort stat stty "
         "tail timeout touch tr").split()
PASTE_AT = "Admin portal > Streaming servers > Connect a server"
KEY = re.compile(r"^(ZSC1\.[\w-]+\.[0-9a-f]{6})\r?$", re.M)


class Server:
    """A pretend server in a temporary folder."""

    def __init__(self, platform=None, ubuntu="24.04"):
        self.base = pathlib.Path(tempfile.mkdtemp(prefix="stream-connect-test-"))
        self.root, self.state, self.out = self.base / "root", self.base / "state", self.base / "out"
        for folder in (self.root / "etc", self.root / "run", self.state, self.base / "bin", self.out):
            folder.mkdir(parents=True)
        (self.root / "etc/os-release").write_text(f'NAME="Ubuntu"\nVERSION_ID="{ubuntu}"\nID=ubuntu\n')
        self.token = "github_pat_" + secrets.token_hex(20)
        self.set("good-token", self.token)
        self.secrets = [self.token]
        for tool in TOOLS:
            (self.base / "bin" / tool).symlink_to(shutil.which(tool))
        self.env = {
            "PATH": f"{FAKES}/bin:{self.base}/bin", "HOME": str(self.base), "TERM": "xterm", "TMPDIR": str(self.out),
            "SC_STATE": str(self.state), "SC_ROOT": str(self.root), "SC_FAKES": str(FAKES),
            "SC_REAL_SLEEP": shutil.which("sleep"), "STREAM_CONNECT_TEST_ROOT": str(self.root),
        }
        if platform:
            subprocess.run(["bash", str(FAKES / "make-platform.sh"), platform], env=self.env, check=True)

    def set(self, name, value=""):
        (self.state / name).write_text(str(value))

    def read(self, name):
        file = self.state / name
        return file.read_text() if file.exists() else ""

    def rows(self):
        return json.loads(self.read("app.json") or '{"rows": []}')["rows"]

    def portal_uses_key(self):
        data = json.loads(self.read("app.json"))
        data["rows"][-1]["used"] = time.time()
        temporary = self.state / "app.json.new"
        temporary.write_text(json.dumps(data))
        temporary.replace(self.state / "app.json")

    def files(self):
        """Everything the script could have written, except the token that the platform itself keeps."""
        for file in [*self.root.rglob("*"), *self.out.rglob("*")]:
            if file.is_file() and file.name != "github.token":
                yield file


class Window:
    """connect.sh in a terminal window, started as in: curl ... | sudo bash -s -- ARGS"""

    def __init__(self, server, *args, save_output=False, script=SCRIPT):
        self.server, self.seen, self.code, self.at = server, "", None, 0
        read_end, write_end = os.pipe()
        self.pid, self.fd = pty.fork()
        if self.pid == 0:
            os.dup2(read_end, 0)
            os.close(read_end)
            os.close(write_end)
            if save_output:
                os.dup2(1, 9)                                # the window stays open while the output goes to a file
                target = os.open(server.out / "saved-output", os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
                os.dup2(target, 1)
                os.dup2(target, 2)
            os.execve(shutil.which("bash"), ["bash", "-s", "--", *args], server.env)
        os.close(read_end)
        os.write(write_end, script)
        os.close(write_end)

    def _read(self, wait):
        if select.select([self.fd], [], [], wait)[0]:
            try:
                data = os.read(self.fd, 65536)
            except OSError:
                data = b""
            self.seen += data.decode("utf-8", "replace")
            return bool(data)
        return None

    def expect(self, text, seconds=15):
        end = time.time() + seconds
        while (found := self.seen.find(text, self.at)) < 0:
            if time.time() > end or self._read(0.1) is False:
                raise AssertionError(f"never appeared: {text!r}\n--- screen ---\n{self.seen}")
        self.at = found + len(text)
        return self

    def type(self, text):
        os.write(self.fd, text.encode())
        return self

    def answer(self, question, reply):
        return self.expect(question).type(reply + "\n")

    def echo_is_on(self):
        return bool(termios.tcgetattr(self.fd)[3] & termios.ECHO)

    def finish(self, seconds=15):
        end = time.time() + seconds
        while self._read(0.1) is not False:
            if time.time() > end:
                os.kill(self.pid, signal.SIGKILL)
                raise AssertionError(f"did not stop\n--- screen ---\n{self.seen}")
        self.code = os.waitstatus_to_exitcode(os.waitpid(self.pid, 0)[1])
        os.close(self.fd)
        return self


class Tests(unittest.TestCase):
    def server(self, *args, **kwargs):
        server = Server(*args, **kwargs)
        self.addCleanup(shutil.rmtree, server.base)
        self.addCleanup(self.nothing_leaked, server)         # runs first
        return server

    def nothing_leaked(self, server):
        """After every single test: no secret in a file, an output or the process list, and nothing left behind."""
        self.assertEqual(server.read("danger"), "")
        self.assertEqual(server.read("changed"), "")
        hidden = [s.encode() for s in server.secrets + server.read("secrets").split()]
        for file in [*server.files(), server.state / "processes", server.state / "calls"]:
            if file.exists():
                content = file.read_bytes()
                for secret in hidden:
                    self.assertNotIn(secret, content, f"a secret is in {file}")
        self.assertEqual([p.name for p in (server.root / "run").iterdir() if p.is_dir()], [])

    def connected(self, window, server):
        """The last screen: the key alone on its line, then the portal uses it."""
        window.expect("CONNECTION KEY").expect(PASTE_AT).expect("Waiting for the portal... ")
        keys = KEY.findall(window.seen.split("CONNECTION KEY")[-1])
        self.assertEqual(keys, [server.read("secrets").split()[-1]])
        server.portal_uses_key()
        window.expect("Connected.").finish()
        self.assertEqual(window.code, 0)

    # ---------------------------------------------------------------- the menu and the options

    def test_menu_install_and_connect(self):
        server = self.server()
        window = Window(server).answer("Your choice: ", "1")
        window.answer("GitHub token (not shown): ", server.token)
        window.answer("Setup asks: the name", "stream.example.com").expect("is cancelled now")
        self.connected(window, server)
        self.assertNotIn(server.token, window.seen)
        self.assertEqual(server.read("token-file").split(), ["600", "700"])
        self.assertIn("--ref main", server.read("calls"))

    def test_menu_connect_only(self):
        server = self.server("new")
        window = Window(server).answer("Your choice: ", "x").expect("a number from 0 to 5").answer("Your choice: ", "2")
        window.expect("Platform version v9.0.0").expect("Service dashboard is running").expect("https://stream.example.com answers")
        self.connected(window, server)
        self.assertRegex(window.seen, r"Time left: +(30:00|29:5\d) minutes")

    def test_menu_new_key(self):
        server = self.server("new")
        server.set("connected")
        self.connected(Window(server).answer("Your choice: ", "3"), server)

    def test_menu_check(self):
        server = self.server("new")
        window = Window(server).answer("Your choice: ", "4").finish()
        self.assertEqual(window.code, 0)

    def test_menu_help_and_exit(self):
        window = Window(self.server()).answer("Your choice: ", "5").expect("--new-key").finish()
        self.assertEqual(window.code, 0)
        self.assertEqual(Window(self.server()).answer("Your choice: ", "0").finish().code, 0)

    def test_options(self):
        server = self.server("new")
        self.connected(Window(server, "--connect"), server)
        self.connected(Window(server, "--new-key"), server)
        self.assertEqual(Window(server, "--help").expect("--check").finish().code, 0)
        for wrong in (["--what"], ["--check", "--connect"], ["--repo", "https://x"], ["--branch", "a b"], ["--check", "--", "--new"]):
            self.assertEqual(Window(server, *wrong).finish().code, 2, wrong)
        self.assertNotIn("secret-by-mistake", Window(server, "secret-by-mistake").finish().seen)

    def test_install_passes_options_to_setup(self):
        server = self.server()
        window = Window(server, "--branch", "next", "--install", "--", "--domain", "stream.example.com", "--new")
        window.answer("(not shown): ", server.token).answer("Setup asks", "x")
        self.connected(window, server)
        self.assertRegex(server.read("calls"), r"setup\.sh --repo https://github\.com/\S+\.git --ref next --github-token-file \S+ --domain stream\.example\.com --new")

    # ---------------------------------------------------------------- the wrong place

    def without_terminal(self, server, *args):
        return subprocess.run(["bash", "-s", "--", *args], input=SCRIPT, capture_output=True, env=server.env, start_new_session=True, timeout=20)

    def test_no_terminal(self):
        server = self.server("new")
        for args in ([], ["--connect"], ["--install"], ["--new-key"]):
            done = self.without_terminal(server, *args)
            self.assertEqual(done.returncode, 1)
            self.assertIn(b"There is no terminal", done.stderr)
        self.assertEqual(server.rows(), [])
        self.assertEqual(self.without_terminal(server, "--check").returncode, 0)
        self.assertEqual(self.without_terminal(server, "--help").returncode, 0)

    def test_wrong_system(self):
        for version in ("20.04", "26.04"):
            window = Window(self.server(ubuntu=version), "--install").expect("Only Ubuntu 22.04 and 24.04").finish()
            self.assertEqual(window.code, 1)
        server = self.server("new", ubuntu="22.04")
        self.assertEqual(Window(server, "--check").finish().code, 0)

    def test_not_root(self):
        server = self.server("new")
        server.set("uid", 1000)
        self.assertEqual(Window(server, "--check").expect("administrator rights").finish().code, 1)

    # ---------------------------------------------------------------- the platform is not ready

    def test_platform_missing(self):
        for option in ("--connect", "--new-key", "--check"):
            self.assertEqual(Window(self.server(), option).expect("is not installed").finish().code, 1)

    def test_platform_stopped(self):
        server = self.server("new")
        server.set("service.dashboard", "failed")
        window = Window(server, "--connect").expect("systemctl restart dashboard").expect("No key was made").finish()
        self.assertEqual((window.code, server.rows()), (1, []))
        self.assertEqual(Window(server, "--check").expect("Service dashboard is not running").finish().code, 1)

    def test_platform_does_not_answer(self):
        server = self.server("new")
        server.set("app-broken")
        self.assertEqual(Window(server, "--connect").expect("The platform does not answer").finish().code, 1)
        self.assertEqual(Window(server, "--check").finish().code, 1)

    def test_platform_refuses_key(self):
        server = self.server("new")
        server.set("key-error", "The secret store is locked.")
        self.assertEqual(Window(server, "--connect").expect("secret store is locked").expect("did not make").finish().code, 1)

    def test_no_domain(self):
        server = self.server("new")
        conf = server.root / "etc/zoom-stream/install.conf"
        conf.write_text(conf.read_text().replace("stream.example.com", "none"))
        self.assertEqual(Window(server, "--connect").expect("no domain name").expect("set-domain.sh").finish().code, 1)

    def test_https_not_ready(self):
        server = self.server("new")
        server.set("https", "no")
        window = Window(server, "--connect").expect("Trying again").expect("does not answer. No key was made").finish()
        self.assertEqual((window.code, server.rows()), (1, []))
        server.set("https", "soon")
        server.set("https-tries", 0)
        self.connected(Window(server, "--connect"), server)

    def test_https_only_from_inside(self):
        server = self.server("new")
        server.set("https", "local")
        self.assertEqual(Window(server, "--connect").answer("Make the key anyway? [y/N]: ", "").expect("No key was made").finish().code, 1)
        self.connected(Window(server, "--connect").answer("Make the key anyway?", "y"), server)

    def test_https_test_certificate(self):
        server = self.server("new")
        server.set("https", "no")
        conf = server.root / "etc/zoom-stream/install.conf"
        conf.write_text(conf.read_text().replace("LE_STAGING=no", "LE_STAGING=yes"))
        self.assertEqual(Window(server, "--connect").expect("only a test certificate").finish().code, 1)

    # ---------------------------------------------------------------- an old platform

    def test_old_platform_older_pair_code(self):
        server = self.server("old")
        window = Window(server, "--connect").answer("Your choice: ", "2").expect("OLDER PAIR CODE")
        window.expect("https://stream.example.com").expect(server.read("secrets").strip() or "ZS-").expect(PASTE_AT)
        window.expect("Waiting")
        server.portal_uses_key()
        self.assertEqual(window.expect("Connected.").finish().code, 0)

    def test_old_platform_update(self):
        server = self.server("old")
        window = Window(server, "--connect").answer("Your choice: ", "1").expect("Updater asks").type("\x03")
        time.sleep(0.2)                                      # Ctrl+C must not break an update in the middle
        window.type("y\n").expect("Updated to v9.0.0")
        self.connected(window, server)
        self.assertIn("update.sh --ref main", server.read("calls"))

    def test_old_platform_update_private_repository(self):
        server = self.server("old")
        server.set("repository", "private")
        window = Window(server, "--connect").answer("Your choice: ", "1").answer("(not shown): ", server.token)
        window.answer("Updater asks", "y")
        self.connected(window, server)

    def test_old_platform_update_cancelled_or_failed(self):
        server = self.server("old")
        window = Window(server, "--connect").answer("Your choice: ", "1").answer("Updater asks", "n")
        self.assertEqual(window.expect("still cannot make the new key").finish().code, 1)
        server.set("update", "fails")
        window = Window(server, "--connect").answer("Your choice: ", "1").answer("Updater asks", "y")
        self.assertEqual(window.expect("The update did not succeed").finish().code, 1)

    def test_ancient_platform_has_only_the_update(self):
        server = self.server("ancient")
        window = Window(server, "--connect").answer("Your choice: ", "2").expect("one of the numbers").answer("Your choice: ", "0").finish()
        self.assertEqual((window.code, server.rows()), (0, []))
        self.assertEqual(Window(server, "--check").expect("too old").finish().code, 0)

    # ---------------------------------------------------------------- the token

    def test_bad_token(self):
        server = self.server()
        wrong = "github_pat_" + secrets.token_hex(20)
        server.secrets.append(wrong)
        window = Window(server, "--install").answer("(not shown): ", "short").expect("not a GitHub token")
        window.answer("(not shown): ", wrong).expect("does not accept this token").answer("(not shown): ", wrong)
        window.expect("Nothing was changed").expect("What to do").finish()
        self.assertEqual(window.code, 1)
        self.assertNotIn(wrong, window.seen)
        self.assertFalse((server.root / "etc/zoom-stream").exists())

    def test_token_without_rights_and_no_network(self):
        for code, repository, text in ((404, 404, "may not read the repository"), (404, 200, "Contents: Read-only"),
                                       ("000", 404, "cannot be reached"), (500, 404, "answered with an error (500)")):
            server = self.server()
            server.set("github", code)
            server.set("github-repository", repository)
            window = Window(server, "--install")
            for _ in range(3):
                window.answer("(not shown): ", server.token)
            self.assertEqual(window.expect(text).finish().code, 1)

    # ---------------------------------------------------------------- setup stops, and is run again

    def test_setup_stops_and_continues(self):
        server = self.server()
        server.set("setup", "stops")
        window = Window(server, "--install").answer("(not shown): ", server.token).answer("Setup asks", "x")
        self.assertEqual(window.expect("did not finish").expect("choose 1").finish().code, 1)
        self.assertEqual(Window(server, "--connect").expect("has not finished").finish().code, 1)
        server.set("setup", "works")
        window = Window(server, "--install").expect("saved on this server works").answer("Setup asks", "x")
        self.connected(window, server)

    def test_install_twice(self):
        server = self.server("new")
        self.connected(Window(server, "--install").expect("already installed"), server)
        self.assertNotIn("setup.sh --repo", server.read("calls"))

    # ---------------------------------------------------------------- the life of a key

    def test_key_expires_then_a_new_one(self):
        server = self.server("new")
        server.set("lifetime", 1)
        window = Window(server, "--connect").expect("has expired").expect("Make a new one now? [Y/n]: ")
        server.set("lifetime", 1800)
        window.type("\n")
        self.connected(window, server)
        self.assertEqual(len(server.rows()), 2)

    def test_key_replaced_by_a_newer_one(self):
        server = self.server("new")
        window = Window(server, "--connect").expect("Waiting")
        subprocess.run([str(server.root / "home/dashboard/venv/bin/python"), "-m", "app.cli", "connect-code"], env=server.env, check=True, capture_output=True)
        window.expect("was cancelled").answer("Make a new one now?", "n")
        self.assertEqual(window.finish().code, 0)

    def test_already_connected(self):
        server = self.server("new")
        server.set("connected")
        window = Window(server, "--connect").expect("last contact 2030-01-02 03:04:05Z").answer("Make a new key anyway? [y/N]: ", "")
        self.assertEqual((window.finish().code, server.rows()), (0, []))
        self.connected(Window(server, "--connect").answer("Make a new key anyway?", "y"), server)

    def test_platform_stops_while_waiting(self):
        server = self.server("new")
        window = Window(server, "--connect").expect("Waiting")
        server.set("app-broken")
        self.assertEqual(window.expect("stopped answering").finish().code, 1)

    def test_running_twice(self):
        server = self.server("new")
        first = Window(server, "--connect").expect("Checking this server")
        while not server.rows():
            time.sleep(0.05)
        self.assertEqual(Window(server, "--connect").expect("already running in another window").finish().code, 1)
        self.connected(first, server)
        self.connected(Window(server, "--connect"), server)

    # ---------------------------------------------------------------- Ctrl+C

    def test_ctrl_c_while_waiting(self):
        server = self.server("new")
        window = Window(server, "--connect").expect("Waiting").type("\x03").expect("stays valid").finish()
        self.assertEqual(window.code, 130)
        self.assertIsNone(server.rows()[-1]["revoked"])

    def test_ctrl_c_at_the_hidden_question(self):
        server = self.server()
        window = Window(server, "--install").expect("(not shown): ")
        time.sleep(0.2)
        self.assertFalse(window.echo_is_on())
        window.type("\x03").expect("safe to run the same command again")
        end = time.time() + 5
        while not window.echo_is_on() and time.time() < end:
            time.sleep(0.05)
        self.assertTrue(window.echo_is_on())
        self.assertEqual(window.finish().code, 130)

    def test_ctrl_c_during_setup(self):
        server = self.server()
        window = Window(server, "--install").answer("(not shown): ", server.token).expect("Setup asks").type("\x03")
        self.assertEqual(window.expect("Stopped").finish().code, 130)

    # ---------------------------------------------------------------- secrets, downloads, check

    def test_saved_output_has_no_secret(self):
        server = self.server()
        window = Window(server, "--install", save_output=True)
        window.answer("(not shown): ", server.token).answer("Setup asks", "x").expect("CONNECTION KEY").expect("Waiting")
        server.portal_uses_key()
        self.assertEqual(window.finish().code, 0)
        self.assertIn("Connected.", (server.out / "saved-output").read_text())       # nothing_leaked looks for the secrets

    def test_incomplete_download_runs_nothing(self):
        end = len(SCRIPT.rstrip())
        cuts = [*range(0, end - 80, max(1, end // 60)), *range(end - 80, end)]
        server = self.server("new")
        for cut in cuts:
            subprocess.run(["bash", "-s", "--", "--check"], input=SCRIPT[:cut], capture_output=True, env=server.env, start_new_session=True, timeout=20)
            self.assertEqual(server.read("calls"), "", f"something ran after {cut} bytes")

    def test_check_shows_everything_and_no_secret(self):
        server = self.server("new")
        for name in ("connected", "backup"):
            server.set(name)
        server.set("delivery", "   12 stream.live     delivered attempts=1 http=200 ")
        window = Window(server, "--check").finish()
        self.assertNotIn("Your choice", window.seen)
        self.assertNotIn("0) Exit", window.seen)
        for text in ("Platform version v9.0.0", "Service caddy is running", "Service x11vnc is running", "https://stream.example.com answers",
                     "Portal connected: yes (last contact 2030-01-02 03:04:05Z)", "stream.live was delivered (HTTP 200)",
                     "last made 2030-01-01 02:03 UTC", "Everything that was checked works"):
            self.assertIn(text, window.seen)
        self.assertNotIn("zsk_", window.seen)
        server.set("delivery", "   13 stream.live     failed    attempts=9 http=- https://app.example.com refused")
        window = Window(server, "--check").finish()
        self.assertEqual(window.code, 1)
        self.assertIn("stream.live failed", window.seen)
        self.assertNotIn("app.example.com", window.seen)


class PublicSafety(unittest.TestCase):
    """The check that keeps private things out of this public repository really finds them."""

    def check(self, content, name="notes.md", **env):
        folder = pathlib.Path(tempfile.mkdtemp(prefix="stream-connect-safety-"))
        self.addCleanup(shutil.rmtree, folder)
        (folder / name).write_text(content + "\n")
        done = subprocess.run(["bash", str(HERE / "public-safety.sh"), str(folder)], capture_output=True, text=True,
                              env={"PATH": os.environ["PATH"], **env}, timeout=30)
        return done.returncode, done.stdout + done.stderr

    def test_finds_private_things(self):
        letters = "ABCDEFGH" * 6
        for private in ("ghp" + "_" + letters, "github" + "_pat_" + letters, "ZSC1" + "." + letters + ".abcdef", "ZS" + "-ABCD" * 3,
                        "zsk" + "_" + letters, "-----BEGIN " + "PRIVATE KEY-----", "pass" + "word=" + letters, "someone" + "@mail.test" + ".org",
                        "203.0" + ".113.7", "https" + "://stream.some-client" + ".com", "portal.some-client" + ".lk", "zs" + "_say hello"):
            code, output = self.check("text " + private + " text")
            self.assertEqual(code, 1, private)
            self.assertNotIn(private, output)

    def test_finds_private_words_files_and_copied_lines(self):
        self.assertEqual(self.check("made for Blue Elephant", STREAM_CONNECT_PRIVATE_WORDS="other\nblue elephant")[0], 1)
        self.assertEqual(self.check("x", name=".env")[0], 1)
        platform = pathlib.Path(tempfile.mkdtemp(prefix="stream-connect-platform-"))
        self.addCleanup(shutil.rmtree, platform)
        line = "this_is_a_long_line --of-the-private --platform-code --that-was-copied"
        (platform / "a.sh").write_text(f"  {line}\n")
        self.assertEqual(self.check(line, PLATFORM_DIR=str(platform))[0], 1)

    def test_accepts_harmless_text(self):
        code, output = self.check("https://stream.example.com ZS-XXXX-XXXX-XXXX 127.0.0.1", STREAM_CONNECT_PRIVATE_WORDS="blue elephant")
        self.assertEqual(code, 0, output)


if __name__ == "__main__":
    if sys.platform != "linux":
        sys.exit("These tests need Linux (on Windows: WSL).")
    unittest.main()
