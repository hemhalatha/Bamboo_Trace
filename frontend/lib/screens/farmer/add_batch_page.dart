import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/bamboo_types.dart';
import '../../services/api_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/profile_completion_guard.dart';
import '../../widgets/image_picker_field.dart';

class AddBatchPage extends StatefulWidget {
  const AddBatchPage({super.key});

  @override
  State<AddBatchPage> createState() => _AddBatchPageState();
}

class _AddBatchPageState extends State<AddBatchPage> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _quantityUnitController = TextEditingController(text: 'kg');
  final _priceController = TextEditingController();
  final _locationController = TextEditingController();
  final _availableFromDateController = TextEditingController();
  final _expectedHarvestDateController = TextEditingController();
  final ApiService apiService = ApiService();
  final ImagePicker _imagePicker = ImagePicker();
  String _selectedType = 'Other / Unknown';
  bool _availableNow = true;
  bool _isSaving = false;
  DateTime? _availableFromDate;
  DateTime? _expectedHarvestDate;
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;

  double? _parsePrice(String text) {
    final price = double.tryParse(text.trim());
    if (price == null || !price.isFinite || price < 0) return null;
    return price;
  }

  String _formatDisplayDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day-$month-${date.year}';
  }

  String _formatApiDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  Future<void> _pickDate({
    required DateTime? initialDate,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate ?? tomorrow,
      firstDate: tomorrow,
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (mounted && selectedDate != null) {
      onPicked(selectedDate);
    }
  }

  Future<void> _pickImage() async {
    final image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (image == null) return;
    final bytes = await image.readAsBytes();
    if (!mounted) return;
    setState(() {
      _selectedImage = image;
      _selectedImageBytes = bytes;
    });
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _quantityUnitController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _availableFromDateController.dispose();
    _expectedHarvestDateController.dispose();
    super.dispose();
  }

  Future<void> _saveBatch() async {
    if (!_formKey.currentState!.validate()) return;
    final profileComplete = await ensureProfileComplete(
      context,
      message: 'Please complete your profile before listing batches.',
    );
    if (!mounted || !profileComplete) return;

    setState(() => _isSaving = true);
    try {
      final imageUrl = _selectedImage == null
          ? null
          : await apiService.uploadImage(_selectedImage!);
      if (!mounted) return;
      final batch = await apiService.addBatch({
        'quantityAvailable': int.parse(_quantityController.text.trim()),
        'quantityUnit': _quantityUnitController.text.trim(),
        'location': _locationController.text.trim(),
        'type': _selectedType,
        if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        'availableNow': _availableNow,
        'status': _availableNow ? 'available' : 'upcoming',
        if (_priceController.text.trim().isNotEmpty)
          'price': double.parse(_priceController.text.trim()),
        if (!_availableNow && _availableFromDate != null)
          'availableFromDate': _formatApiDate(_availableFromDate!),
        if (!_availableNow && _expectedHarvestDate != null)
          'expectedHarvestDate': _formatApiDate(_expectedHarvestDate!),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Batch ${batch['batchId']} added')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      if (await handleProfileRequired(context, e)) return;
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = _quantityUnitController.text.trim();
    final quantity = int.tryParse(_quantityController.text.trim());
    final price = _parsePrice(_priceController.text);
    final total = quantity != null && quantity > 0 && price != null
        ? price * quantity
        : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Add Batch')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text('A batch ID will be assigned when you save.'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _quantityController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Quantity available',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Quantity is required';
                  }
                  if (int.tryParse(value) == null) {
                    return 'Enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _quantityUnitController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Quantity unit',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Unit is required'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _priceController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Price per ${unit.isEmpty ? 'unit' : unit} (₹)',
                  helperText:
                      'Optional. Enter the price for 1 ${unit.isEmpty ? 'unit' : unit}.',
                  helperMaxLines: 2,
                  border: const OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  if (_parsePrice(value) == null) {
                    return 'Enter a price of zero or more';
                  }
                  return null;
                },
              ),
              if (total != null && total.isFinite && unit.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Batch total: ₹${total.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Bamboo type',
                  border: OutlineInputBorder(),
                ),
                items: bambooTypeOptions
                    .map(
                      (type) =>
                          DropdownMenuItem(value: type, child: Text(type)),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedType = val!),
              ),
              const SizedBox(height: 16),
              ImagePickerField(
                label: 'Batch image',
                previewMaxWidth: 192,
                imageBytes: _selectedImageBytes,
                isBusy: _isSaving,
                onPick: _pickImage,
                onClear: () => setState(() {
                  _selectedImage = null;
                  _selectedImageBytes = null;
                }),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                value: _availableNow,
                onChanged: (value) => setState(() {
                  _availableNow = value;
                  if (value) {
                    _availableFromDate = null;
                    _expectedHarvestDate = null;
                    _availableFromDateController.clear();
                    _expectedHarvestDateController.clear();
                  }
                }),
                title: const Text('Available now'),
                subtitle: Text(
                  _availableNow
                      ? 'Artisans can buy immediately'
                      : 'List as upcoming material',
                ),
              ),
              if (!_availableNow) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _availableFromDateController,
                  decoration: InputDecoration(
                    labelText: 'Available from date (optional)',
                    hintText: 'dd-MM-yyyy',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () => _pickDate(
                        initialDate: _availableFromDate,
                        onPicked: (date) => setState(() {
                          _availableFromDate = date;
                          _availableFromDateController.text =
                              _formatDisplayDate(date);
                        }),
                      ),
                    ),
                  ),
                  readOnly: true,
                  onTap: () => _pickDate(
                    initialDate: _availableFromDate,
                    onPicked: (date) => setState(() {
                      _availableFromDate = date;
                      _availableFromDateController.text = _formatDisplayDate(
                        date,
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _expectedHarvestDateController,
                  decoration: InputDecoration(
                    labelText: 'Expected harvest date',
                    hintText: 'dd-MM-yyyy',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () => _pickDate(
                        initialDate: _expectedHarvestDate,
                        onPicked: (date) => setState(() {
                          _expectedHarvestDate = date;
                          _expectedHarvestDateController.text =
                              _formatDisplayDate(date);
                        }),
                      ),
                    ),
                  ),
                  readOnly: true,
                  onTap: () => _pickDate(
                    initialDate: _expectedHarvestDate,
                    onPicked: (date) => setState(() {
                      _expectedHarvestDate = date;
                      _expectedHarvestDateController.text = _formatDisplayDate(
                        date,
                      );
                    }),
                  ),
                  validator: (value) {
                    if (_availableNow) return null;
                    if (_expectedHarvestDate == null &&
                        _availableFromDate == null) {
                      return 'Provide harvest date or available from date';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Location is required'
                    : null,
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _isSaving ? null : _saveBatch,
                  child: Text(_isSaving ? 'Adding...' : 'Add Batch'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
