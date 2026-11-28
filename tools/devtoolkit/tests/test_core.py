import tempfile
import unittest
from pathlib import Path

from tools.devtoolkit.core import (
    _strip_lua_comments_and_strings,
    dependency_map,
    function_inventory,
    inspect_warp,
    inspect_workflows,
    integrity_report,
    scan_source,
)


class CoreTests(unittest.TestCase):
    def test_comments_and_strings_do_not_create_fake_symbols(self):
        source = '''
-- function fakeComment() end
local fakeString = "function fakeStringFn() end"
function realFunction()
    return "Remote:FireServer()"
end
'''
        clean = _strip_lua_comments_and_strings(source)
        self.assertNotIn("fakeComment", clean)
        self.assertNotIn("fakeStringFn", clean)
        self.assertIn("realFunction", clean)
        self.assertEqual(len(function_inventory(source)), 1)

    def test_inventory_and_remote_metrics(self):
        source = '''
local function helper() end
function Controller:Start()
    helper()
    Remote:FireServer("not a real Lua symbol")
end
'''
        findings, result = scan_source(source, "fixture.lua")
        self.assertEqual(result["metrics"]["functions"], 2)
        self.assertEqual(result["metrics"]["remote_calls"], 1)
        self.assertEqual(len(findings), 0)

    def test_duplicate_function_is_review_candidate_not_error(self):
        source = '''
local function refresh() end
local function refresh() end
'''
        findings, _ = scan_source(source, "fixture.lua")
        self.assertEqual(findings[0].code, "DUPLICATE_FUNCTION_CANDIDATE")
        self.assertEqual(findings[0].severity, "info")

    def test_dependency_map_detects_direct_call(self):
        source = '''
local function first()
    second()
end
local function second()
end
'''
        graph = dependency_map(source)
        self.assertTrue(any(e["from"] == "first" and e["to"] == "second" for e in graph["edges"]))

    def test_dependency_map_tracks_table_method_declarations(self):
        source = '''
function Controller:Start()
    self:Stop()
end
function Controller:Stop()
end
'''
        graph = dependency_map(source)
        self.assertTrue(any(
            e["from"] == "Controller:Start" and e["to"] == "Controller:Stop"
            for e in graph["edges"]
        ))

    def test_cooldown_baseline_deviation_is_reported_without_modifying_source(self):
        source = "local atk_cd = 0.20\n"
        findings, _ = scan_source(source, "fixture.lua")
        self.assertTrue(any(
            item.code == "COOLDOWN_VALUE_REVIEW" and item.line == 1
            for item in findings
        ))
        self.assertEqual(source, "local atk_cd = 0.20\n")

    def test_warp_inspector_flags_unchecked_platform_candidate(self):
        source = '''
local function place()
    local platform = ensurePlatform()
    platform.CFrame = CFrame.new(1, 2, 3)
end
'''
        findings = inspect_warp(source, "fixture.lua")
        self.assertIn("POSSIBLE_NIL_PLATFORM_DEREFERENCE", {f.code for f in findings})

    def test_integrity_report_compares_source_and_build_hashes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "main.lua").write_text("same", encoding="utf-8")
            (root / "build.lua").write_text("same", encoding="utf-8")
            report = integrity_report(root, Path("main.lua"), Path("build.lua"))
            self.assertTrue(report["source_exists"])
            self.assertTrue(report["build_exists"])
            self.assertTrue(report["identical"])
            (root / "build.lua").write_text("different", encoding="utf-8")
            report = integrity_report(root, Path("main.lua"), Path("build.lua"))
            self.assertFalse(report["identical"])

    def test_warp_inspector_reports_missing_target_clear_in_stop_all(self):
        source = '''
_G.TAYJAY_STOP_ALL = function()
    states.DNWarp = false
    ResourceManager:StopAllOwners("STOP_ALL")
    print("[TAYJAY] STOP ALL completed.")
end
'''
        findings = inspect_warp(source, "fixture.lua")
        self.assertIn(
            "STOP_ALL_TARGET_STATE_NOT_EXPLICITLY_CLEARED",
            {item.code for item in findings},
        )

        safe_source = source.replace(
            '    states.DNWarp = false',
            '    TargetService:Clear("STOP_ALL")',
        )
        safe_findings = inspect_warp(safe_source, "fixture.lua")
        self.assertNotIn(
            "STOP_ALL_TARGET_STATE_NOT_EXPLICITLY_CLEARED",
            {item.code for item in safe_findings},
        )

    def test_workflow_audit_detects_main_push_capability(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            folder = root / ".github" / "workflows"
            folder.mkdir(parents=True)
            (folder / "unsafe.yml").write_text(
                "permissions:\n  contents: write\njobs:\n  deploy:\n"
                "    steps:\n      - run: git push origin HEAD:main\n",
                encoding="utf-8",
            )
            findings = inspect_workflows(root)
            self.assertIn("WORKFLOW_CAN_PUSH_MAIN", {f.code for f in findings})


if __name__ == "__main__":
    unittest.main()
