from pathlib import Path

root = Path.cwd()
main_path = root / "lib" / "main.dart"
source = main_path.read_text(encoding="utf-8")

trash_import = "import 'package:mymoney/screens/trash_screen.dart';"
services_import = "import 'package:flutter/services.dart';"

if trash_import not in source:
    anchor = "import 'package:mymoney/repositories/transaction_repository.dart';"
    if anchor not in source:
        raise SystemExit("Could not locate transaction_repository import.")
    source = source.replace(anchor, anchor + "\n" + trash_import, 1)

if services_import not in source:
    candidates = [
        "import 'package:flutter/material.dart';",
        "import 'package:material_ui/material_ui.dart';",
    ]
    anchor = next((item for item in candidates if item in source), None)
    if anchor is None:
        raise SystemExit("Could not locate Flutter UI import.")
    source = source.replace(anchor, anchor + "\n" + services_import, 1)

start = source.find("  Widget buildMore() {")
end = source.find("\n}\n\nclass ThemeSettingsSheet", start)
if start < 0 or end < 0:
    raise SystemExit("Could not safely locate buildMore() method.")

new_method = """  Future<void> _openTrash() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        child: const TrashScreen(),
      ),
    );
  }

  Future<void> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Exit MyMoney?'),
        content: const Text(
          'Your saved transactions and account data will remain safe. '
          'Are you sure you want to close the app?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );

    if (shouldExit == true && mounted) {
      await SystemNavigator.pop();
    }
  }

  Widget buildMore() {
    final items = [
      ['Market Watch', Icons.show_chart],
      ['Savings Goals', Icons.savings],
      ['Notes & Reminders', Icons.sticky_note_2],
      ['Reports & Export', Icons.file_download],
      ['Backup & Security', Icons.security],
      ['Settings', Icons.settings],
      ['Feedback', Icons.feedback_outlined],
      ['Trash', Icons.delete_outline],
      ['Exit App', Icons.logout],
    ];

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          'More Features',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: palette.accent,
          ),
        ),
        const SizedBox(height: 18),
        ...items.map(
          (item) => Card(
            color: palette.card,
            elevation: 0,
            child: ListTile(
              leading: Icon(item[1] as IconData, color: palette.accent),
              title: Text(item[0] as String),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                switch (item[0] as String) {
                  case 'Settings':
                    showThemeSettings();
                    break;
                  case 'Trash':
                    _openTrash();
                    break;
                  case 'Exit App':
                    _confirmExit();
                    break;
                  default:
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${item[0]} is coming in a later phase.',
                        ),
                      ),
                    );
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'MyMoney • Educational Purpose Only\\n'
            'Developer: MyMoney Contributor',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }"""

source = source[:start] + new_method + source[end:]
main_path.write_text(source, encoding="utf-8")
print("Updated lib/main.dart: Trash + Exit App navigation added.")
print("Make sure trash_screen.dart is saved at lib/screens/trash_screen.dart.")
