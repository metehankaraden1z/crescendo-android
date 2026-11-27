import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/tokens.dart';
import 'common.dart';

/// Loads [load] and shows the equaliser while waiting, an error with "Try again" if it fails, and
/// [builder] when it arrives. Pull down to refresh. Changing [reloadKey] loads again.
class AsyncPage<T> extends StatefulWidget {
  const AsyncPage({super.key, required this.load, required this.builder, this.loadingLabel, this.reloadKey, this.initial});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;
  final String? loadingLabel;
  final Object? reloadKey;

  /// Shown while the first load runs (e.g. the landing page without live data yet).
  final Widget? initial;

  @override
  State<AsyncPage<T>> createState() => _AsyncPageState<T>();
}

class _AsyncPageState<T> extends State<AsyncPage<T>> {
  T? _data;
  Object? _error;
  bool _loading = true;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(AsyncPage<T> old) {
    super.didUpdateWidget(old);
    if (old.reloadKey != widget.reloadKey) _reload(quiet: true);
  }

  Future<void> _reload({bool quiet = false}) async {
    final my = ++_seq;
    if (!quiet) {
      setState(() {
        _loading = _data == null;
        _error = null;
      });
    }
    try {
      final data = await widget.load();
      if (!mounted || my != _seq) return;
      setState(() {
        _data = data;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || my != _seq) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data != null) {
      return RefreshIndicator(
        color: CrColors.sticker,
        backgroundColor: CrColors.surface,
        onRefresh: () => _reload(quiet: true),
        child: widget.builder(context, data, () => _reload(quiet: true)),
      );
    }
    if (_error != null) {
      final message = _error is ApiException ? (_error as ApiException).message : 'Something went wrong.';
      return ErrorView(message: message, onRetry: _reload);
    }
    if (_loading && widget.initial != null) return widget.initial!;
    return EqLoader(label: widget.loadingLabel);
  }
}
