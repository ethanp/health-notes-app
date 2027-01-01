import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/bothering/bothering_answer.dart';
import 'package:health/providers/sync_provider.dart';
import 'package:health/screens/add_health_note_screen.dart';
import 'package:health/screens/health_notes_home_page.dart';
import 'package:health/screens/library_screen.dart';
import 'package:health/screens/trends_screen.dart';

const _mainTabs = <EMainTab>[
  EMainTab(
    icon: Icons.description_outlined,
    label: 'Notes',
    screen: HealthNotesHomePage(),
  ),
  EMainTab(
    icon: Icons.menu_book_outlined,
    label: 'Library',
    screen: LibraryScreen(),
  ),
  EMainTab(
    icon: Icons.bar_chart_outlined,
    label: 'Trends',
    screen: TrendsScreen(),
  ),
];

/// The main tabs, with a full sync kicked off after the first frame.
class const HealthNotesHome() extends ConsumerStatefulWidget {
  @override
  ConsumerState<HealthNotesHome> createState() => _HealthNotesHomeState();
}

class _HealthNotesHomeState() extends ConsumerState<HealthNotesHome> {
  static const _addNoteQuickActionType = 'add_note';

  /// The address another app opens to ask "Anything bothering you?".
  static final _botheringLink = Uri.parse('healthnotes://bothering');

  late final SyncNotifier _syncNotifier;
  late final StreamSubscription<Uri> _openedLinks;
  final _showNotesTab = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _syncNotifier = ref.read(syncProvider.notifier);
    _registerAddNoteQuickAction();
    // Includes the link that launched the app.
    _openedLinks = AppLinks().uriLinkStream.listen(_openLink);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncNotifier.forceSyncAllData();
    });
  }

  @override
  void dispose() {
    _openedLinks.cancel();
    _showNotesTab.dispose();
    super.dispose();
  }

  void _openLink(Uri link) {
    if (link != _botheringLink || !mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _showNotesTab.value++;
    ref.read(botheringProvider.notifier).startListening();
  }

  /// The "Note" item (plus icon) on the app icon's long-press menu opens the Add
  /// Health Note form. Also fires on a cold launch from the menu.
  void _registerAddNoteQuickAction() {
    const QuickActions quickActions = QuickActions();
    quickActions.initialize((type) {
      if (type != _addNoteQuickActionType || !mounted) return;
      AddHealthNoteScreen.show(context);
    });
    quickActions.setShortcutItems(const [
      ShortcutItem(
        type: _addNoteQuickActionType,
        localizedTitle: 'Note',
        icon: 'AddNoteShortcutIcon',
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) =>
      EMainTabScreen(tabs: _mainTabs, returnToFirstTab: _showNotesTab);
}
