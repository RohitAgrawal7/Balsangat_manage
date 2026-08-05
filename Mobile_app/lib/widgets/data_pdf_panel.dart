import 'package:flutter/material.dart';

import '../models/data_pdf_entry.dart';
import '../theme/app_theme.dart';

class DataPdfPanel extends StatefulWidget {
  const DataPdfPanel({
    super.key,
    required this.title,
    required this.entries,
    required this.onExport,
  });

  final String title;
  final List<DataPdfEntry> entries;
  final void Function(DataPdfEntry entry) onExport;

  @override
  State<DataPdfPanel> createState() => _DataPdfPanelState();
}

class _DataPdfPanelState extends State<DataPdfPanel> {
  bool _panelExpanded = false;
  String? _expandedId;
  final List<DataPdfEntry> _customEntries = [];
  bool _showAddForm = false;
  final _nameController = TextEditingController();
  final _topicController = TextEditingController();

  List<DataPdfEntry> get _allEntries => [...widget.entries, ..._customEntries];

  @override
  void dispose() {
    _nameController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  void _addEntry() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() {
      _customEntries.add(DataPdfEntry(
        id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        topics: _topicController.text.trim().isEmpty ? [] : [_topicController.text.trim()],
        isCustom: true,
      ));
      _nameController.clear();
      _topicController.clear();
      _showAddForm = false;
    });
  }

  void _togglePanel() {
    setState(() {
      _panelExpanded = !_panelExpanded;
      // Reset transient UI state whenever the dropdown closes so it
      // reopens fresh next time instead of showing a stale add-form.
      if (!_panelExpanded) {
        _showAddForm = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final entryCount = _allEntries.length;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(entryCount),
          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: _panelExpanded
                  ? _buildExpandedContent()
                  : const SizedBox(width: double.infinity, height: 0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(int entryCount) {
    return InkWell(
      onTap: _togglePanel,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            const Icon(Icons.picture_as_pdf, color: AppTheme.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primary),
                  ),
                  Text(
                    _panelExpanded
                        ? 'Tap name for topics • Export from details'
                        : 'Tap to view $entryCount report${entryCount == 1 ? '' : 's'}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$entryCount',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.accent),
              ),
            ),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: _panelExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandedContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FilledButton.icon(
                onPressed: () => setState(() => _showAddForm = !_showAddForm),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add More'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ],
          ),
        ),
        if (_showAddForm)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'PDF name (required)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _topicController,
                  decoration: const InputDecoration(
                    labelText: 'Topic (optional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilledButton(onPressed: _addEntry, child: const Text('Save')),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => setState(() {
                        _showAddForm = false;
                        _nameController.clear();
                        _topicController.clear();
                      }),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        if (_allEntries.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: Text('No PDF reports yet', style: TextStyle(color: Colors.grey))),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            itemCount: _allEntries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 4),
            itemBuilder: (context, index) {
              final entry = _allEntries[index];
              final isOpen = _expandedId == entry.id;

              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  children: [
                    ListTile(
                      onTap: () => setState(() => _expandedId = isOpen ? null : entry.id),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.picture_as_pdf, color: Colors.red.shade700, size: 20),
                      ),
                      title: Text(entry.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      trailing: Icon(isOpen ? Icons.expand_less : Icons.expand_more, color: Colors.grey),
                    ),
                    if (isOpen)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (entry.description != null)
                              Text(entry.description!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 8),
                            const Text('TOPICS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                            if (entry.topics.isEmpty)
                              const Text('No topics recorded', style: TextStyle(fontSize: 12, color: Colors.grey))
                            else
                              ...entry.topics.map((t) => Text('• $t', style: const TextStyle(fontSize: 13))),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                FilledButton.icon(
                                  onPressed: () => widget.onExport(entry),
                                  icon: const Icon(Icons.download, size: 18),
                                  label: const Text('Export PDF'),
                                  style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
                                ),
                                if (entry.isCustom) ...[
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: () => setState(() {
                                      _customEntries.removeWhere((e) => e.id == entry.id);
                                      if (_expandedId == entry.id) _expandedId = null;
                                    }),
                                    icon: const Icon(Icons.close, size: 16),
                                    label: const Text('Remove'),
                                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}