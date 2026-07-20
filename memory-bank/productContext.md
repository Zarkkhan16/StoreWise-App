# Product Context

## Purpose
StoreWise helps users efficiently manage their stored items by providing an intuitive way to track expiration dates and inventory. The app addresses the common challenge of managing multiple items with different expiration dates, reducing waste and ensuring timely consumption.

## User Problems Solved

### 1. Expiration Date Management
- **Problem**: Manual entry of expiration dates is time-consuming and error-prone
- **Solution**: Camera-based date recognition with support for multiple formats
- **Benefit**: Quick and accurate date capture, reducing input time and errors

### 2. Inventory Organization
- **Problem**: Difficulty tracking stored items and their quantities
- **Solution**: Structured item management with categories and units
- **Benefit**: Better organization and easier inventory management

### 3. Multilingual Support
- **Problem**: Language barriers in international products
- **Solution**: Support for multiple languages (German/English)
- **Benefit**: Accessible to users regardless of product labeling

### 4. Data Transfer
- **Problem**: Need to transfer inventory data between devices
- **Solution**: Secure data export/import with QR code transfer
- **Benefit**: Easy sharing of inventory data while preserving system settings

## User Experience Goals

### 1. Reliable Date Recognition
- High accuracy across different formats
- Minimal false positives
- Clear feedback on recognition status
- Multiple processing attempts for difficult cases

### 2. Efficient Workflow
- Quick recognition feedback
- Minimal user intervention needed
- Clear error messages
- Easy manual correction option

### 3. Robust Error Handling
- Graceful handling of unrecognized dates
- Clear indication when date format is invalid
- Easy fallback to manual entry
- Helpful feedback for common issues

### 4. Intelligent Processing
- Background detection for text/background
- Dot matrix text handling
- Dynamic threshold adjustment
- Debug image storage for verification

### 5. Efficient Item Management
- Quick item addition process
- Easy quantity adjustment
- Flexible unit selection
- Clear item categorization

### 6. Visual Feedback
- Processing status indicators
- Error messages in user's language
- Preview of captured images
- Confirmation of successful actions

## User Workflows

### Adding New Item
1. Select or create category
2. Enter basic item details
3. Capture product photo
4. Scan expiration date
5. Set quantity and unit
6. Save item

### Updating Expiration Date
1. Open item details
2. Choose camera or manual entry
3. Capture/enter new date
4. Confirm update

### Managing Inventory
1. View item list
2. Filter by category
3. Update quantities
4. Check expiration dates
5. Remove expired items

### Transferring Data
1. Generate transfer QR code
2. Scan code on target device
3. Confirm data import
4. Verify transferred data

## Design Principles

### 1. Simplicity
- Clean, uncluttered interface
- Focus on essential features
- Clear navigation paths
- Minimal user input required

### 2. Reliability
- Accurate date recognition
- Consistent data storage
- Proper error handling
- Data validation

### 3. Efficiency
- Quick item processing
- Minimal steps required
- Batch operations where possible
- Smart defaults

### 4. Accessibility
- Clear visual indicators
- Multiple input methods
- Language support
- Error recovery options

## Future Enhancements

### 1. AI-Enhanced Recognition
- Neural network-based text detection
- Advanced pattern recognition
- Improved dot-matrix handling
- Context-aware date extraction

### 2. Image Processing
- Advanced preprocessing pipeline
- Adaptive thresholding
- Image quality enhancement
- Real-time preview adjustments

### 3. User Experience
- Customizable categories
- Sorting options
- Batch processing
- Advanced filters

### 4. Smart Features
- Expiration notifications
- Usage predictions
- Shopping suggestions
- Inventory optimization

## Product Tiers

### Free
- Core: items, categories, date recognition (OCR + manual), translations, unit pluralization
- Local notifications (3/2/1/0 days)
- Basic backups/sync: iOS via CloudKit; Android via Google Drive `appDataFolder` (Google Sign‑In + Drive API)
- No detailed location specification (location/category only)

### Plus (Pro)
- Includes all Free features
- Adds detailed location specification:
  - Data model: `loc_specs`, `loc_spec_values`
  - UI: capture/display of a path (e.g., “Drawer 3 / back / right”)
  - Search/display optimized via `path_text`

## Date Recognition Requirements

### Core Requirements
1. Accurate recognition of expiration dates in multiple formats:
   - DD.MM.YYYY (e.g., 30.01.2026)
   - DD.MM.YY (e.g., 30.01.26)
   - MM.YYYY (e.g., 01.2026)
   - YYYY.MM (e.g., 2026.01)

2. Support for different date separators:
   - Dots (.)
   - Dashes (-)
   - Forward slashes (/)

3. Handle various text styles:
   - Standard printed text
   - Dot matrix text
   - Low contrast text
   - Text with surrounding characters

### Processing Strategy

1. Standard Processing (Primary)
   - Optimal for most printed dates
   - Balanced threshold (0.7)
   - Best for clear, high-contrast text

2. Minimal Processing (Secondary)
   - For dot matrix and low contrast dates
   - Lower threshold (0.65)
   - Preserves more detail in processing

3. Aggressive Processing (Fallback)
   - For challenging cases
   - Higher contrast (0.6 threshold)
   - More aggressive cleanup

## Success Criteria

1. Recognition Accuracy
   - >95% accuracy for standard printed dates
   - >90% accuracy for dot matrix dates
   - <1% false positive rate

2. Performance
   - Recognition within 2 seconds
   - Smooth camera preview
   - Minimal storage impact

3. User Satisfaction
   - Minimal manual corrections needed
   - Clear feedback on recognition status
   - Intuitive error handling
   - Easy manual date entry when needed 