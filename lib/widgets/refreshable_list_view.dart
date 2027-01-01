import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class const RefreshableListView<T>({
  required final Future<void> Function() onReloadRequested,
  required final List<T> items,
  required final Widget Function(T) itemBuilder,

  /// Scrolls above the first item.
  final Widget? header,
  final EdgeInsetsGeometry? padding = const EdgeInsets.all(ELayout.spaceLg),
  final ScrollController? controller,
  final bool? primary = true,
  final ScrollPhysics? physics = const AlwaysScrollableScrollPhysics(),
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EPullToRefresh(
      onRefresh: onReloadRequested,
      child: CustomScrollView(
        controller: controller,
        primary: primary,
        physics: physics,
        slivers: [
          SliverPadding(
            padding: _pagePadding(context),
            sliver: SliverMainAxisGroup(
              slivers: [
                if (header != null) SliverToBoxAdapter(child: header),
                sliverList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  EdgeInsets _pagePadding(BuildContext context) {
    final EdgeInsets resolved = (padding ?? EdgeInsets.zero).resolve(
      Directionality.of(context),
    );
    return resolved.plusBottomInset(context);
  }

  Widget sliverList() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => itemBuilder(items[index]),
        childCount: items.length,
      ),
    );
  }
}
