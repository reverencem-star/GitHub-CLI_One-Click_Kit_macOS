#!/usr/bin/env python3
"""Exercise the interactive wrapper without changing a real GitHub account."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


MENU = Path(__file__).resolve().parents[1] / "GitHubCLI.app/Contents/Resources/menu.sh"


class MenuTests(unittest.TestCase):
    def setUp(self):
        self.sandbox = tempfile.TemporaryDirectory()
        self.addCleanup(self.sandbox.cleanup)
        self.home = Path(self.sandbox.name)
        self.bin = self.home / "bin"
        self.bin.mkdir()
        self.log = self.home / "calls.jsonl"
        fake = f'''#!{sys.executable}
import json, os, sys
from pathlib import Path
with open(os.environ["TEST_LOG"], "a", encoding="utf-8") as log:
    log.write(json.dumps({{"program": Path(sys.argv[0]).name, "args": sys.argv[1:], "cwd": os.getcwd()}}) + "\\n")
if Path(sys.argv[0]).name == "brew" and sys.argv[1:3] == ["list", "--versions"]:
    if os.environ.get("TEST_BREW_INSTALLED") == "0":
        sys.exit(1)
    print("gh 2.0")
if Path(sys.argv[0]).name == "brew" and sys.argv[1:2] in (["install"], ["uninstall"]):
    if os.environ.get("TEST_BREW_FAIL") == sys.argv[1]:
        sys.exit(1)
    if sys.argv[1] == "install":
        Path(sys.argv[0]).with_name("gh").symlink_to(Path(sys.argv[0]))
if Path(sys.argv[0]).name == "gh" and sys.argv[1:] == ["--version"]:
    print("gh version 2.0")
'''
        for name in ("gh", "brew", "open"):
            path = self.bin / name
            path.write_text(fake, encoding="utf-8")
            path.chmod(0o755)
        self.env = os.environ.copy()
        for key in ("GH_CONFIG_DIR", "XDG_CONFIG_HOME", "GH_TOKEN", "GITHUB_TOKEN"):
            self.env.pop(key, None)
        self.env.update(HOME=str(self.home), PATH=f"{self.bin}:/usr/bin:/bin:/usr/sbin:/sbin", TEST_LOG=str(self.log))

    def run_menu(self, answers, mode="menu", expected_returncode=0):
        self.assertTrue(MENU.is_file(), "macOS menu script is missing")
        result = subprocess.run(["/bin/zsh", str(MENU), mode], input=answers, text=True,
                                env=self.env, cwd=self.home, capture_output=True, timeout=10)
        self.assertEqual(result.returncode, expected_returncode, result.stdout + result.stderr)
        return result.stdout + result.stderr

    def calls(self, program, prefix):
        if not self.log.exists():
            return []
        records = [json.loads(line) for line in self.log.read_text().splitlines()]
        return [r for r in records if r["program"] == program and r["args"][:len(prefix)] == prefix]

    def test_repository_deletion_requires_yes(self):
        self.run_menu("2\n7\nowner/repo\nNO\n\n0\n0\n")
        self.assertEqual(self.calls("gh", ["repo", "delete"]), [])

    def test_confirmed_repository_deletion_uses_requested_repository(self):
        self.run_menu("2\n7\nowner/repo\nYES\n\n0\n0\n")
        calls = self.calls("gh", ["repo", "delete"])
        self.assertEqual([r["args"] for r in calls], [["repo", "delete", "owner/repo", "--yes"]])

    def test_issue_comment_is_literal_not_shell_code(self):
        marker = self.home / "should-not-exist"
        comment = f"hello $(touch {marker})"
        self.run_menu(f"4\n7\n42\n{comment}\n\n0\n0\n")
        self.assertFalse(marker.exists())
        self.assertEqual(self.calls("gh", ["issue", "comment"])[0]["args"],
                         ["issue", "comment", "42", "--body", comment])

    def test_label_creation_supplies_the_required_name(self):
        self.run_menu("4\n11\n2\nneeds review\n\n0\n0\n0\n")
        self.assertEqual(self.calls("gh", ["label", "create"])[0]["args"],
                         ["label", "create", "needs review"])

    def test_direct_command_does_not_execute_shell_substitution(self):
        marker = self.home / "should-not-exist"
        self.run_menu(f"15\nissue list $(touch {marker})\nYES\n\n\n0\n")
        self.assertFalse(marker.exists())
        self.assertEqual(len(self.calls("gh", ["issue", "list"])), 1)

    def test_each_main_category_dispatches_a_safe_action(self):
        cases = [
            ("1", "4", ["auth", "status"]),
            ("2", "3", ["repo", "list", "--limit", "30"]),
            ("3", "1", ["pr", "list"]),
            ("4", "1", ["issue", "list"]),
            ("5", "1", ["gist", "list"]),
            ("6", "1", ["release", "list"]),
            ("7", "6", ["workflow", "list"]),
            ("8", "1", ["ssh-key", "list"]),
            ("9", "1", ["extension", "list"]),
            ("10", "1", ["config", "list"]),
            ("11", "1\nexample", ["search", "repos", "example"]),
            ("12", "1", ["codespace", "list"]),
            ("13", "4", ["api", "/rate_limit"]),
            ("14", "2", ["--version"]),
        ]
        answers = "".join(f"{menu}\n{choice}\n\n0\n" for menu, choice, _ in cases) + "0\n"
        self.run_menu(answers)
        for _, _, expected in cases:
            with self.subTest(command=expected):
                self.assertTrue(self.calls("gh", expected))

    def test_clone_uses_selected_directory(self):
        workdir = self.home / "a folder with spaces"
        workdir.mkdir()
        self.run_menu(f"d\n{workdir}\n2\n1\nowner/repo\n\n0\n0\n")
        self.assertEqual(Path(self.calls("gh", ["repo", "clone"])[0]["cwd"]).resolve(), workdir.resolve())

    def test_install_uses_homebrew_when_gh_is_missing(self):
        (self.bin / "gh").unlink()
        self.env["TEST_BREW_INSTALLED"] = "0"
        output = self.run_menu("\n", "install")
        self.assertEqual(len(self.calls("brew", ["install", "gh"])), 1)
        self.assertIn("설치 확인", output)

    def test_install_failure_does_not_report_success(self):
        (self.bin / "gh").unlink()
        self.env.update(TEST_BREW_INSTALLED="0", TEST_BREW_FAIL="install")
        output = self.run_menu("\n", "install", expected_returncode=1)
        self.assertIn("설치에 실패", output)
        self.assertNotIn("설치 확인", output)

    def test_uninstall_cancellation_preserves_program_and_settings(self):
        config = self.home / ".config/gh"
        config.mkdir(parents=True)
        (config / "config.yml").write_text("important", encoding="utf-8")
        self.run_menu("n\nNO\n\n", "uninstall")
        self.assertEqual(self.calls("brew", ["uninstall"]), [])
        self.assertTrue((config / "config.yml").exists())

    def test_uninstall_keeps_settings_without_second_confirmation(self):
        config = self.home / ".config/gh"
        config.mkdir(parents=True)
        (config / "config.yml").write_text("important", encoding="utf-8")
        self.run_menu("n\nYES\nNO\n\n", "uninstall")
        self.assertEqual(len(self.calls("brew", ["uninstall", "gh"])), 1)
        self.assertTrue((config / "config.yml").exists())

    def test_failed_uninstall_does_not_delete_settings(self):
        config = self.home / ".config/gh"
        config.mkdir(parents=True)
        (config / "config.yml").write_text("important", encoding="utf-8")
        self.env["TEST_BREW_FAIL"] = "uninstall"
        output = self.run_menu("n\nYES\nYES\n", "uninstall", expected_returncode=1)
        self.assertIn("제거에 실패", output)
        self.assertTrue((config / "config.yml").exists())

    def test_uninstall_deletes_settings_only_after_second_yes(self):
        config = self.home / ".config/gh"
        config.mkdir(parents=True)
        (config / "config.yml").write_text("important", encoding="utf-8")
        self.run_menu("n\nYES\nYES\n\n", "uninstall")
        self.assertEqual(len(self.calls("brew", ["uninstall", "gh"])), 1)
        self.assertFalse(config.exists())

    def test_uninstall_can_back_up_settings_before_deleting_them(self):
        config = self.home / ".config/gh"
        config.mkdir(parents=True)
        (config / "config.yml").write_text("important", encoding="utf-8")
        self.run_menu("y\nYES\nYES\n\n", "uninstall")
        backups = list(self.home.glob("gh-config-backup-*/gh/config.yml"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_text(), "important")
        self.assertFalse(config.exists())

    def test_backup_of_linked_config_contains_an_independent_copy(self):
        config = self.home / ".config/gh"
        config.parent.mkdir(parents=True)
        original = self.home / "actual-config"
        original.mkdir()
        (original / "config.yml").write_text("important", encoding="utf-8")
        config.symlink_to(original, target_is_directory=True)
        self.run_menu("y\nYES\nYES\n\n", "uninstall")
        backup = list(self.home.glob("gh-config-backup-*/gh"))[0]
        self.assertFalse(backup.is_symlink())
        (original / "config.yml").write_text("changed", encoding="utf-8")
        self.assertEqual((backup / "config.yml").read_text(), "important")


if __name__ == "__main__":
    unittest.main()
