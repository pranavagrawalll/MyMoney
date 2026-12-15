from pathlib import Path

project = Path.home() / "Developer" / "mymoney"
main_file = project / "lib" / "main.dart"

if not main_file.exists():
    raise SystemExit(f"Could not find: {main_file}")

source = main_file.read_text()

replacements = [
    (
        "  int selectedIndex = 0;\n",
        "  int selectedIndex = 0;\n"
        "  double _sidebarWidth = 205;\n"
        "  static const double _minSidebarWidth = 170;\n"
        "  static const double _maxSidebarWidth = 340;\n",
        "sidebar state",
    ),
    (
        "    _loadFinanceData();\n  }\n\n  Future<void> _loadFinanceData() async {",
        "    _loadFinanceData();\n"
        "    _loadSidebarWidth();\n"
        "  }\n\n"
        "  Future<void> _loadSidebarWidth() async {\n"
        "    final prefs = await SharedPreferences.getInstance();\n"
        "    final savedWidth = prefs.getDouble('mymoney_sidebar_width');\n"
        "    if (!mounted || savedWidth == null) return;\n"
        "    setState(() {\n"
        "      _sidebarWidth = savedWidth.clamp(_minSidebarWidth, _maxSidebarWidth).toDouble();\n"
        "    });\n"
        "  }\n\n"
        "  Future<void> _saveSidebarWidth() async {\n"
        "    final prefs = await SharedPreferences.getInstance();\n"
        "    await prefs.setDouble('mymoney_sidebar_width', _sidebarWidth);\n"
        "  }\n\n"
        "  Future<void> _loadFinanceData() async {",
        "load and save sidebar width",
    ),
    (
        "                if (isDesktop) buildSideNavigation(),\n\n"
        "                Expanded(",
        "                if (isDesktop) ...[\n"
        "                  buildSideNavigation(),\n"
        "                  _buildSidebarResizeHandle(),\n"
        "                ],\n\n"
        "                Expanded(",
        "insert sidebar resize handle",
    ),
    (
        "                        child: Center(\n"
        "                          child: ConstrainedBox(\n"
        "                            constraints: const BoxConstraints(maxWidth: 1100),\n"
        "                            child: pages[selectedIndex],\n"
        "                          ),\n"
        "                        ),",
        "                        child: Align(\n"
        "                          alignment: Alignment.topCenter,\n"
        "                          child: ConstrainedBox(\n"
        "                            constraints: const BoxConstraints(maxWidth: 1100),\n"
        "                            child: SizedBox(\n"
        "                              width: double.infinity,\n"
        "                              child: pages[selectedIndex],\n"
        "                            ),\n"
        "                          ),\n"
        "                        ),",
        "align page content to top",
    ),
    (
        "  Widget buildSideNavigation() {\n"
        "    return Container(\n"
        "      width: 205,",
        "  Widget _buildSidebarResizeHandle() {\n"
        "    return MouseRegion(\n"
        "      cursor: SystemMouseCursors.resizeColumn,\n"
        "      child: GestureDetector(\n"
        "        behavior: HitTestBehavior.translucent,\n"
        "        onHorizontalDragUpdate: (details) {\n"
        "          setState(() {\n"
        "            _sidebarWidth = (_sidebarWidth + details.delta.dx)\n"
        "                .clamp(_minSidebarWidth, _maxSidebarWidth).toDouble();\n"
        "          });\n"
        "        },\n"
        "        onHorizontalDragEnd: (_) => _saveSidebarWidth(),\n"
        "        child: SizedBox(\n"
        "          width: 8,\n"
        "          child: Center(\n"
        "            child: Container(\n"
        "              width: 2,\n"
        "              color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.35),\n"
        "            ),\n"
        "          ),\n"
        "        ),\n"
        "      ),\n"
        "    );\n"
        "  }\n\n"
        "  Widget buildSideNavigation() {\n"
        "    return Container(\n"
        "      width: _sidebarWidth,",
        "add draggable sidebar",
    ),
]

missing = []
for old, new, label in replacements:
    count = source.count(old)
    if count != 1:
        missing.append(f"{label}: expected exactly 1 match, found {count}")
    else:
        source = source.replace(old, new, 1)

if missing:
    print("No changes were written because the source did not match safely:")
    print("\n".join(missing))
    raise SystemExit(1)

main_file.write_text(source)
print("Updated lib/main.dart successfully.")
print("Sidebar: draggable, width 170–340 px, saved between launches.")
print("Analysis and other page content: aligned to the top.")
print("\nNext run:")
print("  dart format lib/main.dart")
print("  flutter analyze")
print("  flutter test --concurrency=1")
print("  flutter run -d macos")
