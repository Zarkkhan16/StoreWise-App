import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../l10n/localizations.dart';
import '../theme/theme.dart';
import '../models/loc_categories_model.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../utils/file_utils.dart';
import 'package:storewise/services/deep_link_handler.dart';
import '../services/image_service.dart';
import '../widgets/top_message.dart';
import '../widgets/coach_mark.dart';
import 'package:storewise/services/sync_engine.dart';

class HomeScreen extends StatefulWidget {
  final String? initialTransferId;

  const HomeScreen({Key? key, this.initialTransferId}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

// Check, if an image is a systemimg (assets/....) or a userimg
Widget getCategoryImage(String imagePath) {
  if (imagePath.startsWith('assets/')) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.asset(imagePath, width: 60, height: 60, fit: BoxFit.cover),
    );
  } else {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.file(
        File(imagePath),
        width: 60,
        height: 60,
        fit: BoxFit.cover,
      ),
    );
  }
}

class _HomeScreenState extends State<HomeScreen> {
  final _imageService = ImageService();
  // final _imagePicker = ImagePicker(); // no longer used
  final _locCategoriesModel = LocationCategoriesModel();
  final GlobalKey _firstLocationKey = GlobalKey(debugLabel: 'firstLocation');
  late Future<List<LocationCategory>> _categoriesFuture;
  bool _hasCheckedTransfer = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();


    if (!_hasCheckedTransfer && widget.initialTransferId != null) {

      _hasCheckedTransfer = true;
      // Wait for the next frame to ensure the screen is fully built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showImportConfirmationDialog(widget.initialTransferId!);
        } else {
        }
      });
    } else {
    }
  }

  Future<void> _showImportConfirmationDialog(String transferId) async {

    final shouldImport = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(dialogTheme: AppDialogStyles.getDialogTheme(context)),
          child: AlertDialog(
            title: Text(
              AppLocalizations.of(context).translate('trn_importTitle'),
            ),
            content: Text(
              AppLocalizations.of(context).translate('trn_importConfirm'),
            ),
            actions: <Widget>[
              TextButton(
                style: AppDialogStyles.getDialogButtonStyle(context),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  AppLocalizations.of(context).translate('trn_cancel'),
                ),
              ),
              TextButton(
                style: AppDialogStyles.getDialogButtonStyle(context),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  AppLocalizations.of(context).translate('trn_yes'),
                  style: TextStyle(color: AppColorConstants.green),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (shouldImport == true) {
      try {
        // Show loading indicator
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Center(child: CircularProgressIndicator()),
        );

        // Process the import
        await DeepLinkHandler().handleDeepLink(transferId, context);

        // Refresh categories after import
        _loadCategories();
      } catch (e) {
        if (context.mounted) {
          TopMessage.show(context, 'Error: ${e.toString()}', backgroundColor: AppColorConstants.red);
        }
      } finally {
        if (context.mounted) {
          Navigator.of(context).pop(); // Close loading dialog
        }
      }
    }
  }

  void _loadCategories() {
    setState(() {
      _categoriesFuture = LocationCategory.getAllCategories();
    });
  }

  void _refreshCategories() async {
    // Force a rebuild of the list
    setState(() {
      _categoriesFuture = LocationCategory.getAllCategories();
    });
  }
  
  Future<void> _pullToRefresh() async {
    try {
      await SyncEngine().sync();
    } catch (_) {}
    _loadCategories();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(width: 50), // Spacer to balance the icon
            Center(
              child: Text(
                AppLocalizations.of(context).translate('trn_titleHome'),
              ),
            ),
            IconButton(
              icon: Image.asset(
                'assets/images/settings_icon.png',
                width: 50,
                height: 50,
              ),
              onPressed: () => context.push('/settings'),
            ),
          ],
        ),
      ),
      body: FutureBuilder<List<LocationCategory>>(
        future: _categoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else {
            final categories = snapshot.data ?? [];

            // Show categories in the right sort_order
            categories.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

            // Schedule coach mark after first frame if we have at least one category
            if (categories.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (!mounted) return;
                await Future.delayed(Duration(milliseconds: 600));
                if (!mounted) return;
                try {
                  // Lazy import to avoid cyclic top-level
                  // ignore: unnecessary_import
                  // ignore: implementation_imports
                } catch (_) {}
              });
            }

            return RefreshIndicator(
              onRefresh: _pullToRefresh,
              color: AppColors.predefinedListColors['saveBtn'],
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              displacement: 64,
              strokeWidth: 2,
              child: ListView(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              children: [
                SizedBox(height: 20),
                Text(
                  AppLocalizations.of(context).translate('trn_welcomeTxt'),
                  style: AppTextStyles.getWelcomeText(context),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 20),
                // Coach mark entry point
                Builder(
                  builder: (ctx) {
                    // Trigger showing the coach mark here to ensure we have context
                    WidgetsBinding.instance.addPostFrameCallback((_) async {
                      if (!mounted) return;

                      // Wait a bit longer on first launch to allow sync to complete
                      // This prevents coach marks from showing during initial data loading
                      final startTime = DateTime.now().millisecondsSinceEpoch;
                      const minWaitMs = 3000; // Wait at least 3 seconds for initial sync

                      // Retry up to ~2s until the first item is laid out
                      const totalTries = 10;
                      for (var i = 0; i < totalTries * 2; i++) {
                        if (!mounted) return;
                        if (_firstLocationKey.currentContext != null) break;
                        await Future.delayed(Duration(milliseconds: 200));
                      }

                      // Ensure minimum wait time has passed (for initial sync)
                      final elapsed = DateTime.now().millisecondsSinceEpoch - startTime;
                      if (elapsed < minWaitMs) {
                        await Future.delayed(Duration(milliseconds: minWaitMs - elapsed));
                      }

                      if (!mounted) return;
                      if (_firstLocationKey.currentContext != null) {
                        final msg = AppLocalizations.of(context)
                            .translate('trn_hintLongPress');
                        final isPending =
                            await CoachMark.isPending('coach_longpress_locations_v1');
                        await CoachMark.show(
                          context: context,
                          targetKey: _firstLocationKey,
                          message: msg,
                          onceKey: 'coach_longpress_locations_v1',
                          delayMs: isPending ? 300 : 1800,
                          onClosed: () async {
                            // Immediately show swipe-to-delete after OK
                            final swipeMsg = AppLocalizations.of(context)
                                .translate('trn_hintSwipeDelete');
                            await CoachMark.show(
                              context: context,
                              targetKey: _firstLocationKey,
                              message: swipeMsg,
                              onceKey: 'coach_swipe_locations_v1',
                              delayMs: 300,
                              swipeMode: true,
                              preferBelow: true,
                              swipeFraction: 0.3,
                            );
                          },
                        );
                      }
                    });
                    return SizedBox.shrink();
                  },
                ),

                // 🔹 Dynamische Buttons für Kategorien
                ...categories.map((category) {
                  return Column(
                    children: [
                      FutureBuilder<String?>(
                        future: AppLocalizations.of(
                          context,
                        ).translateDynamic(category.trnIdDesc),
                        builder: (context, translationSnapshot) {
                          if (translationSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return CircularProgressIndicator();
                          } else if (translationSnapshot.hasError) {
                            return Text('Error: ${translationSnapshot.error}');
                          } else {
                            // Allow deletion for all categories (both system and custom)
                            final dragController = ValueNotifier<double>(0.0);
                            final maxDrag =
                                MediaQuery.of(context).size.width * 0.20;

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
                                      height: AppButtonStyles.largeButtonHeight,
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
                                                data: Theme.of(
                                                  context,
                                                ).copyWith(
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
                                                      'trn_deleteListTitle',
                                                    ),
                                                  ),
                                                  content: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        AppLocalizations.of(
                                                          context,
                                                        ).translate(
                                                          'trn_deleteListConfirm',
                                                        ),
                                                      ),
                                                      SizedBox(height: 16),
                                                      Text(
                                                        AppLocalizations.of(
                                                          context,
                                                        ).translate(
                                                          'trn_deleteListItemsWarning',
                                                        ),
                                                        style: TextStyle(
                                                          color: AppColorConstants.red,
                                                          fontWeight:
                                                              FontWeight.bold,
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
                                                        ).translate(
                                                          'trn_cancel',
                                                        ),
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
                                                        ).translate(
                                                          'trn_delete',
                                                        ),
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
                                            await _locCategoriesModel
                                                .deleteCategory(category.uuid);
                                            _loadCategories();
                                            TopMessage.show(
                                              context,
                                              AppLocalizations.of(context).translate('trn_listDeleted'),
                                              backgroundColor: Colors.orange,
                                            );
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
                                  // Category button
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
                                            key: (category.uuid ==
                                                    (categories.isNotEmpty
                                                        ? categories.first.uuid
                                                        : ''))
                                                ? _firstLocationKey
                                                : null,
                                            onLongPress: () {
                                              showEditCategoryBottomSheet(
                                                context,
                                                category,
                                                _refreshCategories,
                                              );
                                            },
                                            child: AppButtonStyles.createGradientButton(
                                              baseColor:
                                                  AppColors.getColorForCategory(
                                                    category,
                                                  ),
                                              height:
                                                  AppButtonStyles
                                                      .largeButtonHeight,
                                              onPressed: () async {
                                                // user navigates away before tip shows → mark pending
                                                await CoachMark.markPending('coach_longpress_locations_v1');
                                                await context.push(
                                                  '/location_items',
                                                  extra: category,
                                                );
                                                if (mounted) {
                                                  _refreshCategories();
                                                }
                                              },
                                              child: Padding(
                                                padding: EdgeInsets.all(16),
                                                child: Row(
                                                  children: [
                                                    _buildCategoryImage(
                                                      category.imagePath,
                                                    ),
                                                    SizedBox(width: 20),
                                                    Flexible(
                                                      child: Text(
                                                        translationSnapshot
                                                                .data ??
                                                            'Category',
                                                        style:
                                                            AppTextStyles
                                                                .buttonText,
                                                      ),
                                                    ),
                                                  ],
                                                ),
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
                          }
                        },
                      ),
                      SizedBox(height: 10),
                    ],
                  );
                }),

                SizedBox(height: 20),

                // 🔹 Button für neue Kategorie hinzufügen
                AppButtonStyles.createGradientButton(
                  baseColor:
                      AppColors.predefinedListColors['addSuppliesListBtn']!,
                  height: AppButtonStyles.largeButtonHeight,
                  onPressed: () {
                    showAddCategoryBottomSheet(context, _loadCategories);
                  },
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/supplies_icon.png',
                          width: 60,
                          height: 60,
                        ),
                        SizedBox(width: 20),
                        Flexible(
                          child: Text(
                            AppLocalizations.of(
                              context,
                            ).translate('trn_addSupliesListBtn'),
                            style: AppTextStyles.buttonText,
                          ),
                        ),
                        SizedBox(width: 20),
                        Icon(Icons.add, color: AppColorConstants.white, size: 36),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            );
          }
        },
      ),
    );
  }

  Widget _buildCategoryImage(String imagePath) {
    return FutureBuilder<String?>(
      future: _imageService.getFullImagePath(imagePath),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(),
          );
        }

        final fullPath = snapshot.data;
        if (fullPath == null) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/images/defaultLocCategory_icon.png',
              width: 60,
              height: 60,
              fit: BoxFit.cover,
            ),
          );
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child:
              imagePath.startsWith('assets/')
                  ? Image.asset(
                    fullPath,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                  )
                  : Image.file(
                    File(fullPath),
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Image.asset(
                        'assets/images/defaultLocCategory_icon.png',
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                      );
                    },
                  ),
        );
      },
    );
  }
}

// Bottom Overlay for Adding New Supplies List
void showAddCategoryBottomSheet(
  BuildContext context,
  Function onCategoryAdded,
) {
  final TextEditingController nameController = TextEditingController();
  XFile? selectedImage;
  bool selectedFromCamera = false;
  final ImagePicker picker = ImagePicker();
  // final dbHelper = DatabaseHelper();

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
      return StatefulBuilder(
        builder: (context, setState) {
          return Container(
            decoration: AppContainerStyles.bottomSheetDecoration(context),
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              top: 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppLocalizations.of(
                    context,
                  ).translate('trn_newSuppliesListTxt'),
                  style: AppTextStyles.bottomSheetTitle,
                ),
                SizedBox(height: 16),

                //  Textfeld für den Kategorienamen
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(
                      context,
                    ).translate('trn_newSuppliesListLabel'),
                    labelStyle: AppTextStyles.inputLabel,
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: AppColorConstants.whiteSemiTransparent,
                  ),
                ),
                SizedBox(height: 16),

                // 🔹 Bildvorschau (wenn Bild gewählt wurde)
                if (selectedImage != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(selectedImage!.path),
                      height: 100,
                      width: 100,
                      fit: BoxFit.cover,
                    ),
                  ),

                SizedBox(height: 16),

                // 🔹 Buttons für Kamera- & Galerie-Auswahl
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    AppButtonStyles.createGradientButton(
                      baseColor: AppColors.predefinedListColors['cameraBtn']!,
                      onPressed: () async {
                        final XFile? image = await picker.pickImage(
                          source: ImageSource.camera,
                          imageQuality: 100,
                          preferredCameraDevice: CameraDevice.rear,
                          requestFullMetadata: false,
                        );
                        if (image != null) {
                          setState(() {
                            selectedImage = image;
                            selectedFromCamera = true;
                          });
                        }
                      },
                      width: 150,
                      height: AppButtonStyles.smallButtonHeight,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset(
                              'assets/images/camera_icon.png',
                              width: 30,
                              height: 30,
                              fit: BoxFit.cover,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            AppLocalizations.of(
                              context,
                            ).translate('trn_cameraBtn'),
                            style: AppTextStyles.buttonTextSmall,
                          ),
                        ],
                      ),
                    ),
                    AppButtonStyles.createGradientButton(
                      baseColor: AppColors.predefinedListColors['galleryBtn']!,
                      onPressed: () async {
                        final XFile? image = await picker.pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 100,
                          requestFullMetadata: false,
                        );
                        if (image != null) {
                          setState(() {
                            selectedImage = image;
                            selectedFromCamera = false;
                          });
                        }
                      },
                      width: 150,
                      height: AppButtonStyles.smallButtonHeight,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset(
                              'assets/images/medialibrary_icon.png',
                              width: 30,
                              height: 30,
                              fit: BoxFit.cover,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            AppLocalizations.of(
                              context,
                            ).translate('trn_galleryBtn'),
                            style: AppTextStyles.buttonTextSmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),

                // 🔹 Speichern-Button
                AppButtonStyles.createGradientButton(
                  baseColor: AppColors.predefinedListColors['saveBtn']!,
                  onPressed: () async {
                    if (nameController.text.isNotEmpty) {
                      String? imagePath;

                      if (selectedImage != null) {
                        // If an image was selected, save it
                        imagePath = await FileUtils.saveImageToAppDirectory(
                          selectedImage!,
                        );
                        // Also save to device gallery for reuse (only when captured by camera)
                        if (selectedFromCamera) {
                          final imageService = ImageService();
                          final full =
                              await imageService.getFullImagePath(imagePath);
                          if (full != null) {
                            await imageService.saveToGallery(full);
                          }
                        }
                      }

                      final locCategoriesModel = LocationCategoriesModel();
                      await locCategoriesModel.createUserCategory(
                        context,
                        nameController.text,
                        imagePath ??
                            'assets/images/defaultLocCategory_icon.png',
                      );

                      if (context.mounted) {
                        TopMessage.show(
                          context,
                          AppLocalizations.of(context).translate('trn_listCreated'),
                          backgroundColor: const Color(0xFF8DBD8C),
                        );
                        onCategoryAdded();
                        Navigator.pop(context);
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
                        AppLocalizations.of(context).translate('trn_saveBtn'),
                        style: AppTextStyles.buttonText,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10),
              ],
            ),
          );
        },
      );
    },
  );
}

// Bottom Overlay for Editing Location Category
void showEditCategoryBottomSheet(
  BuildContext context,
  LocationCategory category,
  Function onCategoryUpdated,
) {
  final TextEditingController nameController = TextEditingController();
  int selectedColorIndex = category.colorIndex ?? 0;
  bool isInitialized = false; // Track if we've initialized the text controller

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
      return StatefulBuilder(
        builder: (context, setState) {
          // Initialize the text controller with the translated description
          if (!isInitialized) {
            isInitialized = true; // Prevent multiple initializations
            AppLocalizations.of(
              context,
            ).translateDynamic(category.trnIdDesc).then((translatedDesc) {
              setState(() {
                nameController.text = translatedDesc ?? category.name;
              });
            });
          }

          return Container(
            decoration: AppContainerStyles.bottomSheetDecoration(context),
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              top: 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppLocalizations.of(
                    context,
                  ).translate('trn_editSuppliesListTxt'),
                  style: AppTextStyles.bottomSheetTitle,
                ),
                SizedBox(height: 16),

                // Name field
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(
                      context,
                    ).translate('trn_newSuppliesListLabel'),
                    labelStyle: AppTextStyles.inputLabel,
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: AppColorConstants.whiteSemiTransparent,
                  ),
                ),
                SizedBox(height: 16),

                // Current image preview
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: getCategoryImage(category.imagePath),
                ),
                SizedBox(height: 16),

                // Color picker
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(
                    AppColors.userDefinedColors.length,
                    (idx) {
                      final color = AppColors.userDefinedColors[idx];
                      final isSelected = idx == selectedColorIndex;
                      return GestureDetector(
                        onTap: () => setState(() => selectedColorIndex = idx),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? AppColorConstants.black87 : AppColorConstants.white,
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
                SizedBox(height: 16),

                // Save button
                AppButtonStyles.createGradientButton(
                  baseColor: AppColors.predefinedListColors['saveBtn']!,
                  onPressed: () async {
                    print('Save button pressed'); // Debug print
                    print(
                      'Current text: ${nameController.text}',
                    ); // Debug print

                    if (nameController.text.isNotEmpty) {
                      final imagePath = category.imagePath;

                      print('Updating category with:'); // Debug print
                      print('UUID: ${category.uuid}'); // Debug print
                      print('New name: ${nameController.text}'); // Debug print
                      print('Image path: $imagePath'); // Debug print

                      final locCategoriesModel = LocationCategoriesModel();
                      try {
                        await locCategoriesModel.updateCategory(
                          category.uuid,
                          nameController.text,
                          imagePath,
                          newColorIndex: selectedColorIndex,
                        );

                        if (context.mounted) {
                          TopMessage.show(
                            context,
                            AppLocalizations.of(context).translate('trn_listUpdated'),
                            backgroundColor: const Color(0xFF8DBD8C),
                          );
                          onCategoryUpdated();
                          Navigator.pop(context);
                        }
                      } catch (e) {
                        print('Error updating category: $e'); // Debug print
                      }
                    } else {
                      print('Text field is empty'); // Debug print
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
                        AppLocalizations.of(context).translate('trn_saveBtn'),
                        style: AppTextStyles.buttonText,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10),
              ],
            ),
          );
        },
      );
    },
  );
}
