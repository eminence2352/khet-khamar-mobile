import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/api_view.dart';
import '../../../core/config/api_config.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/natural_image.dart';
import '../../feed/providers/feed_provider.dart';
import '../widgets/listing_card.dart';

const listingCategories = [
  'crops',
  'livestock',
  'equipment',
  'supplies',
  'other',
];

class ListingEditor extends ConsumerStatefulWidget {
  final Map<String, dynamic>? listing;
  const ListingEditor({super.key, this.listing});
  @override
  ConsumerState<ListingEditor> createState() => _ListingEditorState();
}

class _ListingEditorState extends ConsumerState<ListingEditor> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  late String _category;
  late String _status;
  XFile? _image;
  bool _removeImage = false;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _fields = {
      for (final key in [
        'title',
        'description',
        'price',
        'unit',
        'district',
        'thana',
      ])
        key: TextEditingController(
          text: widget.listing?[key]?.toString() ?? '',
        ),
    };
    _category = widget.listing?['category'] ?? 'crops';
    _status = widget.listing?['status'] ?? 'active';
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _busy) return;
    setState(() => _busy = true);
    try {
      final api = ref.read(apiClientProvider);
      final uploader = ref.read(postApiProvider);
      String? image = _removeImage ? null : widget.listing?['image_url'];
      if (_image != null) {
        image = await uploader.uploadImage(
          _image!.path,
          mimeType: _image!.mimeType,
        );
      }
      final body = <String, dynamic>{
        for (final entry in _fields.entries) entry.key: entry.value.text.trim(),
        'category': _category,
        'status': _status,
        'image_url': image,
      };
      if (widget.listing == null) {
        await api.post('/listings', body);
      } else {
        await api.put('/listings/${widget.listing!['id']}', body);
      }
      if (!mounted) return;
      ref.invalidate(apiDataProvider);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String key, {String? label, IconData? icon}) => TextFormField(
    controller: _fields[key],
    enabled: !_busy,
    decoration: InputDecoration(
      labelText: label ?? categoryLabel(key),
      prefixIcon: icon == null ? null : Icon(icon),
      counterText: key == 'description' ? null : '',
    ),
    textCapitalization: key == 'price'
        ? TextCapitalization.none
        : TextCapitalization.sentences,
    maxLength: key == 'description'
        ? 5000
        : key == 'unit'
        ? 30
        : key == 'title'
        ? 120
        : 100,
    minLines: key == 'description' ? 3 : 1,
    maxLines: key == 'description' ? 6 : 1,
    keyboardType: key == 'price'
        ? const TextInputType.numberWithOptions(decimal: true)
        : key == 'description'
        ? TextInputType.multiline
        : TextInputType.text,
    validator: (value) {
      if (value == null || value.trim().isEmpty) return 'Required';
      if (key == 'price') {
        final price = double.tryParse(value);
        if (price == null ||
            !price.isFinite ||
            price < 0 ||
            price > 9999999999.99) {
          return 'Enter a valid price';
        }
      }
      return null;
    },
  );

  Future<void> _choosePhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 2400,
      );
      if (mounted && image != null) {
        setState(() {
          _image = image;
          _removeImage = false;
        });
      }
    } catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.listing == null ? 'New listing' : 'Edit listing'),
    ),
    body: Form(
      key: _form,
      child: SingleChildScrollView(
        child: AppContent(
          maxWidth: 640,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_image != null)
                        NaturalImage(image: FileImage(File(_image!.path)))
                      else if (!_removeImage &&
                          widget.listing?['image_url'] != null)
                        NaturalImage(
                          image: NetworkImage(
                            ApiConfig.imageUrl(widget.listing!['image_url']),
                          ),
                        )
                      else ...[
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Show your item',
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'A clear photo helps buyers choose.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_outlined),
                        label: const Text('Choose photo'),
                        onPressed: _busy ? null : _choosePhoto,
                      ),
                      if (_image != null ||
                          (!_removeImage &&
                              widget.listing?['image_url'] != null))
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _image = null;
                                  _removeImage = true;
                                }),
                          child: const Text('Remove photo'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Item details',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                _field('title', label: 'What are you selling?'),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: listingCategories
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(categoryLabel(c)),
                        ),
                      )
                      .toList(),
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: 16),
                _field('description'),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final price = _field('price', label: 'Price (BDT)');
                    final unit = _field('unit', label: 'Unit (kg, piece, bag)');
                    return constraints.maxWidth >= 480 &&
                            MediaQuery.textScalerOf(context).scale(16) < 24
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: price),
                              const SizedBox(width: 16),
                              Expanded(child: unit),
                            ],
                          )
                        : Column(
                            children: [price, const SizedBox(height: 16), unit],
                          );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Pickup location',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                _field('district', icon: Icons.location_on_outlined),
                const SizedBox(height: 16),
                _field('thana'),
                if (widget.listing != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mark as sold'),
                    value: _status == 'sold',
                    onChanged: _busy
                        ? null
                        : (v) =>
                              setState(() => _status = v ? 'sold' : 'active'),
                  ),
                const SizedBox(height: 16),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(),
                  ),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Saving...' : 'Save listing'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
