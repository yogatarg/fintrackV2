// lib/presentation/screens/wallet/wallet_form_screen.dart

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../providers/wallet_provider.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';

const List<String> kWalletTypes = ['cash', 'bank', 'e-wallet', 'investment'];

const Map<String, String> kWalletTypeLabels = {
  'cash': 'Tunai',
  'bank': 'Bank',
  'e-wallet': 'E-Wallet',
  'investment': 'Investasi',
};

const Map<String, IconData> kWalletIcons = {
  'wallet': Icons.account_balance_wallet,
  'bank': Icons.account_balance,
  'cash': Icons.payments,
  'card': Icons.credit_card,
  'trending-up': Icons.trending_up,
  'savings': Icons.savings,
};

const List<String> kWalletColors = [
  '#3FB950',
  '#58A6FF',
  '#F85149',
  '#D29922',
  '#B57BED',
  '#E8825A',
  '#5BC8D5',
  '#E87BA0',
];

Color colorFromHex(String hex) {
  final value = int.parse(hex.replaceFirst('#', ''), radix: 16);
  return Color(0xFF000000 | value);
}

class WalletFormScreen extends ConsumerStatefulWidget {
  final Wallet? wallet;

  const WalletFormScreen({super.key, this.wallet});

  @override
  ConsumerState<WalletFormScreen> createState() => _WalletFormScreenState();
}

class _WalletFormScreenState extends ConsumerState<WalletFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _type;
  late String _icon;
  late String _color;
  bool _isSaving = false;

  bool get _isEdit => widget.wallet != null;

  @override
  void initState() {
    super.initState();
    final wallet = widget.wallet;
    _nameController = TextEditingController(text: wallet?.name ?? '');
    _type = wallet?.type ?? kWalletTypes.first;
    _icon = wallet?.icon ?? kWalletIcons.keys.first;
    _color = wallet?.color ?? kWalletColors.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final notifier = ref.read(walletProvider.notifier);
    final name = _nameController.text.trim();

    final bool success;
    if (_isEdit) {
      success = await notifier.update(
        widget.wallet!.id,
        WalletsCompanion(
          name: Value(name),
          type: Value(_type),
          icon: Value(_icon),
          color: Value(_color),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } else {
      success = await notifier.create(
        WalletsCompanion.insert(
          name: name,
          type: _type,
          icon: Value(_icon),
          color: Value(_color),
        ),
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.of(context).pop();
    } else {
      final error = ref.read(walletProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.expense,
          content:
              Text('Gagal menyimpan wallet${error != null ? ': $error' : ''}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Wallet' : 'Tambah Wallet'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            CustomTextField(
              controller: _nameController,
              label: 'Nama Wallet',
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Nama wajib diisi'
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('Tipe', style: AppTextStyles.sectionTitle),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              children: kWalletTypes.map((type) {
                final selected = _type == type;
                return ChoiceChip(
                  label: Text(kWalletTypeLabels[type]!),
                  selected: selected,
                  onSelected: (_) => setState(() => _type = type),
                  selectedColor: AppColors.primary.withValues(alpha: 0.2),
                  backgroundColor: AppColors.elevated,
                  labelStyle: TextStyle(
                    color: selected ? AppColors.primary : AppColors.textPrimary,
                    fontSize: 13,
                  ),
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.border,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('Icon', style: AppTextStyles.sectionTitle),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: kWalletIcons.entries.map((entry) {
                final selected = _icon == entry.key;
                return GestureDetector(
                  onTap: () => setState(() => _icon = entry.key),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.15)
                          : AppColors.elevated,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Icon(
                      entry.value,
                      color: selected ? AppColors.primary : AppColors.textMuted,
                      size: 20,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('Warna', style: AppTextStyles.sectionTitle),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: kWalletColors.map((hex) {
                final selected = _color == hex;
                return GestureDetector(
                  onTap: () => setState(() => _color = hex),
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colorFromHex(hex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? AppColors.textPrimary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check,
                            color: Colors.black,
                            size: 18,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.xl),
            CustomButton(
              label: _isEdit ? 'Simpan Perubahan' : 'Tambah Wallet',
              isLoading: _isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
