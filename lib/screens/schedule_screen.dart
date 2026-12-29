import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/glow_ui.dart';

/// Schedule management for accounts with the `spesialis` role.
///
/// Jadwal milik akun yang sedang login diambil dari `GET /api/mobile/schedules`.
/// Ubah/hapus dapat dilakukan dengan memilih jadwal dari daftar.
class ScheduleManager extends StatefulWidget {
  const ScheduleManager({required this.api, super.key});

  final GlowinApi api;

  @override
  State<ScheduleManager> createState() => _ScheduleManagerState();
}

class _ScheduleManagerState extends State<ScheduleManager> {
  List<Map<String, dynamic>> _schedules = [];
  bool _isLoading = true;
  String? _error;
  DateTime? _date;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  final _priceController = TextEditingController();
  final _idController = TextEditingController();
  final _updatePriceController = TextEditingController();
  DateTime? _updateDate;
  TimeOfDay? _updateStart;
  TimeOfDay? _updateEnd;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final items = await widget.api.getMobileSchedules();
      if (!mounted) return;
      setState(() {
        _schedules = items;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _priceController.dispose();
    _idController.dispose();
    _updatePriceController.dispose();
    super.dispose();
  }

  // Laravel validates `available_date` as Y-m-d and times as H:i.
  static String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  static String _formatTime(TimeOfDay time) => '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Future<DateTime?> _pickDate(DateTime? initial) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay? initial) async {
    return showTimePicker(context: context, initialTime: initial ?? TimeOfDay.now());
  }

  bool _hasValidRange(TimeOfDay? start, TimeOfDay? end) {
    if (start == null || end == null) return false;
    final startMinutes = start.hour * 60 + start.minute;
    return end.hour * 60 + end.minute > startMinutes;
  }

  void _setMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? GlowColors.danger : GlowColors.textPrimary,
        ),
      );
  }

  Future<void> _save() async {
    final date = _date;
    if (date == null || !_hasValidRange(_startTime, _endTime)) {
      _setMessage('Tanggal wajib diisi dan jam selesai harus setelah jam mulai.', isError: true);
      return;
    }
    final priceText = _priceController.text.trim();
    int? price;
    if (priceText.isNotEmpty) {
      price = int.tryParse(priceText);
      if (price == null || price < 0) {
        _setMessage('Harga harus berupa angka 0 atau lebih.', isError: true);
        return;
      }
    }
    setState(() => _isSaving = true);
    try {
      final response = await widget.api.createSchedule(
        availableDate: _formatDate(date),
        startTime: _formatTime(_startTime!),
        endTime: _formatTime(_endTime!),
        priceAmount: price,
      );
      final created = response['data'];
      final id = created is Map ? created['id'] : null;
      _setMessage('Jadwal berhasil dibuat${id == null ? '' : ' (ID $id)'}.');
      _priceController.clear();
      await _load();
    } on ApiException catch (error) {
      _setMessage(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _update() async {
    final id = int.tryParse(_idController.text.trim());
    if (id == null) {
      _setMessage('ID jadwal wajib diisi.', isError: true);
      return;
    }
    final priceText = _updatePriceController.text.trim();
    if (priceText.isNotEmpty && int.tryParse(priceText) == null) {
      _setMessage('Harga harus berupa angka.', isError: true);
      return;
    }
    final hasStart = _updateStart != null;
    final hasEnd = _updateEnd != null;
    if (hasStart != hasEnd || (hasStart && !_hasValidRange(_updateStart, _updateEnd))) {
      _setMessage('Isi jam mulai dan jam selesai, dengan jam selesai setelah jam mulai.', isError: true);
      return;
    }
    setState(() => _isSaving = true);
    try {
      await widget.api.updateSchedule(
        id: id,
        availableDate: _updateDate == null ? null : _formatDate(_updateDate!),
        startTime: _updateStart == null ? null : _formatTime(_updateStart!),
        endTime: _updateEnd == null ? null : _formatTime(_updateEnd!),
        priceAmount: priceText.isEmpty ? null : int.parse(priceText),
      );
      _setMessage('Jadwal diperbarui.');
      _idController.clear();
      _updatePriceController.clear();
    } on ApiException catch (error) {
      _setMessage(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final id = int.tryParse(_idController.text.trim());
    if (id == null) {
      _setMessage('ID jadwal wajib diisi.', isError: true);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus jadwal #$id?'),
        content: const Text('Jadwal yang sudah memiliki booking tidak dapat dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: GlowColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteSchedule(id);
      _setMessage('Jadwal dihapus.');
      _idController.clear();
      await _load();
    } on ApiException catch (error) {
      _setMessage(error.message, isError: true);
    }
  }

  void _selectForEdit(Map<String, dynamic> schedule) {
    final id = int.tryParse('${schedule['id']}');
    if (id == null) return;
    _idController.text = '$id';
    final dateText = schedule['available_date']?.toString();
    if (dateText != null && dateText.isNotEmpty) {
      final parsed = DateTime.tryParse(dateText);
      if (parsed != null) _updateDate = parsed;
    }
    final startText = schedule['start_time']?.toString();
    if (startText != null && startText.contains(':')) {
      final parts = startText.split(':');
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour != null && minute != null) _updateStart = TimeOfDay(hour: hour, minute: minute);
    }
    final endText = schedule['end_time']?.toString();
    if (endText != null && endText.contains(':')) {
      final parts = endText.split(':');
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour != null && minute != null) _updateEnd = TimeOfDay(hour: hour, minute: minute);
    }
    final price = schedule['price_amount'];
    _updatePriceController.text = price == null ? '' : '$price';
    setState(() {});
    _setMessage('Jadwal #$id dipilih untuk diubah.');
  }

  Widget _dateField(String label, DateTime? value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, suffixText: value == null ? null : _formatDate(value)),
        child: Text(
          value == null ? 'Pilih tanggal' : _formatDate(value),
          style: TextStyle(
            fontFamily: GlowText.fontFamily,
            fontSize: 14,
            color: value == null ? GlowColors.textTertiary : GlowColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _timeField(String label, TimeOfDay? value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, suffixText: value == null ? null : _formatTime(value)),
        child: Text(
          value == null ? 'Pilih jam' : _formatTime(value),
          style: TextStyle(
            fontFamily: GlowText.fontFamily,
            fontSize: 14,
            color: value == null ? GlowColors.textTertiary : GlowColors.textPrimary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // `.schedule-form-card` di Laravel
        GlowCard(
          margin: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Tambah Jadwal', style: GlowText.sectionTitle),
              const SizedBox(height: 8),
              const Text(
                'Buat jadwal baru, lalu pilih jadwal pada daftar di bawah untuk mengubah atau menghapus.',
                style: TextStyle(fontFamily: GlowText.fontFamily, fontSize: 12.5, color: GlowColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 14),
              _dateField('Tanggal', _date, () async {
                final picked = await _pickDate(_date);
                if (picked != null && mounted) setState(() => _date = picked);
              }),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _timeField('Jam Mulai', _startTime, () async {
                      final picked = await _pickTime(_startTime);
                      if (picked != null && mounted) setState(() => _startTime = picked);
                    }),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _timeField('Jam Selesai', _endTime, () async {
                      final picked = await _pickTime(_endTime);
                      if (picked != null && mounted) setState(() => _endTime = picked);
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga (Rp, opsional)'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(_isSaving ? 'Menyimpan...' : 'Tambah'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Text('Ubah / Hapus Jadwal', style: GlowText.sectionTitle),
        ),
        GlowCard(
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _idController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ID jadwal'),
              ),
              const SizedBox(height: 12),
              _dateField('Tanggal baru (opsional)', _updateDate, () async {
                final picked = await _pickDate(_updateDate);
                if (picked != null && mounted) setState(() => _updateDate = picked);
              }),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _timeField('Jam mulai baru', _updateStart, () async {
                      final picked = await _pickTime(_updateStart);
                      if (picked != null && mounted) setState(() => _updateStart = picked);
                    }),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _timeField('Jam selesai baru', _updateEnd, () async {
                      final picked = await _pickTime(_updateEnd);
                      if (picked != null && mounted) setState(() => _updateEnd = picked);
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _updatePriceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga baru (opsional)'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _isSaving ? null : _update,
                      child: const Text('Simpan perubahan'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving ? null : _delete,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GlowColors.danger,
                        side: const BorderSide(color: GlowColors.danger, width: 1.5),
                      ),
                      child: const Text('Hapus'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      const SizedBox(height: 12),
    const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Text('Jadwal Saya', style: GlowText.sectionTitle),
    ),
    if (_isLoading)
      const Center(child: CircularProgressIndicator())
    else if (_error != null)
      GlowError(message: _error!, onRetry: _load)
    else if (_schedules.isEmpty)
      const Text('Belum ada jadwal.')
    else
      for (final s in _schedules)
        Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            onTap: () => _selectForEdit(s),
            title: Text('${s['available_date']} · ${s['start_time']} - ${s['end_time']}'),
            subtitle: Text('Harga: ${s['price_amount']} · Status: ${s['status']}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: GlowColors.textSecondary),
                  onPressed: () => _selectForEdit(s),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: GlowColors.danger),
                  onPressed: () async {
                    final id = int.tryParse('${s['id']}');
                    if (id == null) return;
                    _idController.text = '$id';
                    await _delete();
                  },
                ),
              ],
            ),
          ),
        ),
  ],
);
  }
}
