from pathlib import Path

ROOT = Path.cwd()

def replace_once(path: Path, old: str, new: str) -> None:
    if not path.exists():
        raise SystemExit(f"Missing file: {path}")
    text = path.read_text(encoding="utf-8")
    count = text.count(old)
    if count != 1:
        raise SystemExit(
            f"Expected exactly one match in {path}, found {count}. "
            "No further files were changed by this step."
        )
    path.write_text(text.replace(old, new, 1), encoding="utf-8")
    print(f"Updated: {path}")

# 1) Keep archived backup code out of active-project analysis.
analysis_options = ROOT / "analysis_options.yaml"
if not analysis_options.exists():
    raise SystemExit("Missing analysis_options.yaml")

options_text = analysis_options.read_text(encoding="utf-8")
exclude_block = """  exclude:
    - build/**
    - android/**
    - macos/**
"""
new_exclude_block = """  exclude:
    - build/**
    - android/**
    - macos/**
    - backups/**
"""
if options_text.count(exclude_block) == 1:
    analysis_options.write_text(
        options_text.replace(exclude_block, new_exclude_block, 1),
        encoding="utf-8",
    )
    print("Updated: analysis_options.yaml")
elif "- backups/**" in options_text:
    print("Unchanged: backups/** is already excluded")
else:
    raise SystemExit(
        "Could not safely locate analyzer exclude block in "
        "analysis_options.yaml. No Dart files were changed."
    )

# 2) Apply the analyzer-recommended Material UI import migration.
main_file = ROOT / "lib" / "main.dart"
replace_once(
    main_file,
    "import 'package:flutter/material.dart';",
    "import 'package:material_ui/material_ui.dart';",
)

# 3) MyMoneyApp has no mutable constructor parameters; make it const.
replace_once(
    main_file,
    "class MyMoneyApp extends StatefulWidget {\n  MyMoneyApp({super.key});",
    "class MyMoneyApp extends StatefulWidget {\n  const MyMoneyApp({super.key});",
)

# 4) Migrate the remaining deprecated DropdownButtonFormField value.
replace_once(
    main_file,
    "                  DropdownButtonFormField<String>(\n"
    "                    value: presetNames.contains(widget.controller.activePreset)",
    "                  DropdownButtonFormField<String>(\n"
    "                    initialValue: presetNames.contains(widget.controller.activePreset)",
)

# 5) Use the same supported Material UI import in the widget test.
widget_test = ROOT / "test" / "widget_test.dart"
replace_once(
    widget_test,
    "import 'package:flutter/material.dart';",
    "import 'package:material_ui/material_ui.dart';",
)

# 6) Use the now-const app constructor in the widget test.
replace_once(
    widget_test,
    "await tester.pumpWidget(MyMoneyApp());",
    "await tester.pumpWidget(const MyMoneyApp());",
)

print("\nAnalyzer cleanup edits applied.")
print("Next run: flutter analyze")
print("Then run: flutter test --concurrency=1 --reporter expanded")
