import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/providers/main_nav_provider.dart';

/// Navigates back one step in the active stack/shell without ever exiting the app
/// unexpectedly from a sub-screen.
void navigateBackOrHome(BuildContext context) {
  final goRouter = GoRouter.maybeOf(context);
  if (goRouter != null && goRouter.canPop()) {
    goRouter.pop();
    return;
  }
  final navigator = Navigator.maybeOf(context);
  if (navigator != null && navigator.canPop()) {
    navigator.pop();
    return;
  }
  try {
    final container = ProviderScope.containerOf(context, listen: false);
    if (DesktopResponsive.isDesktopMode(context)) {
      if (container.read(desktopNavProvider.notifier).goBack()) return;
    } else {
      if (container.read(mainNavProvider) != 0) {
        container.read(mainNavProvider.notifier).state = 0;
        return;
      }
    }
  } catch (_) {}
  goRouter?.go(AppRoutes.home);
}

/// Executive curved gradient header that sizes naturally with SafeArea
/// and never clips or overflows on notched/tall devices.
class AppCurvedHeader extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget? titleWidget;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final Widget? bottom;
  final EdgeInsetsGeometry padding;

  const AppCurvedHeader({
    super.key,
    this.title,
    this.subtitle,
    this.titleWidget,
    this.showBack = false,
    this.onBack,
    this.actions,
    this.bottom,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 20),
  });

  @override
  Widget build(BuildContext context) {
    final canPop = showBack ||
        (GoRouter.maybeOf(context)?.canPop() ?? false) ||
        Navigator.canPop(context);

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.primaryDark,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle geometric decorative circles
          Positioned(
            top: -36,
            right: -28,
            child: Container(
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            bottom: -48,
            left: -24,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.04),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (canPop || (actions != null && actions!.isNotEmpty) || titleWidget == null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (canPop) ...[
                          _HeaderIconButton(
                            icon: Icons.arrow_back_ios_new_rounded,
                            onTap: onBack ?? () => navigateBackOrHome(context),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: titleWidget ??
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (title != null)
                                    Text(
                                      title!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  if (subtitle != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      subtitle!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        color: Colors.white.withValues(alpha: 0.85),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                        ),
                        if (actions != null && actions!.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          ...actions!,
                        ],
                      ],
                    )
                  else
                    titleWidget!,
                  if (bottom != null) ...[
                    const SizedBox(height: 16),
                    bottom!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}

/// Reusable circular/rounded translucent header button for utility actions.
class AppHeaderActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool showBadge;

  const AppHeaderActionButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              if (showBadge)
                Positioned(
                  top: 9,
                  right: 9,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.warningColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.primaryDark, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Consistent elevated white card with subtle border and brand-tinted shadow.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double borderRadius;
  final Color? borderColor;
  final Color? backgroundColor;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.borderRadius = AppTheme.cardRadius,
    this.borderColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? AppTheme.lightBorder, width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: onTap != null
            ? InkWell(
                borderRadius: BorderRadius.circular(borderRadius),
                onTap: onTap,
                child: Padding(
                  padding: padding ?? const EdgeInsets.all(16),
                  child: child,
                ),
              )
            : Padding(
                padding: padding ?? const EdgeInsets.all(16),
                child: child,
              ),
      ),
    );
  }
}

/// Crisp white search bar designed for placement inside headers or page tops.
class AppSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool hasText;
  final Widget? trailing;

  const AppSearchBar({
    super.key,
    this.controller,
    required this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.hasText = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.brand100, width: 1),
        boxShadow: AppTheme.floatingShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              style: GoogleFonts.inter(
                color: AppTheme.inkPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: GoogleFonts.inter(
                  color: AppTheme.inkMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppTheme.primaryDark,
                  size: 20,
                ),
                suffixIcon: hasText
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, color: AppTheme.inkMuted, size: 18),
                        onPressed: () {
                          controller?.clear();
                          onClear?.call();
                        },
                      )
                    : null,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
          ),
          if (trailing != null) ...[
            Container(width: 1, height: 24, color: AppTheme.lightBorder),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Compact pill badge with optional leading icon or status dot.
class AppStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool showDot;

  const AppStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.22), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: color,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Consistent section header with title, optional subtitle, and trailing widget.
class AppSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.inkPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppTheme.inkMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Polished empty state with soft circular icon container and optional CTA.
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.brand100, width: 1.5),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Icon(icon, size: 34, color: AppTheme.primaryColor.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkPrimary,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  color: AppTheme.inkMuted,
                  height: 1.45,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Polished error card with retry button.
class AppErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  const AppErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Retry',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.error_outline_rounded, color: AppTheme.errorColor, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.inkPrimary,
                  height: 1.4,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(retryLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shimmer loading skeleton for card lists.
class AppListShimmer extends StatelessWidget {
  final int itemCount;
  final double cardHeight;

  const AppListShimmer({
    super.key,
    this.itemCount = 6,
    this.cardHeight = 84,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppTheme.brand100.withValues(alpha: 0.7),
      highlightColor: Colors.white,
      child: ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        itemBuilder: (_, _) => Container(
          height: cardHeight,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          ),
        ),
      ),
    );
  }
}

class _DropdownChevronBadge extends StatelessWidget {
  const _DropdownChevronBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppTheme.brand50,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Icon(
        Icons.keyboard_arrow_down_rounded,
        color: AppTheme.primaryDark,
        size: 18,
      ),
    );
  }
}

/// Consistently themed dropdown form field matching AppTheme colors & borders.
class AppDropdownField<T> extends StatelessWidget {
  final T? initialValue;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final FormFieldSetter<T>? onSaved;
  final FormFieldValidator<T>? validator;
  final String? labelText;
  final Widget? hint;
  final Widget? prefixIcon;

  const AppDropdownField({
    super.key,
    this.initialValue,
    required this.items,
    required this.onChanged,
    this.onSaved,
    this.validator,
    this.labelText,
    this.hint,
    this.prefixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: initialValue,
      isExpanded: true,
      icon: const _DropdownChevronBadge(),
      dropdownColor: AppTheme.lightSurface,
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      menuMaxHeight: 340,
      style: GoogleFonts.inter(
        color: AppTheme.inkPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: labelText,
        prefixIcon: prefixIcon != null
            ? IconTheme.merge(
                data: const IconThemeData(color: AppTheme.primaryDark, size: 20),
                child: prefixIcon!,
              )
            : null,
        filled: true,
        fillColor: AppTheme.surfaceSubtle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.brand200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.brand200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.6),
        ),
      ),
      hint: hint,
      items: items,
      onChanged: onChanged,
      onSaved: onSaved,
      validator: validator,
    );
  }
}

/// Consistently themed compact dropdown for filter bars and toolbars.
class AppDropdown<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final Widget? hint;
  final Widget? prefixIcon;
  final double height;
  final Color backgroundColor;
  final Color borderColor;
  final double borderRadius;
  final double menuMaxHeight;
  final bool isExpanded;
  final bool isDense;

  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.prefixIcon,
    this.height = 44,
    this.backgroundColor = AppTheme.lightSurface,
    this.borderColor = AppTheme.brand200,
    this.borderRadius = 12,
    this.menuMaxHeight = 340,
    this.isExpanded = true,
    this.isDense = false,
  });

  @override
  Widget build(BuildContext context) {
    final dropdown = DropdownButton<T>(
      value: value,
      hint: hint,
      isExpanded: isExpanded,
      isDense: isDense,
      icon: const _DropdownChevronBadge(),
      dropdownColor: AppTheme.lightSurface,
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      menuMaxHeight: menuMaxHeight,
      style: GoogleFonts.inter(
        color: AppTheme.inkPrimary,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      items: items,
      onChanged: onChanged,
    );

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor),
      ),
      child: DropdownButtonHideUnderline(
        child: Row(
          children: [
            if (prefixIcon != null) ...[
              IconTheme.merge(
                data: const IconThemeData(color: AppTheme.primaryDark, size: 17),
                child: prefixIcon!,
              ),
              const SizedBox(width: 8),
            ],
            if (isExpanded) Expanded(child: dropdown) else Flexible(child: dropdown),
          ],
        ),
      ),
    );
  }
}

/// Pure pill-shaped selectable filter chip matching AppTheme.
class AppFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const AppFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryDark : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppTheme.primaryDark : AppTheme.brand200,
              width: 1,
            ),
            boxShadow: selected ? AppTheme.cardShadow : null,
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: selected ? Colors.white : AppTheme.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Builds themed language PopupMenuItems with active selection checkmark.
List<PopupMenuEntry<String>> buildThemedLanguageMenuItems(
  AppLocalizations l10n,
  String currentCode, {
  bool showEnglishNames = false,
}) {
  final options = [
    ('en', l10n.language_english),
    ('hi', showEnglishNames ? '${l10n.language_hindi} (Hindi)' : l10n.language_hindi),
    ('mr', showEnglishNames ? '${l10n.language_marathi} (Marathi)' : l10n.language_marathi),
    ('ta', showEnglishNames ? '${l10n.language_tamil} (Tamil)' : l10n.language_tamil),
  ];

  return options.map((entry) {
    final code = entry.$1;
    final label = entry.$2;
    final selected = code == currentCode;
    return PopupMenuItem<String>(
      value: code,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppTheme.brand50 : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? AppTheme.primaryDark : AppTheme.inkPrimary,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_rounded,
                size: 16,
                color: AppTheme.primaryDark,
              ),
          ],
        ),
      ),
    );
  }).toList();
}
