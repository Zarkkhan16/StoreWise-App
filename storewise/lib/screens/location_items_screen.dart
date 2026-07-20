import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/loc_categories_model.dart';
import '../models/items_model.dart';
import '../theme/theme.dart';
import '../l10n/localizations.dart';
import '../database/database_helper.dart';
import 'dart:io';
import '../services/image_service.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/file_utils.dart';
import 'package:flutter/services.dart';
import '../widgets/top_message.dart';
import '../widgets/fullscreen_image_viewer.dart';
import '../widgets/coach_mark.dart';

class LocationItemsScreen extends StatefulWidget {
  final LocationCategory category;

  const LocationItemsScreen({Key? key, required this.category})
    : super(key: key);

  @override
  _LocationItemsScreenState createState() => _LocationItemsScreenState();
}

class _LocationItemsScreenState extends State<LocationItemsScreen> {
  late Future<List<Map<String, dynamic>>> _itemsFuture;
  final dbHelper = DatabaseHelper();
  final _imageService = ImageService();
  late final ItemsModel _itemsModel;
  String? _categoryImagePath;
  final GlobalKey _firstItemKey = GlobalKey(debugLabel: 'firstItem');

  Future<String?> _getUnitLabelForQuantity(
    dynamic quantity,
    String? unitId,
  ) async {
    if (unitId == null) return null;
    final db = await dbHelper.database;
    final locale = Localizations.localeOf(context).languageCode;
    final result = await db.rawQuery(
      '''
      SELECT 
        COALESCE(t_sing.$locale, u.name) AS unit_singular,
        COALESCE(t_plu.$locale, t_sing.$locale, u.name) AS unit_plural
      FROM units u
      LEFT JOIN translations t_sing ON t_sing.uuid = u.trn_id
      LEFT JOIN translations t_plu ON t_plu.name = (t_sing.name || '_plural')
      WHERE u.uuid = ?
      ''',
      [unitId],
    );
    if (result.isEmpty) return null;
    final row = result.first;
    final bool isOne = () {
      final q = quantity;
      if (q is int) return q == 1;
      if (q is double) return q == 1.0;
      if (q is num) return q == 1;
      final parsed = double.tryParse('$q');
      return parsed != null && parsed == 1.0;
    }();
    final key = isOne ? 'unit_singular' : 'unit_plural';
    final name = row[key];
    return name is String ? name : null;
  }

  String _formatQuantity(dynamic q) {
    if (q == null) return '';
    double? value;
    if (q is num) {
      value = q.toDouble();
    } else {
      value = double.tryParse('$q');
    }
    if (value == null) return q.toString();
    // Hide when zero
    if (value == 0) return '';
    // Map common fractions
    const eps = 1e-6;
    if ((value - 0.25).abs() < eps) return '1/4';
    if ((value - 0.5).abs() < eps) return '1/2';
    if ((value - 0.75).abs() < eps) return '3/4';
    // Integers
    if (value == value.roundToDouble()) return value.toInt().toString();
    // Default decimal short
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  @override
  void initState() {
    super.initState();
    _itemsModel = ItemsModel();
    _categoryImagePath = widget.category.imagePath;
    _loadItems();
  }

  void _loadItems() {
    setState(() {
      _itemsFuture = _itemsModel
        .getItemsByLocationCategory(widget.category.uuid)
        .then((items) {
            if (items.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (!mounted) return;
                await Future.delayed(Duration(milliseconds: 1200));
                if (!mounted) return;
                if (_firstItemKey.currentContext == null) return;
                final msg = AppLocalizations.of(context)
                    .translate('trn_hintLongPress');
                final isPending =
                    await CoachMark.isPending('coach_longpress_items_v1');
                await CoachMark.show(
                  context: context,
                  targetKey: _firstItemKey,
                  message: msg,
                  onceKey: 'coach_longpress_items_v1',
                  delayMs: isPending ? 300 : 2500,
                  preferBelow: true,
                  fingerOffsetY: 9,
                  onClosed: () async {
                    final swipeMsg = AppLocalizations.of(context)
                        .translate('trn_hintSwipeDelete');
                    await CoachMark.show(
                      context: context,
                      targetKey: _firstItemKey,
                      message: swipeMsg,
                      onceKey: 'coach_swipe_items_v1',
                      delayMs: 300,
                      swipeMode: true,
                      preferBelow: true,
                      swipeFraction: 0.3,
                    );
                  },
                );
              });
            }
          return items;
        });
    });
  }

  Widget _buildCategoryImage() {
    return Center(
      child: Stack(
        alignment: Alignment.topRight,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: FutureBuilder<String?>(
              future: _imageService.getFullImagePath(
                _categoryImagePath ?? widget.category.imagePath,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const CircularProgressIndicator();
                }

                final imagePath = snapshot.data;
                if (imagePath == null) {
                  return Image.asset(
                    'assets/images/defaultLocCategory_icon.png',
                    height: 150,
                    width: 150,
                    fit: BoxFit.cover,
                  );
                }

                final isAsset = (_categoryImagePath ??
                        widget.category.imagePath)
                    .startsWith('assets/');
                final imageWidget =
                    isAsset
                        ? Image.asset(
                          imagePath,
                          height: 150,
                          width: 150,
                          fit: BoxFit.cover,
                        )
                        : Image.file(
                          File(imagePath),
                          height: 150,
                          width: 150,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Image.asset(
                              'assets/images/defaultLocCategory_icon.png',
                              height: 150,
                              width: 150,
                              fit: BoxFit.cover,
                            );
                          },
                        );

                // Zoom only for user images
                return isAsset
                    ? imageWidget
                    : GestureDetector(
                      onTap: () => showFullscreenImage(context, imagePath),
                      child: imageWidget,
                    );
              },
            ),
          ),
          // Camera icon overlay for choosing source (always visible)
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
              color: AppColors.predefinedListColors['fridgeLocCatName']!
                  .withOpacity(0.98),
              elevation: 2,
              position: PopupMenuPosition.under,
              offset: const Offset(-4, -4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              onSelected: (value) async {
                final picker = ImagePicker();
                XFile? picked;
                if (value == 'camera') {
                  picked = await picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 100,
                    preferredCameraDevice: CameraDevice.rear,
                    requestFullMetadata: false,
                  );
                } else if (value == 'gallery') {
                  picked = await picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 100,
                    requestFullMetadata: false,
                  );
                }
                if (picked != null && mounted) {
                  // Save image and update category
                  final newPath = await FileUtils.saveImageToAppDirectory(
                    picked,
                  );
                  // Also store in device gallery for reuse (only when captured by camera)
                  if (value == 'camera') {
                    final full = await _imageService.getFullImagePath(newPath);
                    if (full != null) {
                      await _imageService.saveToGallery(full);
                    }
                  }
                  // Delete old user image if any
                  final oldPath =
                      _categoryImagePath ?? widget.category.imagePath;
                  if (!oldPath.startsWith('assets/')) {
                    await _imageService.deleteImage(oldPath);
                  }
                  final model = LocationCategoriesModel();
                  // Update only the image to avoid side effects on name/color
                  await model.updateCategoryImage(
                    widget.category.uuid,
                    newPath,
                  );
                  setState(() {
                    _categoryImagePath = newPath;
                  });
                }
              },
              itemBuilder:
                  (context) => [
                    PopupMenuItem(
                      value: 'camera',
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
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
                            style: TextStyle(color: AppColorConstants.white),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'gallery',
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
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
                            style: TextStyle(color: AppColorConstants.white),
                          ),
                        ],
                      ),
                    ),
                  ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemImage(String? imagePath) {
    if (imagePath == null) {
      return Image.asset(
        'assets/items/defaultItem_icon.png',
        width: 30,
        height: 30,
      );
    }

    return FutureBuilder<String?>(
      future: _imageService.getFullImagePath(imagePath),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(),
          );
        }

        final fullPath = snapshot.data;
        if (fullPath == null) {
          return Image.asset(
            'assets/items/defaultItem_icon.png',
            width: 30,
            height: 30,
          );
        }

        return imagePath.startsWith('assets/')
            ? Image.asset(
              fullPath,
              width: 30,
              height: 30,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'assets/items/defaultItem_icon.png',
                  width: 30,
                  height: 30,
                );
              },
            )
            : Image.file(
              File(fullPath),
              width: 30,
              height: 30,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'assets/items/defaultItem_icon.png',
                  width: 30,
                  height: 30,
                );
              },
            );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            // Back button
            IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
                context.pop();
          },
        ),
            // Centered title
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: FutureBuilder<String?>(
          future: AppLocalizations.of(
            context,
          ).translateDynamic(widget.category.trnIdName),
          builder: (context, snapshot) {
                        return Text(
                      snapshot.data ?? 'Loading...',
                      style: TextStyle(fontSize: 20),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
            );
          },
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
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _itemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final items = snapshot.data ?? [];

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  SizedBox(height: 20),
                      _buildCategoryImage(),
                      SizedBox(height: 24),
                      if (items.isEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                  Text(
                    AppLocalizations.of(
                      context,
                    ).translate('trn_itemScreenEmptyTxt'),
                    style: AppTextStyles.getWelcomeText(context),
                    textAlign: TextAlign.center,
                  ),
                            SizedBox(height: 20),
                            AppButtonStyles.createGradientButton(
                        baseColor:
                            AppColors.predefinedListColors['addItemBtn']!,
                        height: AppButtonStyles.largeButtonHeight,
                        onPressed: () {
                          showAddItemBottomSheet(context);
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/images/items_icon.png',
                                width: 60,
                                height: 60,
                              ),
                              SizedBox(width: 20),
                              Flexible(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final text = AppLocalizations.of(
                                      context,
                                    ).translate('trn_addItemBtn');
                                    return Text(
                                      text,
                                            style: AppTextStyles.buttonText
                                                .copyWith(
                                                  fontSize:
                                                      text.length > 24
                                                          ? 22
                                                          : 20,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.visible,
                                      softWrap: true,
                                    );
                                  },
                                ),
                              ),
                              SizedBox(width: 20),
                                    Icon(
                                      Icons.add,
                                      color: AppColorConstants.white,
                                      size: 36,
                                    ),
                            ],
                      ),
                    ),
                  ),
                ],
                        )
                      else
                        Column(
              children: [
                Text(
                              AppLocalizations.of(
                                context,
                              ).translate('trn_itemScreenTxt'),
                  style: AppTextStyles.getWelcomeText(context),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 20),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              if (items.isNotEmpty)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final item = items[index];
                          final colorIndex =
                              item['is_system'] == 1
                                  ? item['uuid'].toString().hashCode.abs() %
                                      AppColors.userDefinedColors.length
                                  : item['color_index'] ?? 0;

                              final dragController = ValueNotifier<double>(0.0);
                      final maxDrag = MediaQuery.of(context).size.width * 0.15;

                              return GestureDetector(
                                onHorizontalDragUpdate: (details) {
                                  dragController.value = (dragController.value -
                                          details.delta.dx)
                                      .clamp(0.0, maxDrag);
                                },
                                onHorizontalDragEnd: (details) {
                                  if (dragController.value > maxDrag * 0.5) {
                                    dragController.value = maxDrag;
                                  } else {
                                    dragController.value = 0.0;
                                  }
                                },
                                child: Stack(
                                  children: [
                                    // Delete button background
                                    Positioned.fill(
                                      child: Container(
                                        alignment: Alignment.centerRight,
                                        padding: EdgeInsets.only(right: 20),
                                        margin: EdgeInsets.only(bottom: 8),
                                height: AppButtonStyles.smallButtonHeight,
                                        decoration: BoxDecoration(
                                          color: AppColorConstants.red,
                                  borderRadius: BorderRadius.circular(16),
                                          ),
                                        child: GestureDetector(
                                          onTap: () async {
                                            final shouldDelete = await showDialog(
                                              context: context,
                                              builder: (BuildContext context) {
                                        return Theme(
                                          data: Theme.of(context).copyWith(
                                            dialogTheme:
                                                AppDialogStyles.getDialogTheme(
                                                  context,
                                                ),
                                          ),
                                          child: AlertDialog(
                                                  title: Text(
                                                    AppLocalizations.of(
                                                      context,
                                                    ).translate(
                                                      'trn_deleteItemTitle',
                                                    ),
                                                  ),
                                            content: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                    AppLocalizations.of(
                                                      context,
                                                    ).translate(
                                                      'trn_deleteItemConfirm',
                                                    ),
                                                ),
                                              ],
                                                  ),
                                                  actions: <Widget>[
                                                    TextButton(
                                                style:
                                                    AppDialogStyles.getDialogButtonStyle(
                                                      context,
                                                    ),
                                                      onPressed:
                                                          () => Navigator.of(
                                                            context,
                                                          ).pop(false),
                                                      child: Text(
                                                        AppLocalizations.of(
                                                          context,
                                                  ).translate('trn_cancel'),
                                                      ),
                                                    ),
                                                    TextButton(
                                                style:
                                                    AppDialogStyles.getDialogButtonStyle(
                                                      context,
                                                    ),
                                                      onPressed:
                                                          () => Navigator.of(
                                                            context,
                                                          ).pop(true),
                                                      child: Text(
                                                        AppLocalizations.of(
                                                          context,
                                                  ).translate('trn_delete'),
                                                  style: TextStyle(
                                                    color: AppColorConstants.red,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                          ),
                                                );
                                              },
                                            );

                                            if (shouldDelete == true) {
                                      await _itemsModel.deleteItem(
                                                item['uuid'],
                                              );
                                      setState(() {
                                                _loadItems();
                                              });
                                      // Show deletion message
                                      if (mounted) {
                                        TopMessage.show(
                                          context,
                                          AppLocalizations.of(
                                            context,
                                          ).translate('trn_itemDeleted'),
                                          backgroundColor: Colors.orange,
                                        );
                                      }
                                            }
                                            dragController.value = 0.0;
                                          },
                                          child: Icon(
                                            Icons.delete,
                                            color: AppColorConstants.white,
                                            size: 30,
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Item button
                                    ValueListenableBuilder<double>(
                                      valueListenable: dragController,
                                      builder: (context, dragValue, child) {
                                        return AnimatedContainer(
                                          duration: Duration(milliseconds: 200),
                                          curve: Curves.easeOutCubic,
                                          transform: Matrix4.translationValues(
                                            -dragValue,
                                            0,
                                            0,
                                          ),
                                          child: Padding(
                                            padding: EdgeInsets.only(bottom: 8),
                                    child: GestureDetector(
                                      key: index == 0 ? _firstItemKey : null,
                                      onLongPress:
                                          () => _showEditItemBottomSheet(
                                            context,
                                            item,
                                          ),
                                            child: AppButtonStyles.createGradientButton(
                                              baseColor:
                                                  AppColors
                                                      .userDefinedColors[colorIndex],
                                              height:
                                            AppButtonStyles.smallButtonHeight,
                                        width: AppButtonStyles.wideButtonWidth,
                                        onPressed: () async {
                                          await CoachMark.markPending('coach_longpress_items_v1');
                                          await context.push(
                                            '/item/${item['uuid']}',
                                            extra: item,
                                          );
                                                      setState(() {
                                                        _loadItems();
                                                      });
                                              },
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.start,
                                                children: [
                                                  SizedBox(width: 15),
                                                  SizedBox(
                                                    width: 30,
                                                    height: 30,
                                              child: _buildItemImage(
                                                              item['image_path'],
                                                            ),
                                                  ),
                                                  SizedBox(width: 10),
                                                  Expanded(
                                              child: FutureBuilder<String?>(
                                                future: AppLocalizations.of(
                                                  context,
                                                ).translateDynamic(
                                                  item['trn_id'],
                                                ),
                                                builder: (context, snapshot) {
                                                  return Text(
                                                    snapshot.data ??
                                                          item['name'],
                                                      style:
                                                          AppTextStyles
                                                              .buttonTextSmall,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      textAlign: TextAlign.left,
                                                  );
                                                },
                                                  ),
                                            ),
                                            SizedBox(width: 10),
                                            Builder(
                                              builder: (context) {
                                                final qty = item['quantity'];
                                                final hasQty =
                                                    qty != null &&
                                                    (qty is num
                                                        ? qty > 0
                                                        : double.tryParse(
                                                              '$qty',
                                                            ) !=
                                                            null);
                                                if (!hasQty) {
                                                  return SizedBox(width: 15);
                                                }
                                                return FutureBuilder<String?>(
                                                  future:
                                                      _getUnitLabelForQuantity(
                                                        qty,
                                                        item['unit_id']
                                                            as String?,
                                                      ),
                                                  builder: (context, snap) {
                                                    final formatted =
                                                        _formatQuantity(qty);
                                                    final unit =
                                                        (snap.data ?? '')
                                                            .trim();
                                                    final text =
                                                        unit.isEmpty
                                                            ? formatted
                                                            : '$formatted $unit';
                                                    return Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            right: 15,
                                                          ),
                                                      child: Text(
                                                        text,
                                                        style:
                                                            AppTextStyles
                                                                .buttonTextSmall,
                                                        overflow:
                                                            TextOverflow
                                                                .ellipsis,
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                            ),
                                                ],
                                        ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              );
                    }, childCount: items.length),
                  ),
                ),
              if (items.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0),
                    child: Padding(
                          padding: EdgeInsets.only(top: 24, bottom: 16),
                          child: AppButtonStyles.createGradientButton(
                            baseColor:
                                AppColors.predefinedListColors['addItemBtn']!,
                            height: AppButtonStyles.largeButtonHeight,
                            onPressed: () {
                              showAddItemBottomSheet(context);
                            },
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/images/items_icon.png',
                                    width: 60,
                                    height: 60,
                                  ),
                                  SizedBox(width: 20),
                                  Flexible(
                                    child: LayoutBuilder(
                                      builder: (context, constraints) {
                                        final text = AppLocalizations.of(
                                          context,
                                        ).translate('trn_addItemBtn');
                                        return Text(
                                          text,
                                      style: AppTextStyles.buttonText.copyWith(
                                        fontSize: text.length > 24 ? 22 : 20,
                                              ),
                                          maxLines: 2,
                                          overflow: TextOverflow.visible,
                                          softWrap: true,
                                        );
                                      },
                                    ),
                                  ),
                                  SizedBox(width: 20),
                              Icon(Icons.add, color: AppColorConstants.white, size: 36),
                                ],
                              ),
                            ),
                          ),
                    ),
                  ),
                ),
              ],
          );
        },
      ),
    );
  }

  // Bottom Overlay for Adding New Item
  void showAddItemBottomSheet(BuildContext context) {
    final TextEditingController nameController = TextEditingController();
    final suggestions = ValueNotifier<List<Map<String, dynamic>>>([]);
    final locale = Localizations.localeOf(context).languageCode;

    // Function to get suggestions from the database
    Future<void> updateSuggestions(String query) async {
      suggestions.value = await _itemsModel.searchItems(
        query,
        locale,
        widget.category.uuid,
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColorConstants.transparent,
      transitionAnimationController:
          AnimationController(
              duration: Duration(milliseconds: 300),
              vsync: Navigator.of(context),
              animationBehavior: AnimationBehavior.preserve,
            )
            ..drive(CurveTween(curve: Curves.easeOutCubic))
            ..forward(),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final screenHeight = MediaQuery.of(context).size.height;
        final maxHeight = screenHeight * 0.9;

        return Container(
          constraints: BoxConstraints(maxHeight: maxHeight),
          decoration: AppContainerStyles.bottomSheetDecoration(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                AppLocalizations.of(context).translate('trn_newItemTxt'),
                style: AppTextStyles.bottomSheetTitle,
                ),
              ),

              // Text input field first
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: TextField(
                  controller: nameController,
                  keyboardType: TextInputType.text,
                  textCapitalization: TextCapitalization.sentences,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(
                      RegExp(r'[\u0000-\u001F]'),
                    ), // Deny control characters
                  ],
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(
                      context,
                    ).translate('trn_newItemLabel'),
                    labelStyle: AppTextStyles.inputLabel,
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: AppColorConstants.whiteSemiTransparent,
                  ),
                  onChanged: (value) {
                    updateSuggestions(value);
                  },
                ),
              ),
              SizedBox(height: 16),

              // Suggestions area above the text field
              Flexible(
                child: ValueListenableBuilder<List<Map<String, dynamic>>>(
                valueListenable: suggestions,
                builder: (context, suggestionList, child) {
                  return AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                      constraints: BoxConstraints(
                        maxHeight:
                            maxHeight - 200, // Reserve space for other widgets
                      ),
                      child:
                        suggestionList.isEmpty
                              ? SizedBox.shrink()
                              : ListView.builder(
                                padding: EdgeInsets.symmetric(horizontal: 16.0),
                                shrinkWrap: true,
                      physics: BouncingScrollPhysics(),
                                itemCount: suggestionList.length,
                                itemBuilder: (context, index) {
                                  final suggestion = suggestionList[index];
                              final colorIndex =
                                      suggestion['uuid']
                                          .toString()
                                          .hashCode
                                          .abs() %
                                  AppColors.userDefinedColors.length;

                              return Padding(
                                padding: EdgeInsets.only(bottom: 8),
                                child: AppButtonStyles.createGradientButton(
                                  baseColor:
                                          AppColors
                                              .userDefinedColors[colorIndex],
                                  height: AppButtonStyles.smallButtonHeight,
                                  onPressed: () async {
                                    final newItem = await _itemsModel
                                            .createUserItem(
                                      suggestion['translated_name'],
                                      widget.category.uuid,
                                      locale,
                                      suggestion['image_path'],
                                      suggestion['item_cat_id'],
                                      colorIndex,
                                    );

                                    Navigator.pop(context);

                                        // Navigate directly to details screen to continue editing
                                        if (mounted) {
                                          final itemWithFlag =
                                              Map<String, dynamic>.from(
                                                newItem,
                                              );
                                          itemWithFlag['stayOnDetails'] = true;
                                          await context.push(
                                            '/item/${newItem['uuid']}',
                                            extra: itemWithFlag,
                                          );
                                    setState(() {
                                      _loadItems();
                                    });
                                        }
                                  },
                                  child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                    children: [
                                      SizedBox(width: 15),
                                      SizedBox(
                                        width: 30,
                                        height: 30,
                                            child: _buildItemImage(
                                                  suggestion['image_path'],
                                                ),
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          suggestion['translated_name'] ??
                                              suggestion['name'],
                                              style:
                                                  AppTextStyles.buttonTextSmall,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.left,
                                        ),
                                      ),
                                      Icon(Icons.add, color: Colors.white),
                                      SizedBox(width: 15),
                                    ],
                                  ),
                                ),
                              );
                                },
                    ),
                  );
                },
              ),
              ),

              // Save button at the bottom
              Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                  top: 16,
                ),
                child: AppButtonStyles.createGradientButton(
                baseColor: AppColors.predefinedListColors['saveBtn']!,
                onPressed: () async {
                  if (nameController.text.isNotEmpty) {
                    final colorIndex =
                        DateTime.now().millisecondsSinceEpoch %
                        AppColors.userDefinedColors.length;

                      final newItem = await _itemsModel.createUserItem(
                      nameController.text,
                      widget.category.uuid,
                      locale,
                        null,
                        null,
                      colorIndex,
                    );

                    Navigator.pop(context);

                      // Navigate directly to details screen to continue editing
                      if (mounted) {
                        final itemWithFlag = Map<String, dynamic>.from(newItem);
                        itemWithFlag['stayOnDetails'] = true;
                        await context.push(
                          '/item/${newItem['uuid']}',
                          extra: itemWithFlag,
                        );
                    setState(() {
                      _loadItems();
                    });
                      }
                  }
                },
                width: AppButtonStyles.wideButtonWidth,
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
                        AppLocalizations.of(context).translate('trn_createBtn'),
                      style: AppTextStyles.buttonText,
                    ),
                  ],
                ),
              ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditItemBottomSheet(
    BuildContext context,
    Map<String, dynamic> item,
  ) async {
    final translation = await AppLocalizations.of(
      context,
    ).translateDynamic(item['trn_id']);
    String initialName = translation ?? item['name'] as String;
    final TextEditingController nameController = TextEditingController(
      text: initialName,
    );
    int selectedColorIndex =
        (item['color_index'] is int) ? item['color_index'] as int : 0;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColorConstants.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              decoration: AppContainerStyles.bottomSheetDecoration(context),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        AppLocalizations.of(
                          context,
                        ).translate('trn_editItemName'),
                        style: AppTextStyles.bottomSheetTitle,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: TextField(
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
                      ),
                    ),
                    SizedBox(height: 16),

                    // Color picker
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: List.generate(
                          AppColors.userDefinedColors.length,
                          (idx) {
                            final color = AppColors.userDefinedColors[idx];
                            final isSelected = idx == selectedColorIndex;
                            return GestureDetector(
                              onTap:
                                  () => setState(() {
                                    selectedColorIndex = idx;
                                  }),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color:
                                        isSelected
                                            ? AppColorConstants.black87
                                            : AppColorConstants.white,
                                    width: isSelected ? 2 : 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColorConstants.black26,
                                      blurRadius: 4,
                                      offset: Offset(1, 2),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: 20),

                    // Save button
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: AppButtonStyles.createGradientButton(
                        baseColor: AppColors.predefinedListColors['saveBtn']!,
                        width: AppButtonStyles.wideButtonWidth,
                        height: AppButtonStyles.wideButtonHeight,
                        onPressed: () async {
                          final String? imagePath = item['image_path'];
                          await _itemsModel.updateItemWithTranslation(
                            item['uuid'],
                            nameController.text,
                            imagePath,
                            item['loc_cat_id'],
                            quantity: item['quantity'],
                            unitId: item['unit_id'],
                            expirationDate: item['exp_date'],
                            locale:
                                Localizations.localeOf(context).languageCode,
                            colorIndex: selectedColorIndex,
                          );

                          if (mounted) {
                            TopMessage.show(
                              context,
                              AppLocalizations.of(
                                context,
                              ).translate('trn_itemSaved'),
                              backgroundColor: const Color(0xFF8DBD8C),
                            );
                          }

                          Navigator.pop(context);
                          setState(() {
                            _loadItems();
                          });
                        },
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
                              AppLocalizations.of(
                                context,
                              ).translate('trn_saveBtn'),
                              style: AppTextStyles.buttonText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
