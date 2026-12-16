import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_theme.dart';

Future<Map<String, dynamic>?> showDummyPaymentCheckout({
  required BuildContext context,
  required String reference,
  required String paymentMethod,
  required int amount,
  required Future<Map<String, dynamic>?> Function() onCheckPayment,
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _DummyPaymentCheckout(
      reference: reference,
      paymentMethod: paymentMethod,
      amount: amount,
      onCheckPayment: onCheckPayment,
    ),
  );
}

class _DummyPaymentCheckout extends StatefulWidget {
  final String reference;
  final String paymentMethod;
  final int amount;
  final Future<Map<String, dynamic>?> Function() onCheckPayment;

  const _DummyPaymentCheckout({
    required this.reference,
    required this.paymentMethod,
    required this.amount,
    required this.onCheckPayment,
  });

  @override
  State<_DummyPaymentCheckout> createState() => _DummyPaymentCheckoutState();
}

class _DummyPaymentCheckoutState extends State<_DummyPaymentCheckout> {
  static const _checkoutDuration = Duration(minutes: 15);
  late DateTime _expiresAt;
  late Duration _remaining;
  Timer? _timer;
  bool _checking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _expiresAt = DateTime.now().add(_checkoutDuration);
    _remaining = _checkoutDuration;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = _expiresAt.difference(DateTime.now());
      if (!mounted) return;
      setState(() {
        _remaining = remaining.isNegative ? Duration.zero : remaining;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatAmount() {
    final value = widget.amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return 'Rp $value';
  }

  String get _countdown {
    final minutes = _remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  bool get _isQris => widget.paymentMethod.toLowerCase().contains('qris');
  bool get _isExpired => _remaining == Duration.zero;

  Future<void> _checkPayment() async {
    if (_checking || _isExpired) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final result = await widget.onCheckPayment();
      if (!mounted) return;
      if (result != null) {
        Navigator.of(context).pop(result);
        return;
      }
      setState(() {
        _checking = false;
        _error = 'Pembayaran belum terdeteksi. Coba cek kembali.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = 'Gagal mengecek pembayaran: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textMuted.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Selesaikan Pembayaran',
                style: TextStyle(
                  color: AppTheme.navyPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _formatAmount(),
                style: const TextStyle(
                  color: AppTheme.orangeAction,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.badgeSoftYellow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'MODE DEMO — tidak memproses uang sungguhan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.orangeAction,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.timer_outlined,
                      size: 18, color: AppTheme.navyPrimary),
                  const SizedBox(width: 6),
                  Text(
                    _isExpired
                        ? 'Waktu pembayaran habis'
                        : 'Berlaku $_countdown',
                    style: TextStyle(
                      color: _isExpired ? Colors.red : AppTheme.navyPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_isQris)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.textMuted.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    children: [
                      QrImageView(
                        data:
                            'PAWLIE-DEMO|${widget.reference}|${widget.amount}',
                        version: QrVersions.auto,
                        size: 190,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'QR referensi demo (bukan QRIS bank)',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.bgSoftBlueTop,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        widget.paymentMethod,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.navyPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        widget.reference,
                        style: const TextStyle(
                          color: AppTheme.navyPrimary,
                          fontSize: 18,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Nomor referensi demo, bukan nomor VA aktif',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isExpired || _checking ? null : _checkPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.navyPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: _checking
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Simulasikan Pembayaran Berhasil',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Bayar nanti'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
