import 'package:flutter/material.dart';

class LoadMoreButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;
  const LoadMoreButton({super.key, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: loading ? null : onTap,
        child: loading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('Load more'),
      ),
    );
  }
}
