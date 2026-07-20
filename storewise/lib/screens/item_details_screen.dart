import 'package:flutter/material.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:storewise/core/utils/helper/expiration_date_parser.dart';
import 'dart:io';
import '../theme/theme.dart';
import '../l10n/localizations.dart';
import '../models/items_model.dart';
import '../models/units_model.dart';
import '../utils/file_utils.dart';
import '../services/image_service.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'dart:async';
import 'package:permission_handler/permission_handler.dart';
import '../services/camera_controller.dart';
import '../widgets/top_message.dart';
import '../widgets/fullscreen_image_viewer.dart';
import '../widgets/coach_mark.dart';

class ItemDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final VoidCallback onUpdate;
  final bool stayOnDetails;

  const ItemDetailsScreen({
    Key? key,
    required this.item,
    required this.onUpdate,
    this.stayOnDetails = false,
  }) : super(key: key);

  @override
  _ItemDetailsScreenState createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  final _nameController = TextEditingController();
  final _expDateController = TextEditingController();
  final _quantityController = TextEditingController();
  final _selectedUnitController = TextEditingController();
  DateTime? _expirationDate;
  XFile? _selectedImage;
  String? _selectedCategory;
  bool _isLoading = false;
  final itemsModel = ItemsModel();
  final unitsModel = UnitsModel();
  final _imageService = ImageService();
  String? _selectedUnit;
  List<Map<String, dynamic>> _units = [];
  final FocusNode _quantityFocusNode = FocusNode();
  final ImagePicker _picker = ImagePicker();
  final GlobalKey _ocrCoachKey = GlobalKey(debugLabel: 'ocrCameraIcon');
  bool _imageFromCamera = false;

  final List<String> _predefinedQuantities = [
    '1/4',
    '1/2',
    '3/4',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '10',
    '50',
    '100',
    '200',
    '500',
    '1000',
  ];

  @override
  void initState() {
    super.initState();
    // Coach mark for OCR camera
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await Future.delayed(const Duration(milliseconds: 1600));
      if (!mounted) return;
      if (_ocrCoachKey.currentContext == null) return;
      final msg = AppLocalizations.of(context).translate('trn_hintScanExp');
      await CoachMark.show(
        context: context,
        targetKey: _ocrCoachKey,
        message: msg,
        onceKey: 'coach_ocr_v1',
        delayMs: 400,
        preferBelow: true,
        fingerOffsetX: 12,
        fingerOffsetY: 12,
        showFinger: false,
      );
    });

    // Fetch the latest item data
    _fetchLatestItemData();
    _loadUnits();
  }

  Future<void> _fetchLatestItemData() async {
    try {
      final latestItem = await itemsModel.getItem(widget.item['uuid']);
      if (latestItem != null) {
        setState(() {
          _nameController.text =
              latestItem['translated_name'] ?? latestItem['name'];
          final q = latestItem['quantity'];
          // Show saved quantities. Leave empty only when null or zero.
          if (q == null) {
            _quantityController.text = '';
          } else {
            final num? n = (q is num) ? q : num.tryParse('$q');
            if (n == null || n == 0) {
              _quantityController.text = '';
            } else {
              // Use integer formatting when possible
              _quantityController.text =
                  (n % 1 == 0) ? n.toInt().toString() : n.toString();
            }
          }
          _selectedUnitController.text = latestItem['unit'] ?? '';
          _selectedCategory = latestItem['category_id'];
          _selectedUnit = latestItem['unit_id'];

          if (latestItem['exp_date'] != null) {
            try {
              _expirationDate = DateTime.parse(latestItem['exp_date']);
              final currentLocale =
                  Localizations.localeOf(context).languageCode;
              _expDateController.text =
                  currentLocale == 'de'
                      ? DateFormat('dd.MM.yyyy').format(_expirationDate!)
                      : DateFormat('yyyy.MM.dd').format(_expirationDate!);
            } catch (e) {
              // Error parsing expiration date
            }
          }
        });
      }
    } catch (e) {
      // Error fetching latest item data
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_expirationDate != null) {
      final currentLocale = Localizations.localeOf(context).languageCode;
      _expDateController.text =
          currentLocale == 'de'
              ? DateFormat('dd.MM.yyyy').format(_expirationDate!)
              : DateFormat('yyyy.MM.dd').format(_expirationDate!);
    }
  }

  Future<void> _loadUnits() async {
    final units = await unitsModel.getAllUnits();

    // Get translations for all units
    final unitsWithTranslations = await Future.wait(
      units.map((unit) async {
        final translation = await AppLocalizations.of(
          context,
        ).translateDynamic(unit['trn_id']);
        return {...unit, 'translation': translation};
      }),
    );

    // Sort by translated name
    unitsWithTranslations.sort(
      (a, b) => (a['translation'] as String).toLowerCase().compareTo(
        b['translation'].toLowerCase() as String,
      ),
    );

    setState(() {
      _units = unitsWithTranslations;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _expDateController.dispose();
    _quantityController.dispose();
    _selectedUnitController.dispose();
    _quantityFocusNode.dispose();
    super.dispose();
  }

  Future<void> _showDatePicker() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _expirationDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(Duration(days: 730)), // 2 years past
      lastDate: DateTime.now().add(Duration(days: 5475)), // 15 years future
    );

    if (picked != null && mounted) {
      setState(() {
        _expirationDate = picked;
        final currentLocale = Localizations.localeOf(context).languageCode;
        _expDateController.text =
            currentLocale == 'de'
                ? DateFormat('dd.MM.yyyy').format(picked)
                : DateFormat('yyyy.MM.dd').format(picked);
      });
    }
  }

  Future<void> _showDateCaptureDialog() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute<DateTime?>(
        builder:
            (context) => DateCaptureScreen(
              itemId: widget.item['uuid'] ?? '',
              item: widget.item,
            ),
      ),
    );

    if (result != null && mounted) {
      try {
        // Format the date as a string for storage
        String formattedDate = DateFormat('yyyy-MM-dd').format(result);

        // Update the item's expiration date using ItemsModel
        final itemsModel = ItemsModel();
        await itemsModel.updateItem(
          widget.item['uuid'] ?? '',
          widget.item['name'], // Keep the existing name
          widget.item['image_path'], // Keep the existing image path
          widget.item['loc_cat_id'], // Keep the existing location category
          quantity: widget.item['quantity']?.toDouble(),
          unitId: widget.item['unit_id'],
          expirationDate: formattedDate,
        );

        // Update the UI
        setState(() {
          _expirationDate = result;
          final currentLocale = Localizations.localeOf(context).languageCode;
          _expDateController.text =
              currentLocale == 'de'
                  ? DateFormat('dd.MM.yyyy').format(result)
                  : DateFormat('yyyy.MM.dd').format(result);
        });

        // Show success message (top-centered)
        TopMessage.show(
          context,
          '${AppLocalizations.of(context).translate('trn_expirationDateSaved')}: ${DateFormat('dd.MM.yyyy').format(result)}',
          backgroundColor: const Color(0xFF8DBD8C),
        );
      } catch (e) {
        TopMessage.show(
          context,
          'Error saving date: $e',
          backgroundColor: AppColorConstants.red,
        );
      }
    }
  }

  Widget _buildQuantityField() {
    return Container(
      height: AppInputStyles.fieldHeight,
      decoration: BoxDecoration(
        border: Border.all(
          color:
              Theme.of(
                context,
              ).inputDecorationTheme.enabledBorder!.borderSide.color,
        ),
        borderRadius: BorderRadius.circular(4),
        color: AppColorConstants.whiteSemiTransparent,
      ),
      child: Stack(
        children: [
          TextField(
            controller: _quantityController,
            focusNode: _quantityFocusNode,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            style: AppTextStyles.inputLabel,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).translate('trn_quantity'),
              labelStyle: AppTextStyles.inputLabel.copyWith(
                color: AppTextStyles.inputLabel.color?.withAlpha(95),
              ),
              hintText: '1',
              hintStyle: AppTextStyles.inputLabel.copyWith(
                color: AppColorConstants.black45,
                fontWeight: FontWeight.w400,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 8,
            child: DropdownButton2<String>(
              value: null,
              underline: const SizedBox.shrink(),
              customButton: const Icon(Icons.arrow_drop_down),
              dropdownStyleData: DropdownStyleData(
                maxHeight: 200,
                width: 100,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color:
                      HSLColor.fromColor(
                        Theme.of(context).scaffoldBackgroundColor,
                      ).withLightness(0.8).toColor(),
                ),
                offset: const Offset(0, -8),
                scrollbarTheme: ScrollbarThemeData(
                  radius: const Radius.circular(40),
                  thickness: WidgetStateProperty.all(6),
                  thumbVisibility: WidgetStateProperty.all(true),
                ),
              ),
              menuItemStyleData: const MenuItemStyleData(
                padding: EdgeInsets.symmetric(horizontal: 8),
                height: 36,
              ),
              onChanged: (String? value) {
                if (value != null) {
                  setState(() {
                    _quantityController.text = value;
                  });
                }
              },
              items:
                  _predefinedQuantities.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value, style: AppTextStyles.inputLabel),
                    );
                  }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnitDropdown() {
    final screenHeight = MediaQuery.of(context).size.height;
    return Container(
      height: AppInputStyles.fieldHeight,
      decoration: BoxDecoration(
        border: Border.all(
          color:
              Theme.of(
                context,
              ).inputDecorationTheme.enabledBorder!.borderSide.color,
        ),
        borderRadius: BorderRadius.circular(4),
        color: AppColorConstants.whiteSemiTransparent,
      ),
      child: Stack(
        children: [
          TextField(
            controller: _selectedUnitController,
            enabled: false,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).translate('trn_unit'),
              labelStyle: AppTextStyles.inputLabel.copyWith(
                color: AppTextStyles.inputLabel.color?.withAlpha(95),
              ),
              floatingLabelBehavior:
                  _selectedUnit != null
                      ? FloatingLabelBehavior.always
                      : FloatingLabelBehavior.auto,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 8,
            child: DropdownButton2<String>(
              value: _selectedUnit,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              buttonStyleData: const ButtonStyleData(
                height: 32,
                padding: EdgeInsets.zero,
              ),
              dropdownStyleData: DropdownStyleData(
                maxHeight: screenHeight * 0.45,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color:
                      HSLColor.fromColor(
                        Theme.of(context).scaffoldBackgroundColor,
                      ).withLightness(0.8).toColor(),
                ),
                offset: const Offset(0, 4),
              ),
              menuItemStyleData: MenuItemStyleData(
                padding: EdgeInsets.symmetric(horizontal: 8),
              ),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedUnit = newValue;
                });
              },
              items:
                  _units.map((Map<String, dynamic> unit) {
                    return DropdownMenuItem<String>(
                      value: unit['uuid'],
                      child: FutureBuilder<String?>(
                        future: AppLocalizations.of(
                          context,
                        ).translateDynamic(unit['trn_id']),
                        builder: (context, snapshot) {
                          return Text(
                            snapshot.data ?? '',
                            style: AppTextStyles.inputLabel,
                            overflow: TextOverflow.ellipsis,
                          );
                        },
                      ),
                    );
                  }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;
    final bottomNavigationHeight = MediaQuery.of(context).padding.bottom;
    // availableHeight was unused; compute on demand if needed

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            // Back button
            IconButton(
              icon: Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.pop(context);
              },
            ),
            // Centered title with edit functionality
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _showEditNameDialog(context),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4.0,
                        ), // Minimum padding
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Title text
                            FutureBuilder<String?>(
                              future: AppLocalizations.of(
                                context,
                              ).translateDynamic(widget.item['trn_id']),
                              builder: (context, snapshot) {
                                return Text(
                                  snapshot.data ?? widget.item['name'],
                                  style: TextStyle(fontSize: 20),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                );
                              },
                            ),
                            // Edit icon positioned above the title
                            Positioned(
                              top: -20,
                              child: Icon(Icons.edit, size: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Empty space to balance the back button
            SizedBox(width: 48), // Same width as IconButton
          ],
        ),
        centerTitle: false, // We're handling centering manually
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: bottomPadding + bottomNavigationHeight + 80,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image Preview at the top
                    Center(
                      child: Stack(
                        alignment: Alignment.topRight,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child:
                                _selectedImage != null
                                    ? GestureDetector(
                                      onTap:
                                          () => showFullscreenImage(
                                            context,
                                            _selectedImage!.path,
                                          ),
                                      child: Image.file(
                                        File(_selectedImage!.path),
                                        height: 150,
                                        width: 150,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                    : widget.item['image_path'] != null
                                    ? FutureBuilder<String?>(
                                      future: _imageService.getFullImagePath(
                                        widget.item['image_path'],
                                      ),
                                      builder: (context, snapshot) {
                                        if (snapshot.connectionState ==
                                            ConnectionState.waiting) {
                                          return SizedBox(
                                            height: 150,
                                            width: 150,
                                            child: CircularProgressIndicator(),
                                          );
                                        }

                                        final fullPath = snapshot.data;
                                        if (fullPath == null) {
                                          return Image.asset(
                                            'assets/items/defaultItem_icon.png',
                                            height: 150,
                                            width: 150,
                                            fit: BoxFit.cover,
                                          );
                                        }

                                        return widget.item['image_path']
                                                .startsWith('assets/')
                                            ? Image.asset(
                                              fullPath,
                                              height: 150,
                                              width: 150,
                                              fit: BoxFit.cover,
                                            )
                                            : GestureDetector(
                                              onTap:
                                                  () => showFullscreenImage(
                                                    context,
                                                    fullPath,
                                                  ),
                                              child: Image.file(
                                                File(fullPath),
                                                height: 150,
                                                width: 150,
                                                fit: BoxFit.cover,
                                                errorBuilder: (
                                                  context,
                                                  error,
                                                  stackTrace,
                                                ) {
                                                  return Image.asset(
                                                    'assets/items/defaultItem_icon.png',
                                                    height: 150,
                                                    width: 150,
                                                    fit: BoxFit.cover,
                                                  );
                                                },
                                              ),
                                            );
                                      },
                                    )
                                    : Image.asset(
                                      'assets/items/defaultItem_icon.png',
                                      height: 150,
                                      width: 150,
                                      fit: BoxFit.cover,
                                    ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: PopupMenuButton<String>(
                              icon: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.asset(
                                  'assets/images/camera_icon.png',
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              color: AppColors
                                  .predefinedListColors['fridgeLocCatName']!
                                  .withOpacity(0.98),
                              elevation: 2,
                              position: PopupMenuPosition.under,
                              offset: const Offset(-4, -4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              onSelected: (value) async {
                                if (value == 'camera') {
                                  final XFile? image = await _picker.pickImage(
                                    source: ImageSource.camera,
                                    imageQuality: 100,
                                    preferredCameraDevice: CameraDevice.rear,
                                    requestFullMetadata: false,
                                  );
                                  if (image != null && mounted) {
                                    setState(() {
                                      _selectedImage = image;
                                      _imageFromCamera = true;
                                    });
                                  }
                                } else if (value == 'gallery') {
                                  final XFile? image = await _picker.pickImage(
                                    source: ImageSource.gallery,
                                    imageQuality: 100,
                                    requestFullMetadata: false,
                                  );
                                  if (image != null && mounted) {
                                    setState(() {
                                      _selectedImage = image;
                                      _imageFromCamera = false;
                                    });
                                  }
                                }
                              },
                              itemBuilder:
                                  (context) => [
                                    PopupMenuItem(
                                      value: 'camera',
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                            child: Image.asset(
                                              'assets/images/camera_icon.png',
                                              width: 18,
                                              height: 18,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            AppLocalizations.of(
                                              context,
                                            ).translate('trn_cameraBtn'),
                                            style: TextStyle(
                                              color: AppColorConstants.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'gallery',
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                            child: Image.asset(
                                              'assets/images/medialibrary_icon.png',
                                              width: 18,
                                              height: 18,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            AppLocalizations.of(
                                              context,
                                            ).translate('trn_galleryBtn'),
                                            style: TextStyle(
                                              color: AppColorConstants.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16),

                    // Basic Details Section
                    Text(
                      AppLocalizations.of(
                        context,
                      ).translate('trn_basicDetails'),
                      style: AppTextStyles.getWelcomeText(
                        context,
                      ).copyWith(fontSize: 18),
                    ),
                    SizedBox(height: 16),

                    // Quantity and Unit Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Quantity Field
                        Expanded(flex: 1, child: _buildQuantityField()),
                        SizedBox(width: 8),
                        // Unit Dropdown
                        Expanded(flex: 1, child: _buildUnitDropdown()),
                      ],
                    ),
                    SizedBox(height: 24),

                    // (Old photo buttons removed; use camera icon overlay)

                    // Expiration Date Section
                    Text(
                      AppLocalizations.of(context).translate('trn_expDate'),
                      style: AppTextStyles.getWelcomeText(
                        context,
                      ).copyWith(fontSize: 18),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        // Date Input Field
                        Expanded(
                          child: Container(
                            height: AppInputStyles.fieldHeight,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color:
                                    Theme.of(context)
                                        .inputDecorationTheme
                                        .enabledBorder!
                                        .borderSide
                                        .color,
                              ),
                              borderRadius: BorderRadius.circular(4),
                              color: AppColorConstants.whiteSemiTransparent,
                            ),
                            child: TextField(
                              controller: _expDateController,
                              readOnly: true,
                              onTap: _showDatePicker,
                              style: AppTextStyles.inputLabel,
                              decoration: InputDecoration(
                                hintText: AppLocalizations.of(
                                  context,
                                ).translate('trn_selectDate'),
                                hintStyle: AppTextStyles.inputLabel.copyWith(
                                  color: AppTextStyles.inputLabel.color
                                      ?.withAlpha(95),
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: _showDatePicker,
                                  icon: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Image.asset(
                                      'assets/images/calendar_icon.png',
                                      width: 30,
                                      height: 30,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  color:
                                      Theme.of(
                                        context,
                                      ).textTheme.bodyLarge?.color,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        // Camera button for OCR
                        IconButton(
                          key: _ocrCoachKey,
                          onPressed: _showDateCaptureDialog,
                          icon: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset(
                              'assets/images/camera_icon.png',
                              width: 30,
                              height: 30,
                              fit: BoxFit.cover,
                            ),
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                AppColorConstants.whiteSemiTransparent,
                            padding: EdgeInsets.all(12),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: bottomPadding + bottomNavigationHeight,
              child: Container(
                color: Theme.of(context).scaffoldBackgroundColor,
                padding: const EdgeInsets.all(16.0),
                child: AppButtonStyles.createGradientButton(
                  baseColor: AppColors.predefinedListColors['saveBtn']!,
                  onPressed: _saveItem,
                  height: AppButtonStyles.wideButtonHeight,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.asset(
                          'assets/images/save_icon.png',
                          width: 30,
                          height: 30,
                          fit: BoxFit.cover,
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        AppLocalizations.of(context).translate('trn_saveBtn'),
                        style: AppTextStyles.buttonText,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditNameDialog(BuildContext context) async {
    final translation = await AppLocalizations.of(
      context,
    ).translateDynamic(widget.item['trn_id']);
    String initialName = translation ?? widget.item['name'] as String;
    final TextEditingController nameController = TextEditingController(
      text: initialName,
    );

    final result = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(dialogTheme: AppDialogStyles.getDialogTheme(context)),
          child: AlertDialog(
            title: Text(
              AppLocalizations.of(context).translate('trn_editItemName'),
            ),
            content: TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(
                  context,
                ).translate('trn_itemName'),
                labelStyle: AppTextStyles.inputLabel,
                border: OutlineInputBorder(),
                filled: true,
                fillColor: AppColorConstants.whiteSemiTransparent,
              ),
              autofocus: true,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  AppLocalizations.of(context).translate('trn_cancelBtn'),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context, nameController.text);
                },
                child: Text(
                  AppLocalizations.of(context).translate('trn_saveBtn'),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (result != null && result.isNotEmpty) {
      // Update the item name
      await itemsModel.updateItemWithTranslation(
        widget.item['uuid'],
        result,
        widget.item['image_path'],
        widget.item['loc_cat_id'],
        quantity: widget.item['quantity'],
        unitId: widget.item['unit_id'],
        expirationDate: widget.item['exp_date'],
        locale: Localizations.localeOf(context).languageCode,
      );

      // Show success message
      if (mounted) {
        TopMessage.show(
          context,
          AppLocalizations.of(context).translate('trn_itemSaved'),
          backgroundColor: const Color(0xFF8DBD8C),
        );
      }

      // Refresh the screen
      setState(() {
        widget.item['name'] = result;
      });
      widget.onUpdate();
    }
  }

  Future<void> _saveItem() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      // Validate required fields
      if (_nameController.text.isEmpty) {
        TopMessage.show(
          context,
          AppLocalizations.of(context).translate('trn_nameRequired'),
          backgroundColor: AppColorConstants.red,
        );
        return;
      }

      // Check expired date and confirm with user if necessary
      if (_expirationDate != null) {
        final DateTime exp = _expirationDate!;
        final DateTime expDateOnly = DateTime(exp.year, exp.month, exp.day);
        final DateTime now = DateTime.now();
        final DateTime todayDateOnly = DateTime(now.year, now.month, now.day);
        if (expDateOnly.isBefore(todayDateOnly)) {
          final bool? proceed = await showDialog<bool>(
            context: context,
            builder: (BuildContext context) {
              return Theme(
                data: Theme.of(context).copyWith(
                  dialogTheme: AppDialogStyles.getDialogTheme(context),
                ),
                child: AlertDialog(
                  content: Text(
                    AppLocalizations.of(
                      context,
                    ).translate('trn_expiredItemConfirm'),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(
                        AppLocalizations.of(context).translate('trn_cancelBtn'),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(
                        AppLocalizations.of(context).translate('trn_yes'),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
          if (proceed != true) {
            setState(() => _isLoading = false);
            return;
          }
        }
      }

      // Handle image
      String? imagePath;
      if (_selectedImage != null) {
        imagePath = await FileUtils.saveImageToAppDirectory(_selectedImage!);
        // Also store in device gallery for reuse (only when captured by camera)
        if (_imageFromCamera) {
          final full = await _imageService.getFullImagePath(imagePath);
          if (full != null) {
            await _imageService.saveToGallery(full);
          }
        }
      }

      // Parse quantity (supports fractions like 1/2, 1/4, 3/4)
      double? quantity;
      final qtyText = _quantityController.text.trim();
      if (qtyText.isEmpty) {
        quantity = 0; // treat empty as no quantity
      } else {
        // Try fraction first
        final fractionMatch = RegExp(
          r'^(\d+)\s*/\s*(\d+)$',
        ).firstMatch(qtyText);
        if (fractionMatch != null) {
          final numerator = double.tryParse(fractionMatch.group(1)!);
          final denominator = double.tryParse(fractionMatch.group(2)!);
          if (numerator != null && denominator != null && denominator != 0) {
            quantity = numerator / denominator;
          }
        }
        // Fallback to normal number
        quantity ??= double.tryParse(qtyText);
      }

      // Update item in database
      await itemsModel.updateItem(
        widget.item['uuid'],
        _nameController.text,
        imagePath ?? widget.item['image_path'],
        _selectedCategory ?? widget.item['loc_cat_id'],
        quantity: quantity,
        unitId: _selectedUnit,
        expirationDate: _expirationDate?.toIso8601String(),
      );

      // Get the updated item data
      final updatedItem = await itemsModel.getItem(widget.item['uuid']);

      // Show success message
      if (mounted) {
        TopMessage.show(
          context,
          AppLocalizations.of(context).translate('trn_itemSaved'),
          backgroundColor: const Color(0xFF8DBD8C),
        );
      }

      // Call the update callback with the updated item data
      widget.onUpdate();

      // Pop the screen with the updated item data
      if (mounted) {
        Navigator.of(context).pop(updatedItem);
      }
    } catch (e) {
      if (mounted) {
        TopMessage.show(
          context,
          AppLocalizations.of(context).translate('trn_errorSavingItem'),
          backgroundColor: AppColorConstants.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // _buildDateCaptureButton was unused and removed

  void showInSnackBar(String message) {
    TopMessage.show(context, message, backgroundColor: AppColorConstants.red);
  }
}

class DateCaptureScreen extends StatefulWidget {
  final String itemId;
  final Map<String, dynamic> item;

  const DateCaptureScreen({Key? key, required this.itemId, required this.item})
    : super(key: key);

  @override
  _DateCaptureScreenState createState() => _DateCaptureScreenState();
}

class _DateCaptureScreenState extends State<DateCaptureScreen> {
  bool _isProcessing = false;
  final _textRecognizer = TextRecognizer();
  final _barcodeScanner = BarcodeScanner();
  FlutterCameraController? _cameraController;
  bool _isCameraReady = false;

  @override
  void initState() {
    super.initState();
    _checkCameraPermission();
  }

  Future<void> _checkCameraPermission() async {
    try {
      // Use permission_handler for cross-platform permission checking
      final status = await Permission.camera.status;

      bool hasPermission = false;

      if (status.isGranted) {
        hasPermission = true;
      } else if (status.isDenied) {
        // Request permission
        final result = await Permission.camera.request();
        hasPermission = result.isGranted;
      } else if (status.isPermanentlyDenied) {
        if (mounted) {
          final tr = AppLocalizations.of(context);
          TopMessage.show(
            context,
            tr.translate('trn_cameraPermissionPermanentlyDenied'),
            backgroundColor: AppColorConstants.red,
          );
        }
        return;
      }

      if (hasPermission) {
        await _initializeCamera();
      } else {
        if (mounted) {
          final tr = AppLocalizations.of(context);
          TopMessage.show(
            context,
            tr.translate('trn_cameraPermissionDenied'),
            backgroundColor: AppColorConstants.red,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        final tr = AppLocalizations.of(context);
        TopMessage.show(
          context,
          '${tr.translate('trn_errorCheckingCameraPermission')}: $e',
          backgroundColor: AppColorConstants.red,
        );
      }
    }
  }

  Future<void> _initializeCamera() async {
    try {
      // Create camera controller instance
      _cameraController = FlutterCameraController();

      // Initialize the camera
      await _cameraController!.initialize();

      // Start the preview
      await _cameraController!.startPreview(
        overlayText: AppLocalizations.of(
          context,
        ).translate('trn_placeExpirationDateHere'),
      );

      if (mounted) {
        setState(() {
          _isCameraReady = true;
        });
      }
    } catch (e) {
      if (mounted) {
        final tr = AppLocalizations.of(context);
        TopMessage.show(
          context,
          '${tr.translate('trn_errorInitializingCamera')}: $e',
          backgroundColor: AppColorConstants.red,
        );
      }
    }
  }

  @override
  void dispose() {
    _textRecognizer.close();
    _barcodeScanner.close();
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _captureImage() async {
    if (!_isCameraReady) {
      final tr = AppLocalizations.of(context);
      TopMessage.show(
        context,
        tr.translate('trn_cameraNotReady'),
        backgroundColor: AppColorConstants.red,
      );
      return;
    }

    try {
      setState(() {
        _isProcessing = true;
      });

      final imagePath = await _cameraController?.takePicture();

      if (imagePath != null && imagePath.isNotEmpty) {
        // Process the image to find and extract the date
        // imagePath is now a String, so create File directly
        final DateTime? extractedDate = await _extractDateFromImage(
          File(imagePath),
        );

        // Always show the date picker dialog for verification or manual entry
        await _showDatePickerDialog(initialDate: extractedDate);
      } else {
        if (mounted) {
          final tr = AppLocalizations.of(context);
          TopMessage.show(
            context,
            tr.translate('trn_failedToCaptureImage'),
            backgroundColor: AppColorConstants.red,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        final tr = AppLocalizations.of(context);
        TopMessage.show(
          context,
          '${tr.translate('trn_errorCapturingImage')}: $e',
          backgroundColor: AppColorConstants.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // Future<DateTime?> _extractDateFromImage(File imageFile) async {
  //   try {
  //     print('[Dart] Starting OCR processing for file: ${imageFile.path}');
  //
  //     // TEMPORARY DEBUG: Show captured image for debugging
  //     print('[Dart] ===== CAPTURED IMAGE DEBUG =====');
  //     print('[Dart] Image file exists: ${await imageFile.exists()}');
  //     print('[Dart] Image file size: ${await imageFile.length()} bytes');
  //     print('[Dart] Image path: ${imageFile.path}');
  //
  //     // Show the image in a dialog for debugging
  //     if (mounted) {
  //       showDialog(
  //         context: context,
  //         builder: (BuildContext context) {
  //           return AlertDialog(
  //             title: Text('Captured Image (Debug)'),
  //             content: Container(
  //               width: 300,
  //               height: 400,
  //               child: Column(
  //                 children: [
  //                   Text(
  //                     'Cropped Image:',
  //                     style: TextStyle(fontWeight: FontWeight.bold),
  //                   ),
  //                   SizedBox(height: 8),
  //                   Expanded(
  //                     child: Image.file(
  //                       imageFile,
  //                       fit: BoxFit.contain,
  //                       errorBuilder: (context, error, stackTrace) {
  //                         return Text('Error loading image: $error');
  //                       },
  //                     ),
  //                   ),
  //                   SizedBox(height: 16),
  //                   Text(
  //                     'Path: ${imageFile.path}',
  //                     style: TextStyle(fontSize: 10, color: Colors.grey),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //             actions: [
  //               TextButton(
  //                 onPressed: () => Navigator.of(context).pop(),
  //                 child: Text('Close'),
  //               ),
  //               TextButton(
  //                 onPressed: () async {
  //                   // Try to find and show the original debug image
  //                   final tempDir = Directory.systemTemp;
  //                   final files = await tempDir.list().toList();
  //                   final debugFiles =
  //                       files
  //                           .where(
  //                             (file) => file.path.contains('DEBUG_ORIGINAL_'),
  //                           )
  //                           .toList();
  //
  //                   if (debugFiles.isNotEmpty) {
  //                     final originalFile = File(debugFiles.last.path);
  //                     if (await originalFile.exists()) {
  //                       showDialog(
  //                         context: context,
  //                         builder:
  //                             (context) => AlertDialog(
  //                               title: Text('Original Image (Debug)'),
  //                               content: Container(
  //                                 width: 300,
  //                                 height: 400,
  //                                 child: Image.file(
  //                                   originalFile,
  //                                   fit: BoxFit.contain,
  //                                   errorBuilder: (context, error, stackTrace) {
  //                                     return Text(
  //                                       'Error loading original: $error',
  //                                     );
  //                                   },
  //                                 ),
  //                               ),
  //                               actions: [
  //                                 TextButton(
  //                                   onPressed:
  //                                       () => Navigator.of(context).pop(),
  //                                   child: Text('Close'),
  //                                 ),
  //                               ],
  //                             ),
  //                       );
  //                     }
  //                   }
  //                 },
  //                 child: Text('Show Original'),
  //               ),
  //             ],
  //           );
  //         },
  //       );
  //     }
  //     print('[Dart] ================================');
  //
  //     // Convert the image to a format that ML Kit can process
  //     final inputImage = InputImage.fromFilePath(imageFile.path);
  //
  //     // Process the image
  //     final RecognizedText recognizedText = await _textRecognizer.processImage(
  //       inputImage,
  //     );
  //
  //     print('[Dart] OCR found ${recognizedText.blocks.length} text blocks');
  //
  //     // Collect all text for debugging
  //     List<String> allTexts = [];
  //
  //     // Look for date patterns in the recognized text
  //     for (int i = 0; i < recognizedText.blocks.length; i++) {
  //       TextBlock block = recognizedText.blocks[i];
  //       print('[Dart] Block $i: "${block.text}"');
  //
  //       for (int j = 0; j < block.lines.length; j++) {
  //         TextLine line = block.lines[j];
  //         final String text = line.text;
  //         allTexts.add(text);
  //         print('[Dart] Line $j: "$text"');
  //
  //         // Try to parse the text as a date
  //         final DateTime? date = _parseDate(text);
  //         if (date != null) {
  //           print('[Dart] Successfully extracted date: $date');
  //           return date;
  //         }
  //       }
  //     }
  //
  //     // If no individual line contained a date, try combining all text
  //     String combinedText = allTexts.join(' ');
  //     print('[Dart] Trying combined text: "$combinedText"');
  //     final DateTime? combinedDate = _parseDate(combinedText);
  //     if (combinedDate != null) {
  //       print(
  //         '[Dart] Successfully extracted date from combined text: $combinedDate',
  //       );
  //       return combinedDate;
  //     }
  //
  //     print('[Dart] No date found in OCR text');
  //     return null;
  //   } catch (e) {
  //     print('[Dart] Error extracting date: $e');
  //     return null;
  //   }
  // }
  Future<DateTime?> _extractDateFromImage(File imageFile) async {
    try {
      // Use Tesseract OCR instead of Google ML Kit for better accuracy
      try {
        // Use Tesseract OCR with English language
        String ocrText = await FlutterTesseractOcr.extractText(
          imageFile.path,
          language: 'eng',
          args: {'preserve_interword_spaces': '1'},
        );

        if (ocrText.isNotEmpty) {
          // Split by newlines and process each line
          List<String> lines =
              ocrText
                  .split('\n')
                  .map((line) => line.trim())
                  .where((line) => line.isNotEmpty)
                  .toList();

          // Collect all text lines
          List<String> allTexts = [];

          for (int i = 0; i < lines.length; i++) {
            String line = lines[i];
            if (line.isEmpty) continue;

            allTexts.add(line);

            // Try to parse this line
            DateTime? date = ExpirationDateParser.parse(line);
            if (date != null) {
              return date;
            }
          }

          // Try combined text as fallback
          String combined = allTexts.join(' ');
          if (combined.isNotEmpty) {
            DateTime? date = ExpirationDateParser.parse(combined);
            if (date != null) {
              return date;
            }
          }
        } else {
          // Fallback to Google ML Kit if Tesseract returns empty
          return await _extractDateWithMLKit(imageFile);
        }
      } catch (e) {
        // Fallback to Google ML Kit on error
        return await _extractDateWithMLKit(imageFile);
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  // Fallback method using Google ML Kit (original implementation)
  Future<DateTime?> _extractDateWithMLKit(File imageFile) async {
    try {
      // Convert the image to a format that ML Kit can process
      final inputImage = InputImage.fromFilePath(imageFile.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      // Collect all text lines
      List<String> allTexts = [];

      for (var block in recognizedText.blocks) {
        for (var line in block.lines) {
          String text = line.text.trim();
          if (text.isEmpty) continue;

          allTexts.add(text);

          // Try to parse this line
          DateTime? date = ExpirationDateParser.parse(text);
          if (date != null) {
            return date;
          }
        }
      }

      // Try combined text as fallback
      String combined = allTexts.join(' ');
      if (combined.isNotEmpty) {
        DateTime? date = ExpirationDateParser.parse(combined);
        if (date != null) {
          return date;
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> _saveExpirationDate(DateTime date) async {
    if (mounted) {
      Navigator.of(context).pop(date);
    }
  }

  Future<void> _showDatePickerDialog({DateTime? initialDate}) async {
    // Validate the initial date - ensure it's within reasonable bounds
    DateTime now = DateTime.now();
    DateTime validInitialDate = initialDate ?? now.add(Duration(days: 365));

    // If the parsed date is unreasonable (before 1900 or more than 50 years in future), use default
    if (validInitialDate.year < 1900 || validInitialDate.year > now.year + 50) {
      validInitialDate = now.add(
        Duration(days: 365),
      ); // Default to 1 year from now
    }

    DateTime selectedDate = validInitialDate;

    final result = await showDialog<DateTime>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final tr = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(
            initialDate != null
                ? tr.translate('trn_verifyExpirationDate')
                : tr.translate('trn_enterExpirationDate'),
          ),
          content: Container(
            height: 250,
            child: Column(
              children: [
                if (initialDate != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text(
                      '${tr.translate('trn_detected')}: ${DateFormat('dd.MM.yyyy').format(initialDate)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                Text(tr.translate('trn_pleaseVerifyAdjustDate')),
                SizedBox(height: 16),
                Expanded(
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      textTheme: CupertinoTextThemeData(
                        dateTimePickerTextStyle: TextStyle(
                          fontSize: 18,
                          color: AppColorConstants.black,
                        ),
                      ),
                    ),
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.date,
                      initialDateTime: selectedDate,
                      minimumDate: DateTime(1900),
                      maximumDate: DateTime.now().add(Duration(days: 365 * 50)),
                      onDateTimeChanged: (DateTime date) {
                        selectedDate = date;
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(null),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
              ),
              child: Text(tr.translate('trn_cancelBtn')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(selectedDate),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
              ),
              child: Text(
                initialDate != null
                    ? tr.translate('trn_confirm')
                    : tr.translate('trn_saveBtn'),
              ),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await _saveExpirationDate(result);
    }
  }

  //
  // Future<void> _saveExpirationDate(DateTime date) async {
  //   print('[Dart] DateCaptureScreen: Returning selected date: $date');
  //
  //   // Return the selected date to the calling screen (ItemDetailsScreen)
  //   // The ItemDetailsScreen will handle the actual saving
  //   if (mounted) {
  //     Navigator.of(context).pop(date);
  //   }
  // }
  //
  // DateTime? _parseDate(String text) {
  //   print('[Dart] Parsing text for date: "$text"');
  //
  //   // Clean the text - remove extra spaces and unwanted characters
  //   // But preserve letters at the start (like "L" in "L11.02.26") for pattern matching
  //   String cleanedText = text.trim();
  //   print('[Dart] Original text: "$cleanedText"');
  //
  //   // Look for date patterns in the text using regex
  //   // Removed word boundaries to allow matching dates with letter prefixes
  //   // Added patterns that explicitly handle letter prefixes
  //   final datePatterns = [
  //     // Dates with optional letter prefix (e.g., "L11.02.26")
  //     RegExp(r'[A-Za-z]?(\d{1,2})\.(\d{1,2})\.(\d{4})'), // LDD.MM.YYYY or DD.MM.YYYY
  //     RegExp(r'[A-Za-z]?(\d{1,2})\.(\d{1,2})\.(\d{2})'), // LDD.MM.YY or DD.MM.YY
  //     // Full dates with day, month, year (without word boundaries for flexibility)
  //     RegExp(r'(\d{1,2})\.(\d{1,2})\.(\d{4})'), // DD.MM.YYYY
  //     RegExp(r'(\d{1,2})\.(\d{1,2})\.(\d{2})'), // DD.MM.YY
  //     RegExp(r'(\d{4})\.(\d{1,2})\.(\d{1,2})'), // YYYY.MM.DD
  //     RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})'), // DD/MM/YYYY
  //     RegExp(r'(\d{1,2})/(\d{1,2})/(\d{2})'), // DD/MM/YY
  //     RegExp(r'(\d{1,2})-(\d{1,2})-(\d{4})'), // DD-MM-YYYY
  //     RegExp(r'(\d{1,2})-(\d{1,2})-(\d{2})'), // DD-MM-YY
  //     // Incomplete dates (month and year only) - common on expiration dates
  //     RegExp(r'(\d{1,2})\.(\d{4})'), // MM.YYYY
  //     RegExp(r'(\d{1,2})/(\d{4})'), // MM/YYYY
  //     RegExp(r'(\d{1,2})-(\d{4})'), // MM-YYYY
  //     RegExp(r'(\d{1,2})\s+(\d{4})'), // MM YYYY (with space)
  //     RegExp(r'(\d{1,2})\.(\d{2})'), // MM.YY
  //     RegExp(r'(\d{1,2})/(\d{2})'), // MM/YY
  //     RegExp(r'(\d{1,2})-(\d{2})'), // MM-YY
  //     RegExp(r'(\d{1,2})\s+(\d{2})'), // MM YY (with space)
  //   ];
  //
  //   for (RegExp pattern in datePatterns) {
  //     final match = pattern.firstMatch(cleanedText);
  //     if (match != null) {
  //       // Extract the date portion, handling letter prefixes
  //       String dateStr = match.group(0)!;
  //       // Remove any leading letter prefix if present (check if first char is alphabetic)
  //       if (dateStr.isNotEmpty) {
  //         final firstChar = dateStr[0];
  //         if (firstChar.toUpperCase() != firstChar.toLowerCase()) {
  //           // First character is a letter, remove it
  //           // Use capturing groups to reconstruct the date to ensure we get all digits
  //           // Extract separator from the original match
  //           String? separator;
  //           if (dateStr.contains('.')) separator = '.';
  //           else if (dateStr.contains('/')) separator = '/';
  //           else if (dateStr.contains('-')) separator = '-';
  //           else if (dateStr.contains(' ')) separator = ' ';
  //
  //           if (match.groupCount >= 3 && separator != null) {
  //             // Reconstruct from groups: group(1) = day, group(2) = month, group(3) = year
  //             dateStr = '${match.group(1)}$separator${match.group(2)}$separator${match.group(3)}';
  //             print('[Dart] Reconstructed date from groups: "$dateStr"');
  //           } else if (match.groupCount >= 2 && separator != null) {
  //             // For 2-part dates (MM.YY)
  //             dateStr = '${match.group(1)}$separator${match.group(2)}';
  //             print('[Dart] Reconstructed date from groups: "$dateStr"');
  //           } else {
  //             // Fallback to substring method
  //             dateStr = dateStr.substring(1).trim();
  //             print('[Dart] Removed letter prefix, date string: "$dateStr"');
  //           }
  //         }
  //       }
  //       print('[Dart] Found date pattern: "$dateStr"');
  //
  //       // Try to parse based on the pattern structure
  //       try {
  //         DateTime? parsedDate = _parseMatchedDate(dateStr, pattern);
  //         if (parsedDate != null) {
  //           print('[Dart] Successfully parsed date: $parsedDate');
  //           return parsedDate;
  //         }
  //       } catch (e) {
  //         print('[Dart] Error parsing date "$dateStr": $e');
  //       }
  //     }
  //   }
  //
  //   // Also try with cleaned text (removing all non-digit/separator characters)
  //   String fullyCleanedText = cleanedText.replaceAll(RegExp(r'[^\d.\-/\s]'), '').trim();
  //   if (fullyCleanedText != cleanedText && fullyCleanedText.isNotEmpty) {
  //     print('[Dart] Trying with fully cleaned text: "$fullyCleanedText"');
  //     for (RegExp pattern in datePatterns) {
  //       final match = pattern.firstMatch(fullyCleanedText);
  //       if (match != null) {
  //         String dateStr = match.group(0)!;
  //         // Remove any leading letter prefix if present
  //         if (dateStr.isNotEmpty && dateStr[0].toUpperCase() != dateStr[0].toLowerCase()) {
  //           // Use capturing groups to reconstruct the date to ensure we get all digits
  //           // Extract separator from the original match
  //           String? separator;
  //           if (dateStr.contains('.')) separator = '.';
  //           else if (dateStr.contains('/')) separator = '/';
  //           else if (dateStr.contains('-')) separator = '-';
  //           else if (dateStr.contains(' ')) separator = ' ';
  //
  //           if (match.groupCount >= 3 && separator != null) {
  //             // Reconstruct from groups: group(1) = day, group(2) = month, group(3) = year
  //             dateStr = '${match.group(1)}$separator${match.group(2)}$separator${match.group(3)}';
  //             print('[Dart] Reconstructed date from groups in cleaned text: "$dateStr"');
  //           } else if (match.groupCount >= 2 && separator != null) {
  //             // For 2-part dates (MM.YY)
  //             dateStr = '${match.group(1)}$separator${match.group(2)}';
  //             print('[Dart] Reconstructed date from groups in cleaned text: "$dateStr"');
  //           } else {
  //             // Fallback to substring method
  //             dateStr = dateStr.substring(1);
  //           }
  //         }
  //         print('[Dart] Found date pattern in cleaned text: "$dateStr"');
  //
  //         try {
  //           DateTime? parsedDate = _parseMatchedDate(dateStr, pattern);
  //           if (parsedDate != null) {
  //             print('[Dart] Successfully parsed date from cleaned text: $parsedDate');
  //             return parsedDate;
  //           }
  //         } catch (e) {
  //           print('[Dart] Error parsing date "$dateStr": $e');
  //         }
  //       }
  //     }
  //   }
  //
  //   // Fallback: try to parse the entire text as-is
  //   // fullyCleanedText is already computed above
  //   final List<String> fallbackFormats = [
  //     'dd.MM.yyyy',
  //     'MM.dd.yyyy', // Added MM.DD format support
  //     'yyyy.MM.dd',
  //     'dd.MM.yy',
  //     'MM.dd.yy', // Added MM.DD format support
  //     'dd/MM/yyyy',
  //     'MM/dd/yyyy',
  //     'yyyy/MM/dd',
  //     'dd-MM-yyyy',
  //     'MM-dd-yyyy',
  //     'yyyy-MM-dd',
  //   ];
  //
  //   // Try parsing with original cleaned text first
  //   for (String format in fallbackFormats) {
  //     try {
  //       DateTime parsedDate = DateFormat(format).parse(cleanedText);
  //       print('[Dart] Fallback parsing successful with "$cleanedText": $parsedDate');
  //       return parsedDate;
  //     } catch (e) {
  //       // Continue to next format if parsing fails
  //     }
  //   }
  //
  //   // If that fails, try with fully cleaned text (removing all letters)
  //   if (fullyCleanedText != cleanedText && fullyCleanedText.isNotEmpty) {
  //     for (String format in fallbackFormats) {
  //       try {
  //         DateTime parsedDate = DateFormat(format).parse(fullyCleanedText);
  //         print('[Dart] Fallback parsing successful with fully cleaned "$fullyCleanedText": $parsedDate');
  //         return parsedDate;
  //       } catch (e) {
  //         // Continue to next format if parsing fails
  //       }
  //     }
  //   }
  //
  //   print('[Dart] No date pattern found in text');
  //   return null;
  // }
  //
  // DateTime? _parseMatchedDate(String dateStr, RegExp pattern) {
  //   // Handle different date pattern structures
  //   List<String> parts = dateStr.split(RegExp(r'[.\-/\s]'));
  //   bool likely2DigitYear = parts.any(
  //     (part) => part.length == 2 && int.tryParse(part) != null,
  //   );
  //
  //   if (dateStr.contains('.')) {
  //     if (dateStr.split('.').length == 3) {
  //       // For dot-separated dates, check if first number could be a month
  //       // If first number > 12, it must be DD.MM format (European style)
  //       int? firstPart = int.tryParse(parts[0]);
  //       bool firstIsLikelyDay = firstPart != null && firstPart > 12;
  //
  //       if (likely2DigitYear) {
  //         // Prioritize DD.MM format for European dates, especially if first number > 12
  //         if (firstIsLikelyDay) {
  //           return _tryParseFormats(dateStr, ['dd.MM.yy', 'dd.MM.yyyy']);
  //         } else {
  //           // Try DD.MM first (more common for expiration dates), then MM.DD
  //           return _tryParseFormats(dateStr, ['dd.MM.yy', 'MM.dd.yy', 'dd.MM.yyyy', 'MM.dd.yyyy']);
  //         }
  //       } else {
  //         // Prioritize DD.MM format for European dates, especially if first number > 12
  //         if (firstIsLikelyDay) {
  //           return _tryParseFormats(dateStr, ['dd.MM.yyyy', 'dd.MM.yy']);
  //         } else {
  //           // Try DD.MM first (more common for expiration dates), then MM.DD
  //           return _tryParseFormats(dateStr, ['dd.MM.yyyy', 'MM.dd.yyyy', 'dd.MM.yy', 'MM.dd.yy']);
  //         }
  //       }
  //     } else if (dateStr.split('.').length == 2) {
  //       if (likely2DigitYear) {
  //         return _tryParseFormats(dateStr, ['MM.yy', 'MM.yyyy'], defaultDay: 1);
  //       } else {
  //         return _tryParseFormats(dateStr, ['MM.yyyy', 'MM.yy'], defaultDay: 1);
  //       }
  //     }
  //   } else if (dateStr.contains('/')) {
  //     if (dateStr.split('/').length == 3) {
  //       if (likely2DigitYear) {
  //         return _tryParseFormats(dateStr, [
  //           'dd/MM/yy',
  //           'MM/dd/yy',
  //           'yy/MM/dd',
  //           'dd/MM/yyyy',
  //           'MM/dd/yyyy',
  //           'yyyy/MM/dd',
  //         ]);
  //       } else {
  //         return _tryParseFormats(dateStr, [
  //           'dd/MM/yyyy',
  //           'MM/dd/yyyy',
  //           'yyyy/MM/dd',
  //           'dd/MM/yy',
  //           'MM/dd/yy',
  //           'yy/MM/dd',
  //         ]);
  //       }
  //     } else if (dateStr.split('/').length == 2) {
  //       if (likely2DigitYear) {
  //         return _tryParseFormats(dateStr, [
  //           'MM/yy',
  //           'yy/MM',
  //           'MM/yyyy',
  //           'yyyy/MM',
  //         ], defaultDay: 1);
  //       } else {
  //         return _tryParseFormats(dateStr, [
  //           'MM/yyyy',
  //           'yyyy/MM',
  //           'MM/yy',
  //           'yy/MM',
  //         ], defaultDay: 1);
  //       }
  //     }
  //   } else if (dateStr.contains('-')) {
  //     if (dateStr.split('-').length == 3) {
  //       if (likely2DigitYear) {
  //         return _tryParseFormats(dateStr, ['dd-MM-yy', 'dd-MM-yyyy']);
  //       } else {
  //         return _tryParseFormats(dateStr, ['dd-MM-yyyy', 'dd-MM-yy']);
  //       }
  //     } else if (dateStr.split('-').length == 2) {
  //       if (likely2DigitYear) {
  //         return _tryParseFormats(dateStr, ['MM-yy', 'MM-yyyy'], defaultDay: 1);
  //       } else {
  //         return _tryParseFormats(dateStr, ['MM-yyyy', 'MM-yy'], defaultDay: 1);
  //       }
  //     }
  //   } else if (dateStr.contains(' ')) {
  //     if (likely2DigitYear) {
  //       return _tryParseFormats(dateStr, ['MM yy', 'MM yyyy'], defaultDay: 1);
  //     } else {
  //       return _tryParseFormats(dateStr, ['MM yyyy', 'MM yy'], defaultDay: 1);
  //     }
  //   }
  //
  //   return null;
  // }
  //
  // DateTime? _tryParseFormats(
  //   String dateStr,
  //   List<String> formats, {
  //   int defaultDay = 0,
  // }) {
  //   List<String> parts = dateStr.split(RegExp(r'[.\-/\s]'));
  //   int? firstPart = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
  //   int? secondPart = parts.length > 1 ? int.tryParse(parts[1]) : null;
  //
  //   for (String format in formats) {
  //     try {
  //       DateTime parsedDate = DateFormat(format).parse(dateStr);
  //
  //       // Quick validation: reject invalid dates
  //       if (parsedDate.month < 1 || parsedDate.month > 12) continue;
  //       if (parsedDate.day < 1 || parsedDate.day > 31) continue;
  //
  //       // For dot-separated dates: reject MM.DD if second part > 31 (can't be day)
  //       if (format.startsWith('MM.') && secondPart != null && secondPart > 31) continue;
  //       // Reject DD.MM if second part > 12 (can't be month)
  //       if (format.startsWith('dd.') && secondPart != null && secondPart > 12) continue;
  //       // Reject MM.DD if first part > 12 (can't be month)
  //       if (format.startsWith('MM.') && firstPart != null && firstPart > 12) continue;
  //
  //       // Fix 2-digit years
  //       if (format.contains('yy') && !format.contains('yyyy')) {
  //         int year = parsedDate.year;
  //         if (year < 100) {
  //           parsedDate = DateTime(
  //             year < 50 ? year + 2000 : year + 1900,
  //             parsedDate.month,
  //             defaultDay > 0 ? defaultDay : parsedDate.day,
  //           );
  //         }
  //       } else if (defaultDay > 0) {
  //         parsedDate = DateTime(parsedDate.year, parsedDate.month, defaultDay);
  //       }
  //
  //       // Prioritize DD.MM format for dot-separated dates (European standard)
  //       if (format.startsWith('dd.')) return parsedDate;
  //     } catch (e) {
  //       continue;
  //     }
  //   }
  //
  //   // Fallback: try all formats again without early return
  //   for (String format in formats) {
  //     try {
  //       DateTime parsedDate = DateFormat(format).parse(dateStr);
  //       if (parsedDate.month < 1 || parsedDate.month > 12) continue;
  //       if (parsedDate.day < 1 || parsedDate.day > 31) continue;
  //
  //       if (format.contains('yy') && !format.contains('yyyy')) {
  //         int year = parsedDate.year;
  //         if (year < 100) {
  //           parsedDate = DateTime(
  //             year < 50 ? year + 2000 : year + 1900,
  //             parsedDate.month,
  //             defaultDay > 0 ? defaultDay : parsedDate.day,
  //           );
  //         }
  //       } else if (defaultDay > 0) {
  //         parsedDate = DateTime(parsedDate.year, parsedDate.month, defaultDay);
  //       }
  //       return parsedDate;
  //     } catch (e) {
  //       continue;
  //     }
  //   }
  //
  //   return null;
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context).translate('trn_captureExpirationDate'),
        ),
        leading: IconButton(
          icon: Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          // Camera preview
          Positioned.fill(
            child:
                _cameraController != null && _isCameraReady
                    ? _cameraController!.buildPreview()
                    : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text(
                            AppLocalizations.of(
                              context,
                            ).translate('trn_initializingCamera'),
                          ),
                        ],
                      ),
                    ),
          ),
          // Capture button
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: FloatingActionButton(
                onPressed:
                    (_isProcessing || !_isCameraReady) ? null : _captureImage,
                backgroundColor: AppColorConstants.scaffoldBackground,
                child:
                    _isProcessing
                        ? CircularProgressIndicator(
                          color: AppColorConstants.blue,
                        )
                        : ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.asset(
                            'assets/images/camera_icon.png',
                            width: 30,
                            height: 30,
                            fit: BoxFit.cover,
                          ),
                        ),
              ),
            ),
          ),
          // Camera status indicator (for debugging)
          if (!_isCameraReady)
            Positioned(
              top: 16,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(8),
                color: AppColorConstants.black54,
                child: Text(
                  'Waiting for camera...',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColorConstants.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class FramePainter extends CustomPainter {
  final Rect frame;
  static const cornerLength = 15.0;

  FramePainter(this.frame);

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = AppColorConstants.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0;

    // Draw semi-transparent overlay
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRect(frame),
      ),
      Paint()..color = AppColorConstants.black54,
    );

    // Draw corners instead of full frame
    // Top-left corner
    canvas.drawLine(
      frame.topLeft,
      frame.topLeft.translate(cornerLength, 0),
      paint,
    );
    canvas.drawLine(
      frame.topLeft,
      frame.topLeft.translate(0, cornerLength),
      paint,
    );

    // Top-right corner
    canvas.drawLine(
      frame.topRight,
      frame.topRight.translate(-cornerLength, 0),
      paint,
    );
    canvas.drawLine(
      frame.topRight,
      frame.topRight.translate(0, cornerLength),
      paint,
    );

    // Bottom-left corner
    canvas.drawLine(
      frame.bottomLeft,
      frame.bottomLeft.translate(cornerLength, 0),
      paint,
    );
    canvas.drawLine(
      frame.bottomLeft,
      frame.bottomLeft.translate(0, -cornerLength),
      paint,
    );

    // Bottom-right corner
    canvas.drawLine(
      frame.bottomRight,
      frame.bottomRight.translate(-cornerLength, 0),
      paint,
    );
    canvas.drawLine(
      frame.bottomRight,
      frame.bottomRight.translate(0, -cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(FramePainter oldDelegate) => false;
}

enum ProcessingMode {
  minimal, // Just grayscale and basic threshold
  standard, // Background analysis and adaptive threshold
  aggressive, // Contrast enhancement and aggressive threshold
}
