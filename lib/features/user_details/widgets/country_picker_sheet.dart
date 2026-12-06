import 'package:flutter/material.dart';

import '../../../core/data/country_codes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

Future<CountryCode?> showCountryPickerSheet(
  BuildContext context, {
  required CountryCode selected,
}) {
  return showModalBottomSheet<CountryCode>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CountryPickerSheet(selectedIso: selected.iso),
  );
}

class _CountryPickerSheet extends StatefulWidget {
  const _CountryPickerSheet({required this.selectedIso});

  final String selectedIso;

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<CountryCode> _filtered = allCountries;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    setState(() => _filtered = filterCountries(query));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return Container(
      height: maxHeight,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: theme.brightness == Brightness.dark
            ? const Border(top: BorderSide(color: AppColors.borderDark))
            : null,
      ),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: colors.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Select Country', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _searchController,
                  onChanged: _onSearch,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    hintText: 'Search country or dial code',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _filtered.isEmpty
                ? Center(
                    child: Text(
                      'No matching countries',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.only(
                      bottom: AppSpacing.md + MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount: _filtered.length,
                    itemBuilder: (context, index) {
                      final country = _filtered[index];
                      final isSelected = country.iso == widget.selectedIso;
                      return Semantics(
                        button: true,
                        selected: isSelected,
                        label: country.semanticsLabel,
                        child: ListTile(
                          minTileHeight: 52,
                          leading: Text(
                            country.flagEmoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                          title: Text(
                            country.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                country.dialCode,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: isSelected
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                              if (isSelected) ...[
                                const SizedBox(width: AppSpacing.xs),
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: colors.primary,
                                ),
                              ],
                            ],
                          ),
                          onTap: () => Navigator.of(context).pop(country),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
