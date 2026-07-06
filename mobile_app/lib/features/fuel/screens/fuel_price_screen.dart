import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/models/models.dart';

/// Yakıt fiyatı onay/düzenleme ekranı.
/// Hesaplama isteği göndermeden önce kullanıcı yakıt fiyatını
/// API'dan gelen değerle bırakabilir veya özel fiyat girebilir.
class FuelPriceScreen extends StatefulWidget {
  final LatLng origin;
  final LatLng destination;
  final UserVehicle vehicle;
  final bool roundTrip;

  const FuelPriceScreen({
    super.key,
    required this.origin,
    required this.destination,
    required this.vehicle,
    required this.roundTrip,
  });

  @override
  State<FuelPriceScreen> createState() => _FuelPriceScreenState();
}

class _FuelPriceScreenState extends State<FuelPriceScreen> {
  final _priceController = TextEditingController();
  bool _useCustomPrice = false;
  bool _calculating = false;

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yakıt Fiyatı')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bilgi kartı
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rota Bilgisi',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _InfoRow(Icons.my_location, 'Kalkış',
                      '${widget.origin.latitude.toStringAsFixed(4)}, ${widget.origin.longitude.toStringAsFixed(4)}'),
                  _InfoRow(Icons.location_pin, 'Varış',
                      '${widget.destination.latitude.toStringAsFixed(4)}, ${widget.destination.longitude.toStringAsFixed(4)}'),
                  _InfoRow(Icons.swap_horiz, 'Tip',
                      widget.roundTrip ? 'Gidiş-Dönüş' : 'Tek Yön'),
                  _InfoRow(Icons.local_gas_station, 'Yakıt',
                      _fuelLabel(widget.vehicle.activeFuelType)),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Özel fiyat seçeneği
            SwitchListTile(
              title: const Text('Özel Yakıt Fiyatı Gir'),
              subtitle: const Text('Kapalıysa güncel API fiyatı kullanılır'),
              value: _useCustomPrice,
              onChanged: (v) => setState(() => _useCustomPrice = v),
              activeColor: const Color(0xFF6C63FF),
              contentPadding: EdgeInsets.zero,
            ),
            if (_useCustomPrice) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _priceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Fiyat (₺)',
                  suffixText: widget.vehicle.activeFuelType == 'electric'
                      ? '₺/kWh'
                      : '₺/L',
                  prefixIcon:
                      const Icon(Icons.attach_money, color: Colors.white54),
                ),
              ),
            ],

            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _calculating ? null : _calculate,
                icon: _calculating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.calculate_outlined),
                label:
                    Text(_calculating ? 'Hesaplanıyor...' : 'Maliyeti Hesapla'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _calculate() async {
    setState(() => _calculating = true);
    // TODO: Faz 3'te OSRM hesaplama servisi buraya eklenecek
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hesaplama motoru Faz 3\'te eklenecek (OSRM)'),
          backgroundColor: Color(0xFF6C63FF),
        ),
      );
      setState(() => _calculating = false);
    }
  }

  String _fuelLabel(String t) {
    const map = {
      'diesel': 'Dizel',
      'petrol': 'Benzin',
      'lpg': 'LPG',
      'electric': 'Elektrik'
    };
    return map[t] ?? t;
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF6C63FF)),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
          Expanded(
            child: Text(value,
                style:
                    const TextStyle(color: Colors.white, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
