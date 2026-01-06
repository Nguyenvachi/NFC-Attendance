import 'package:flutter/material.dart';

/// File con của: lib/screens/**
/// Widget dùng chung: Search field chuẩn theo Theme (giữ đúng UX: bo tròn, icon search).
class AppSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final EdgeInsetsGeometry? padding;

  const AppSearchField({
    super.key,
    required this.controller,
    this.hintText = 'Tìm kiếm...',
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.all(16.0),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: const Icon(Icons.search),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 0,
            horizontal: 20,
          ),
        ),
      ),
    );
  }
}
