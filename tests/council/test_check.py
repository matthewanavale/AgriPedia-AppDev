"""`council.py check` pass rules 1-8 (spec: "`check` pass rules, in order",
D11, D12, D16, D20; acceptance "check fails for each rule 1-8 bad case and
passes each good case").

Every case is a temp git repo: `main` holds the fixture adapter and a few
project files; the head branch holds the change. `check` runs in the repo
with `--base main`. Exit 0 = pass, 1 = fail.
"""

import tempfile
import unittest
from pathlib import Path

from helpers import (
    BASE_CLAUDE_MD,
    add_approved_spec,
    add_reports,
    assert_fail,
    assert_input_error,
    describe,
    lines,
    project_repo,
    ref_what_hash,
    v2_spec,
    v3_spec,
)

INCIDENT = "Fixes the login outage.\n\nIncident: INC-42 login returns 500\n"


class CheckCase(unittest.TestCase):
    def setUp(self):
        self.repo = project_repo()
        self._tmp = tempfile.TemporaryDirectory(prefix="council-body-", ignore_cleanup_errors=True)
        self.tmp = Path(self._tmp.name)

    def tearDown(self):
        self.repo.cleanup()
        self._tmp.cleanup()

    def check(self, branch, pr_body=None, *, author=None, head_repo=None, base_repo=None):
        args = ["check", "--base", "main", "--branch", branch, "--adapter", "aidlc.toml"]
        if author is not None:
            args += ["--author", author]
        if head_repo is not None:
            args += ["--head-repo", head_repo]
        if base_repo is not None:
            args += ["--base-repo", base_repo]
        if pr_body is not None:
            body = self.tmp / "pr-body.md"
            with open(body, "w", encoding="utf-8", newline="") as fh:
                fh.write(pr_body)
            args += ["--pr-body", body]
        return self.repo.council(*args)

    def assertPass(self, proc):
        self.assertEqual(proc.returncode, 0, describe(proc))

    def assertFail(self, proc):
        assert_fail(self, proc)

    # A complete, approved Normal feat: the good case most rules start from.
    def good_feat(self, branch="feat/widget", *, class_="Normal", surfaces=("api", "docs"),
                  code=None, atlas=True, argus=True):
        name = branch.replace("/", "-")
        self.repo.branch(branch)
        add_approved_spec(self.repo, f"docs/specs/{name}.md", type_="feat", class_=class_,
                          surfaces=surfaces)
        for rel, text in (code or {"src/api/widget.js": "export const widget = 1;\n"}).items():
            self.repo.write(rel, text)
        self.repo.commit("feat: widget")
        add_reports(self.repo, name, atlas=atlas, argus=argus)
        return name


class Rule1HotfixWithoutSpecTest(CheckCase):
    def hotfix(self, files, *, argus=True):
        self.repo.branch("hotfix/login")
        for rel, text in files.items():
            self.repo.write(rel, text)
        if argus:
            self.repo.write("docs/reviews/hotfix-login-argus-security.md", "# Argus\n\nPASS\n")
        self.repo.commit("fix: login")

    def test_small_hotfix_with_incident_passes(self):
        self.hotfix({"src/api/login.js": "a\nb\n"})
        self.assertPass(self.check("hotfix/login", INCIDENT))

    def test_missing_incident_line_fails(self):
        self.hotfix({"src/api/login.js": "a\nb\n"})
        self.assertFail(self.check("hotfix/login", "Fixes the login outage.\n"))

    def test_missing_pr_body_fails(self):
        self.hotfix({"src/api/login.js": "a\nb\n"})
        self.assertFail(self.check("hotfix/login"))

    def test_more_than_three_files_fails(self):
        self.hotfix({f"src/api/f{i}.js": "a\n" for i in range(4)})
        self.assertFail(self.check("hotfix/login", INCIDENT))

    def test_more_than_fifty_lines_fails(self):
        self.hotfix({"src/api/login.js": lines(60)})
        self.assertFail(self.check("hotfix/login", INCIDENT))

    def test_test_file_lines_do_not_count(self):
        self.hotfix({"src/api/login.js": "a\nb\n", "tests/login.test.js": lines(100, "test")})
        self.assertPass(self.check("hotfix/login", INCIDENT))

    def test_data_surface_fails(self):
        self.hotfix({"db/migrations/002_fix.sql": "UPDATE t SET a = 1;\n"})
        self.assertFail(self.check("hotfix/login", INCIDENT))

    def test_critical_hotfix_without_argus_report_fails(self):
        self.hotfix({"src/auth/login.js": "a\n"}, argus=False)
        self.assertFail(self.check("hotfix/login", INCIDENT))

    def test_critical_hotfix_with_argus_report_passes(self):
        self.hotfix({"src/auth/login.js": "a\n"}, argus=True)
        self.assertPass(self.check("hotfix/login", INCIDENT))

    def test_lite_hotfix_without_argus_report_fails(self):
        # D34: a spec-less hotfix needs Argus reports at every class.
        self.hotfix({"src/api/login.js": "a\nb\n"}, argus=False)
        self.assertFail(self.check("hotfix/login", INCIDENT))

    def test_binary_file_fails(self):
        # G-SEC-3: numstat counts a binary change as 0 lines.
        self.repo.branch("hotfix/login")
        (self.repo.path / "src/api").mkdir(parents=True, exist_ok=True)
        (self.repo.path / "src/api/blob.bin").write_bytes(bytes(range(256)) * 64)
        self.repo.write("docs/reviews/hotfix-login-argus-security.md", "# Argus\n\nPASS\n")
        self.repo.commit("fix: login")
        proc = self.check("hotfix/login", INCIDENT)
        self.assertFail(proc)
        self.assertIn("binary", proc.stdout)


class Rule2IntegrationBranchTest(CheckCase):
    def integration(self, *, beta_argus=True):
        self.repo.branch("integration")
        for name, argus in (("feat-alpha", True), ("feat-beta", beta_argus)):
            add_approved_spec(self.repo, f"docs/specs/{name}.md", type_="feat", class_="Normal",
                              surfaces=("api", "docs"), what_text=f"Add {name}.")
            add_reports(self.repo, name, atlas=True, argus=argus)
        self.repo.write("src/api/both.js", "x\n")
        self.repo.commit("feat: alpha and beta")

    def test_all_specs_good_passes(self):
        self.integration()
        self.assertPass(self.check("integration"))

    def test_one_bad_spec_in_range_fails(self):
        self.integration(beta_argus=False)
        self.assertFail(self.check("integration"))

    def test_fork_with_integration_branch_name_is_not_rule_2(self):
        # G-SEC-4: rule 2 applies only when the head repository is the base repository.
        self.integration()
        self.assertPass(self.check("integration", head_repo="example/project",
                                   base_repo="example/project"))
        proc = self.check("integration", head_repo="someone/fork", base_repo="example/project")
        self.assertFail(proc)
        self.assertNotIn("rule 2", proc.stdout)

    def test_deleted_fork_with_empty_head_repo_is_not_rule_2(self):
        # G-SEC-5: GitHub sends head.repo = null for a deleted fork. An empty
        # head repo with a known base repo must count as a fork (fail closed).
        self.integration()
        proc = self.check("integration", head_repo="", base_repo="example/project")
        self.assertFail(proc)
        self.assertNotIn("rule 2", proc.stdout)

    def spec_with_code(self, name, *, type_, class_, surfaces, code):
        add_approved_spec(self.repo, f"docs/specs/{name}.md", type_=type_, class_=class_,
                          surfaces=surfaces, what_text=f"Add {name}.")
        add_reports(self.repo, name, atlas=class_ != "Lite", argus=True)
        for rel, text in code.items():
            self.repo.write(rel, text)
        self.repo.commit(f"{type_}: {name}")

    def test_two_specs_on_different_surfaces_and_classes_pass(self):
        # D32, G-COR-1, G-COR-2.
        self.repo.branch("integration")
        self.spec_with_code("feat-alpha", type_="feat", class_="Normal", surfaces=("api",),
                            code={"src/api/alpha.js": "x\n"})
        self.spec_with_code("feat-beta", type_="feat", class_="Critical", surfaces=("auth",),
                            code={"src/auth/beta.js": "x\n"})
        self.assertPass(self.check("integration"))

    def test_lite_docs_spec_and_critical_spec_pass(self):
        self.repo.branch("integration")
        self.spec_with_code("docs-guide", type_="docs", class_="Lite", surfaces=("docs",),
                            code={"docs/guide.md": "# Guide\n\nBetter.\n"})
        self.spec_with_code("feat-beta", type_="feat", class_="Critical", surfaces=("auth",),
                            code={"src/auth/beta.js": "x\n"})
        self.assertPass(self.check("integration"))

    def test_range_class_above_every_spec_class_fails(self):
        # Rule 6 for a range: the highest spec class must cover diff_class.
        self.repo.branch("integration")
        self.spec_with_code("feat-alpha", type_="feat", class_="Normal", surfaces=("api", "auth"),
                            code={"src/api/alpha.js": "x\n", "src/auth/alpha.js": "x\n"})
        proc = self.check("integration")
        self.assertFail(proc)
        self.assertIn("rule 6", proc.stdout)

    def test_gate_file_change_not_listed_by_any_spec_fails(self):
        # D32 rule 7: class-raising surfaces (critical surfaces and gate files)
        # must each be listed by at least one spec in the range.
        self.repo.branch("integration")
        self.spec_with_code("feat-alpha", type_="feat", class_="Normal", surfaces=("api",),
                            code={"src/api/alpha.js": "x\n",
                                  "CLAUDE.md": BASE_CLAUDE_MD + "- Note three.\n"})
        proc = self.check("integration")
        self.assertFail(proc)
        self.assertIn("rule 7", proc.stdout)

    def test_gate_file_change_listed_by_one_spec_passes(self):
        self.repo.branch("integration")
        self.spec_with_code("feat-alpha", type_="feat", class_="Normal", surfaces=("api",),
                            code={"src/api/alpha.js": "x\n"})
        self.spec_with_code("chore-rules", type_="chore", class_="Normal",
                            surfaces=("gate-files",),
                            code={"CLAUDE.md": BASE_CLAUDE_MD + "- Note three.\n"})
        self.assertPass(self.check("integration"))

    def test_spec_changed_only_outside_what_is_not_checked(self):
        # D32: a spec whose WHAT hash did not change in the range is skipped.
        # feat-alpha is merged on main without reports; the range only ticks
        # its status block. Checking it would fail rule 5.
        add_approved_spec(self.repo, "docs/specs/feat-alpha.md", type_="feat", class_="Normal",
                          surfaces=("api",), what_text="Add alpha.")
        self.repo.branch("integration")
        text = self.repo.read("docs/specs/feat-alpha.md") + "- [x] 8 CI green\n"
        self.repo.write("docs/specs/feat-alpha.md", text)
        self.repo.write("docs/guide.md", "# Guide\n\nBetter.\n")
        self.repo.commit("docs: status tick and guide")
        self.assertPass(self.check("integration"))

    def test_spec_whose_what_changed_is_checked(self):
        # Control for the case above: a WHAT change makes the spec checked.
        add_approved_spec(self.repo, "docs/specs/feat-alpha.md", type_="feat", class_="Normal",
                          surfaces=("api",), what_text="Add alpha.")
        self.repo.branch("integration")
        text = self.repo.read("docs/specs/feat-alpha.md").replace("Add alpha.", "Add alpha twice.")
        self.repo.write("docs/specs/feat-alpha.md", text)
        self.repo.commit("docs(spec): change WHAT")
        self.assertFail(self.check("integration"))

    def test_range_with_no_v3_spec_passes_only_when_lite(self):
        self.repo.branch("integration")
        self.repo.write("docs/guide.md", "# Guide\n\nBetter.\n")
        self.repo.commit("docs: guide")
        self.assertPass(self.check("integration"))
        self.repo.write("CLAUDE.md", BASE_CLAUDE_MD + "- Note three.\n")
        self.repo.commit("chore: rules note")
        self.assertFail(self.check("integration"))


class Rule3SpecLookupTest(CheckCase):
    def test_no_spec_lite_branch_fails(self):
        # D34 (was: a no-spec Lite branch passes). Every v3 change has a spec.
        self.repo.branch("docs/typo")
        self.repo.write("docs/guide.md", "# Guide\n\nLine one, fixed.\n")
        self.repo.commit("docs: fix typo")
        self.assertFail(self.check("docs/typo"))

    def test_no_spec_branch_fails_for_every_prefix(self):
        # D34: the branch prefix never lets a change skip the spec.
        cases = {
            "feat/x": {"docs/guide.md": "# Guide\n\nA.\n"},
            "chore/x": {"src/api/app.js": "export const app = 2;\n"},
            "docs/x": {"docs/guide.md": "# Guide\n\nB.\n"},
            "revert/x": {"docs/guide.md": "# Guide\n\nC.\n"},
        }
        for branch, files in cases.items():
            with self.subTest(branch=branch):
                self.repo.checkout("main")
                self.repo.branch(branch)
                for rel, text in files.items():
                    self.repo.write(rel, text)
                self.repo.commit(f"change on {branch}")
                proc = self.check(branch)
                self.assertFail(proc)
                self.assertIn("rule 3", proc.stdout)

    def test_no_spec_normal_branch_fails(self):
        self.repo.branch("chore/rules")
        self.repo.write("CLAUDE.md", BASE_CLAUDE_MD + "- Note three.\n")  # gate file: Normal
        self.repo.commit("chore: add a note")
        self.assertFail(self.check("chore/rules"))

    def test_hotfix_branch_maps_to_fix_spec(self):
        # hotfix/<name> -> docs/specs/fix-<name>.md. With that spec, rule 1's
        # incident note is not needed, and rule 5 needs only Argus reports.
        self.repo.branch("hotfix/login")
        add_approved_spec(self.repo, "docs/specs/fix-login.md", type_="fix", class_="Normal",
                          surfaces=("api", "docs"),
                          extra_frontmatter="regression-test: tests/app.test.js\n")
        self.repo.write("src/api/login.js", "a\n")
        self.repo.commit("fix: login")
        add_reports(self.repo, "fix-login", atlas=False, argus=True)
        self.assertPass(self.check("hotfix/login", "No incident line here.\n"))

    def test_hotfix_with_spec_still_needs_argus(self):
        self.repo.branch("hotfix/login")
        add_approved_spec(self.repo, "docs/specs/fix-login.md", type_="fix", class_="Normal",
                          surfaces=("api", "docs"))
        self.repo.write("src/api/login.js", "a\n")
        self.repo.commit("fix: login")
        self.assertFail(self.check("hotfix/login", INCIDENT))


class Rule4V2SpecTest(CheckCase):
    def test_v2_spec_with_lite_diff_passes(self):
        self.repo.branch("docs/guide-update")
        self.repo.write("docs/specs/docs-guide-update.md", v2_spec())
        self.repo.write("docs/guide.md", "# Guide\n\nLine one, updated.\n")
        self.repo.commit("docs: update guide")
        self.assertPass(self.check("docs/guide-update"))

    def test_v2_spec_with_normal_diff_fails(self):
        self.repo.branch("chore/rules")
        self.repo.write("docs/specs/chore-rules.md", v2_spec("Add a note to the rules."))
        self.repo.write("CLAUDE.md", BASE_CLAUDE_MD + "- Note three.\n")
        self.repo.commit("chore: add a note")
        self.assertFail(self.check("chore/rules"))


class Rule5ReportsTest(CheckCase):
    def test_complete_normal_feat_passes(self):
        self.good_feat()
        self.assertPass(self.check("feat/widget"))

    def test_missing_atlas_report_fails(self):
        self.good_feat(atlas=False)
        self.assertFail(self.check("feat/widget"))

    def test_missing_argus_report_fails(self):
        self.good_feat(argus=False)
        self.assertFail(self.check("feat/widget"))

    def lite_docs(self, *, argus):
        self.repo.branch("docs/guide")
        self.repo.write("docs/specs/docs-guide.md",
                        v3_spec(type_="docs", class_="Lite", surfaces=("docs",)))
        self.repo.write("docs/guide.md", "# Guide\n\nBetter.\n")
        self.repo.commit("docs: guide")
        if argus:
            add_reports(self.repo, "docs-guide", atlas=False, argus=True)

    def test_lite_spec_without_argus_report_fails(self):
        # D34: Argus reports are required for every class, including Lite.
        self.lite_docs(argus=False)
        proc = self.check("docs/guide")
        self.assertFail(proc)
        self.assertIn("rule 5", proc.stdout)

    def test_lite_spec_with_argus_report_passes(self):
        self.lite_docs(argus=True)
        self.assertPass(self.check("docs/guide"))


class Rule6ClassTest(CheckCase):
    def test_spec_class_lower_than_diff_class_fails(self):
        self.good_feat(class_="Normal", surfaces=("auth", "docs"),
                       code={"src/auth/login.js": "x\n"})
        self.assertFail(self.check("feat/widget"))

    def test_spec_class_equal_to_diff_class_passes(self):
        self.good_feat(class_="Critical", surfaces=("auth", "docs"),
                       code={"src/auth/login.js": "x\n"})
        self.assertPass(self.check("feat/widget"))


class Rule7SurfacesTest(CheckCase):
    def test_unlisted_surface_fails(self):
        self.good_feat(surfaces=("docs",))  # the diff also touches api
        self.assertFail(self.check("feat/widget"))

    def test_all_surfaces_listed_passes(self):
        self.good_feat(surfaces=("api", "docs"))
        self.assertPass(self.check("feat/widget"))


class Rule8ApprovalTest(CheckCase):
    SPEC = "docs/specs/feat-widget.md"

    def edit_frontmatter(self, key, value):
        text = self.repo.read(self.SPEC)
        out = []
        for line in text.split("\n"):
            if line.split(":", 1)[0] == key:
                line = f"{key}: {value}".rstrip()
            out.append(line)
        self.repo.write(self.SPEC, "\n".join(out))
        self.repo.commit(f"test: set {key}")

    def test_wrong_what_hash_fails(self):
        self.good_feat()
        self.edit_frontmatter("what-hash", "sha256:" + "0" * 64)
        self.assertFail(self.check("feat/widget"))

    def test_what_change_after_approval_fails(self):
        self.good_feat()
        text = self.repo.read(self.SPEC).replace("Add a widget endpoint.", "Add two widget endpoints.")
        self.repo.write(self.SPEC, text)
        self.repo.commit("docs(spec): change WHAT after approval")
        self.assertFail(self.check("feat/widget"))

    def test_empty_approved_by_fails(self):
        self.good_feat()
        self.edit_frontmatter("approved-by", "")
        self.assertFail(self.check("feat/widget"))

    def test_empty_approved_commit_fails(self):
        self.good_feat()
        self.edit_frontmatter("approved-commit", "")
        self.assertFail(self.check("feat/widget"))

    def test_approved_commit_not_in_branch_history_fails(self):
        self.repo.branch("side")
        self.repo.write("side.txt", "side\n")
        side = self.repo.commit("side commit")
        self.repo.checkout("main")
        self.good_feat()
        self.edit_frontmatter("approved-commit", side)
        self.assertFail(self.check("feat/widget"))

    def merge_and_branch_again(self):
        """Merge feat/widget into main, then start a new feat/widget from main."""
        self.repo.checkout("main")
        self.repo.git("merge", "-q", "--no-ff", "-m", "Merge feat/widget", "feat/widget")
        self.repo.git("branch", "-q", "-D", "feat/widget")
        self.repo.branch("feat/widget")

    def test_reused_merged_spec_and_approval_fails(self):
        # D31, G-SEC-1: the spec and its approval were merged before this branch.
        self.good_feat()
        self.merge_and_branch_again()
        self.repo.write("src/api/widget.js", "export const widget = 2;\n")
        self.repo.commit("feat: widget follow-up")
        proc = self.check("feat/widget")
        self.assertFail(proc)
        self.assertIn("rule 8", proc.stdout)

    def test_same_spec_reapproved_on_new_branch_passes(self):
        self.good_feat()
        self.merge_and_branch_again()
        add_approved_spec(self.repo, self.SPEC, type_="feat", class_="Normal",
                          surfaces=("api", "docs"))
        self.repo.write("src/api/widget.js", "export const widget = 2;\n")
        self.repo.commit("feat: widget follow-up")
        self.assertPass(self.check("feat/widget"))

    def test_all_digit_approved_commit_keeps_leading_zero(self):
        # G-COR-3: `0123456` must stay a string, not become the int 123456.
        self.good_feat()
        self.edit_frontmatter("approved-commit", "0123456")
        proc = self.check("feat/widget")
        self.assertFail(proc)
        self.assertIn("0123456", proc.stdout)

    def test_spec_at_approved_commit_has_other_what_fails(self):
        # The reviewed commit had WHAT text A; the approval hashes text B.
        self.repo.branch("feat/widget")
        self.repo.write(self.SPEC, v3_spec(what_text="Text A."))
        reviewed = self.repo.commit("docs(spec): text A")
        text = v3_spec(what_text="Text B.", approved_by="alice", approved_commit=reviewed)
        text = text.replace("what-hash:\n", f"what-hash: {ref_what_hash(text)}\n", 1)
        self.repo.write(self.SPEC, text)
        self.repo.commit("docs(spec): approve, with text B")
        self.repo.write("src/api/widget.js", "x\n")
        self.repo.commit("feat: widget")
        add_reports(self.repo, "feat-widget")
        self.assertFail(self.check("feat/widget"))


class Rule8TypeCheckTest(CheckCase):
    def docs_spec_branch(self, files):
        self.repo.branch("docs/guide")
        self.repo.write("docs/specs/docs-guide.md",
                        v3_spec(type_="docs", class_="Lite", surfaces=("api", "docs")))
        for rel, text in files.items():
            self.repo.write(rel, text)
        self.repo.commit("docs: guide")
        # D34: a Lite spec needs an Argus report.
        add_reports(self.repo, "docs-guide", atlas=False, argus=True)

    def test_docs_type_with_docs_only_diff_passes(self):
        self.docs_spec_branch({"docs/guide.md": "# Guide\n\nBetter.\n"})
        self.assertPass(self.check("docs/guide"))

    def test_docs_type_with_code_change_fails(self):
        self.docs_spec_branch({"docs/guide.md": "# Guide\n\nBetter.\n",
                               "src/api/app.js": "export const app = 2;\n"})
        self.assertFail(self.check("docs/guide"))

    def test_reused_merged_lite_spec_fails(self):
        # Erratum E3: the spec must be in this branch's diff at every class,
        # so a new branch cannot reuse a merged Lite spec and its old Argus report.
        self.docs_spec_branch({"docs/guide.md": "# Guide\n\nBetter.\n"})
        self.repo.checkout("main")
        self.repo.git("merge", "-q", "--no-ff", "-m", "Merge docs/guide", "docs/guide")
        self.repo.git("branch", "-q", "-D", "docs/guide")
        self.repo.branch("docs/guide")
        self.repo.write("docs/guide.md", "# Guide\n\nBetter again.\n")
        self.repo.commit("docs: guide follow-up")
        proc = self.check("docs/guide")
        self.assertFail(proc)
        self.assertIn("not changed on this branch", proc.stdout)


class BotExceptionTest(CheckCase):
    # D35. The fixture adapter lists `dependabot[bot]` in bot_authors and
    # package-lock.json in [deps] lockfiles.
    BRANCH = "dependabot/npm_and_yarn/lodash-4.17.21"

    def bot_change(self, files):
        self.repo.branch(self.BRANCH)
        for rel, text in files.items():
            self.repo.write(rel, text)
        self.repo.commit("chore(deps): bump lodash")

    def test_bot_author_lockfile_only_passes(self):
        self.bot_change({"package-lock.json": '{"lockfileVersion": 3}\n'})
        self.assertPass(self.check(self.BRANCH, author="dependabot[bot]"))

    def test_other_author_on_bot_branch_fails(self):
        self.bot_change({"package-lock.json": '{"lockfileVersion": 3}\n'})
        self.assertFail(self.check(self.BRANCH, author="mallory"))
        self.assertFail(self.check(self.BRANCH))

    def test_bot_manifest_change_fails(self):
        self.bot_change({"package-lock.json": '{"lockfileVersion": 3}\n',
                         "package.json": '{"name": "fixture", "dependencies": {}}\n'})
        self.assertFail(self.check(self.BRANCH, author="dependabot[bot]"))

    def test_bot_code_change_fails(self):
        self.bot_change({"src/api/app.js": "export const app = 2;\n"})
        self.assertFail(self.check(self.BRANCH, author="dependabot[bot]"))


class CheckInputTest(CheckCase):
    def test_spec_with_bad_frontmatter_is_input_error(self):
        self.repo.branch("feat/widget")
        self.repo.write("docs/specs/feat-widget.md", "---\ntype: feat\nsurfaces: {api: true}\n---\n\n# Spec\n")
        self.repo.commit("docs(spec): bad frontmatter")
        proc = self.check("feat/widget")
        assert_input_error(self, proc)

    def test_allow_v2_normal_adapter_is_input_error_or_fail(self):
        # An adapter that tries to allow v2 for Normal never makes check pass.
        self.repo.branch("chore/rules")
        text = self.repo.read("aidlc.toml").replace('allow_v2 = ["lite"]', 'allow_v2 = ["normal"]')
        self.repo.write("aidlc.toml", text)
        self.repo.write("docs/specs/chore-rules.md", v2_spec("Add a note."))
        self.repo.write("CLAUDE.md", BASE_CLAUDE_MD + "- Note three.\n")
        self.repo.commit("chore: allow v2 for normal")
        proc = self.check("chore/rules")
        self.assertIn(proc.returncode, (1, 2), describe(proc))
        if proc.returncode == 2:
            assert_input_error(self, proc)


if __name__ == "__main__":
    unittest.main()
