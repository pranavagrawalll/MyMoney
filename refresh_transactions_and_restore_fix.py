from pathlib import Path
import re

root = Path.cwd()
main_path = root / 'lib' / 'main.dart'
trash_path = root / 'lib' / 'screens' / 'trash_screen.dart'

if not main_path.exists():
    raise SystemExit('lib/main.dart not found. Run from the project root.')
if not trash_path.exists():
    raise SystemExit('lib/screens/trash_screen.dart not found.')

main = main_path.read_text(encoding='utf-8')
trash = trash_path.read_text(encoding='utf-8')

# Refresh the parent transactions/dashboard data when Trash is closed.
pat = re.compile(r'(Future<void>\s+_openTrash\s*\(\)\s+async\s*\{)(.*?)(\n\s*\})', re.S)
m = pat.search(main)
if not m:
    raise SystemExit('Could not find _openTrash() in main.dart. No files written.')
body = m.group(2)
if '_loadFinanceData();' not in body:
    body = body.rstrip() + '\n    await _loadFinanceData();\n'
    main = main[:m.start(2)] + body + main[m.end(2):]

# Add a refresh icon to the Transactions section heading.
start = main.find('  Widget buildTransactions()')
end = main.find('\n  Widget buildAnalysis()', start)
if start < 0 or end < 0:
    raise SystemExit('Could not safely locate buildTransactions(). No files written.')
section = main[start:end]

if "tooltip: 'Refresh transactions'" not in section:
    heading = re.compile(
        r"Text\(\s*'Transactions',\s*style:\s*TextStyle\(\s*fontSize:\s*27,\s*fontWeight:\s*FontWeight\.bold,\s*color:\s*palette\.accent,\s*\),\s*\),",
        re.S,
    )
    hm = heading.search(section)
    if not hm:
        raise SystemExit('Could not find Transactions heading. No files written.')
    replacement = (
        "Row(\n"
        "            children: [\n"
        "              Expanded(\n"
        "                child: Text(\n"
        "                  'Transactions',\n"
        "                  style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold, color: palette.accent),\n"
        "                ),\n"
        "              ),\n"
        "              IconButton(\n"
        "                tooltip: 'Refresh transactions',\n"
        "                onPressed: _isLoadingFinanceData ? null : _loadFinanceData,\n"
        "                icon: const Icon(Icons.refresh_rounded),\n"
        "              ),\n"
        "            ],\n"
        "          ),"
    )
    section = section[:hm.start()] + replacement + section[hm.end():]
    main = main[:start] + section + main[end:]

# Restore should refresh the Trash list immediately and safely.
restore_pat = re.compile(
    r'Future<void>\s+_restoreTransaction\(FinanceTransaction item\)\s+async\s*\{.*?\n\s*\}',
    re.S,
)
rm = restore_pat.search(trash)
if not rm:
    raise SystemExit('Could not find _restoreTransaction() in trash_screen.dart. No files written.')
restore_method = (
    "Future<void> _restoreTransaction(FinanceTransaction item) async {\n"
    "    try {\n"
    "      await _transactions.restoreTransaction(item.id);\n"
    "      if (!mounted) return;\n"
    "      await _loadTrash();\n"
    "      if (!mounted) return;\n"
    "      _message('Transaction restored. It will appear in Transactions when you return.');\n"
    "    } catch (error) {\n"
    "      _message('Could not restore transaction: $error');\n"
    "    }\n"
    "  }"
)
trash = trash[:rm.start()] + restore_method + trash[rm.end():]

# Write only after every source block has been found.
main_path.write_text(main, encoding='utf-8')
trash_path.write_text(trash, encoding='utf-8')
print('Updated main.dart: Transactions refresh button + reload after Trash closes.')
print('Updated trash_screen.dart: refresh Trash list after restore.')
print('Run flutter analyze, flutter test --concurrency=1 --reporter expanded, then flutter run -d macos.')
