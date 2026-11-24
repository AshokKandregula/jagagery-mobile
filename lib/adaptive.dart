import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'theme.dart';

class PlatformScope extends InheritedWidget {
  const PlatformScope({
    super.key,
    required this.platform,
    required super.child,
  });

  final TargetPlatform platform;

  static TargetPlatform of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlatformScope>()?.platform ??
      defaultTargetPlatform;

  @override
  bool updateShouldNotify(PlatformScope oldWidget) =>
      platform != oldWidget.platform;
}

bool usesCupertino(BuildContext context) =>
    PlatformScope.of(context) == TargetPlatform.iOS;

Future<T?> adaptivePush<T>(BuildContext context, Widget page) {
  final route = usesCupertino(context)
      ? CupertinoPageRoute<T>(builder: (_) => page)
      : MaterialPageRoute<T>(builder: (_) => page);
  return Navigator.of(context).push<T>(route);
}

Future<T?> adaptiveReplace<T, TO>(BuildContext context, Widget page) {
  final route = usesCupertino(context)
      ? CupertinoPageRoute<T>(builder: (_) => page)
      : MaterialPageRoute<T>(builder: (_) => page);
  return Navigator.of(context).pushReplacement<T, TO>(route);
}

class AdaptivePage extends StatelessWidget {
  const AdaptivePage({
    super.key,
    required this.title,
    required this.child,
    this.bottom,
    this.automaticallyImplyLeading = true,
  });

  final String title;
  final Widget child;
  final Widget? bottom;
  final bool automaticallyImplyLeading;

  @override
  Widget build(BuildContext context) {
    if (usesCupertino(context)) {
      return CupertinoPageScaffold(
        backgroundColor: kPaper,
        navigationBar: CupertinoNavigationBar(
          middle: Text(title),
          automaticallyImplyLeading: automaticallyImplyLeading,
          backgroundColor: kPaper.withValues(alpha: .92),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(child: child),
              if (bottom != null) bottom!,
            ],
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: kPaper,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: kJaggery,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: automaticallyImplyLeading,
      ),
      body: child,
      bottomNavigationBar: bottom,
    );
  }
}

class AdaptivePrimaryButton extends StatelessWidget {
  const AdaptivePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    if (usesCupertino(context)) {
      return SizedBox(
        width: double.infinity,
        child: CupertinoButton.filled(
          onPressed: onPressed,
          disabledColor: kInkSoft.withValues(alpha: .25),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final style = FilledButton.styleFrom(backgroundColor: kJaggery);
    return SizedBox(
      width: double.infinity,
      child: icon == null
          ? FilledButton(
              style: style,
              onPressed: onPressed,
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            )
          : FilledButton.icon(
              style: style,
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
    );
  }
}

class AdaptiveField extends StatelessWidget {
  const AdaptiveField({
    super.key,
    required this.controller,
    required this.label,
    this.placeholder,
    this.keyboardType,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? placeholder;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (usesCupertino(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: kInkSoft)),
          const SizedBox(height: 6),
          CupertinoTextField(
            controller: controller,
            placeholder: placeholder,
            keyboardType: keyboardType,
            onChanged: onChanged,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CupertinoColors.white,
              border: Border.all(color: const Color(0xFFD8CCBC)),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ],
      );
    }
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: placeholder,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class AdaptiveProgress extends StatelessWidget {
  const AdaptiveProgress({super.key});

  @override
  Widget build(BuildContext context) => usesCupertino(context)
      ? const CupertinoActivityIndicator()
      : const CircularProgressIndicator();
}
