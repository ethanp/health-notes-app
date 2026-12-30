import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A free-text field that takes no room until there is something to write.
///
/// [builder] gets a null `noteField` while the note is empty and unfocused, and
/// lays out its own way in, which calls `startWriting` to build the field with
/// the keyboard up. Left empty, the field folds away again.
class const FoldingNoteField({
  required final TextEditingController controller,
  required final InputDecoration decoration,
  required final int minLines,
  required final Widget Function(Widget? noteField, VoidCallback startWriting)
  builder,
  final ValueChanged<String>? onChanged,
}) extends StatefulWidget {
  @override
  State<FoldingNoteField> createState() => _FoldingNoteFieldState();
}

class _FoldingNoteFieldState() extends State<FoldingNoteField> {
  final _writingFocus = FocusNode();
  bool _isWriting = false;

  @override
  void initState() {
    super.initState();
    _writingFocus.addListener(_followWritingFocus);
  }

  @override
  void dispose() {
    _writingFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isFolded = !_isWriting && widget.controller.text.isEmpty;
    return widget.builder(isFolded ? null : _buildField(), _startWriting);
  }

  Widget _buildField() {
    return TextField(
      controller: widget.controller,
      focusNode: _writingFocus,
      style: EText.body.medium,
      minLines: widget.minLines,
      maxLines: null,
      decoration: widget.decoration,
      onChanged: widget.onChanged,
      // iOS keeps the keyboard up on a tap elsewhere; an untouched field
      // should fold away again instead.
      onTapUpOutside: (_) {
        if (widget.controller.text.isEmpty) _writingFocus.unfocus();
      },
    );
  }

  void _startWriting() {
    setState(() => _isWriting = true);
    // The field is not built yet; the node takes focus once it is.
    _writingFocus.requestFocus();
  }

  /// Also holds the field open while its last character is being erased.
  void _followWritingFocus() {
    setState(() => _isWriting = _writingFocus.hasFocus);
  }
}
