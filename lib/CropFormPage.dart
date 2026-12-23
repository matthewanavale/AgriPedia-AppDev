// ignore_for_file: file_names
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'CropData.dart';
import 'CropDate.dart';
import 'CropManager.dart';
import 'FuzzyLogic.dart';

const _green = Color.fromRGBO(0, 105, 46, 1);
const _background = Color.fromRGBO(246, 245, 245, 1);
const _textColor = Color.fromRGBO(38, 50, 56, 1);
const _errorColor = Color.fromRGBO(176, 0, 32, 1);
const _maxNameLength = 40;

/// The app theme has no green and a different font. This theme gives them to
/// the text cursor and the date picker.
final _formTheme = ThemeData(
  fontFamily: 'Inter',
  colorScheme: ColorScheme.fromSeed(seedColor: _green, primary: _green),
  // Without these, the text field keeps the colors of the app theme.
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: _green,
    selectionColor: _green.withOpacity(0.4),
  ),
);

const _bodyStyle =
    TextStyle(fontFamily: 'Inter', fontSize: 16, color: _textColor);
const _helpStyle =
    TextStyle(fontFamily: 'Inter', fontSize: 14, color: _textColor);
const _labelStyle = TextStyle(
  fontFamily: 'Inter',
  fontSize: 16,
  fontWeight: FontWeight.w500,
  color: _textColor,
);

/// The Add and Edit screens.
class CropFormPage extends StatefulWidget {
  /// The key of the "Date planted" field.
  static const dateFieldKey = Key('date-planted');

  final String deviceId;
  final CropData? crop;
  final DateTime Function() now;

  const CropFormPage.add({
    super.key,
    required this.deviceId,
    this.now = DateTime.now,
  }) : crop = null;

  CropFormPage.edit({
    super.key,
    required CropData this.crop,
    this.now = DateTime.now,
  }) : deviceId = crop.devID;

  @override
  State<CropFormPage> createState() => _CropFormPageState();
}

class _CropFormPageState extends State<CropFormPage> {
  final _nameSection = GlobalKey();
  late final String _storedName = widget.crop?.name ?? '';
  late final _name = TextEditingController(text: _storedName);
  late SoilNeed _soilNeed = widget.crop?.soilNeed ?? SoilNeed.damp;

  /// The date as it is stored. It changes only when the user picks a date.
  late String _date = widget.crop?.plantedDate ?? writeCropDate(widget.now());
  String? _nameError;

  bool get _isEdit => widget.crop != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _checkName() {
    final name = _name.text.trim();
    if (name.isEmpty) return 'Type a name for this plant';
    // A long name of an older version can stay.
    if (_isEdit && _name.text == _storedName) return null;
    if (name.characters.length > _maxNameLength) {
      return 'Use $_maxNameLength characters or fewer';
    }
    return null;
  }

  void _save() {
    final error = _checkName();
    setState(() => _nameError = error);
    if (error != null) {
      // The button can be far below the name field.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final section = _nameSection.currentContext;
        if (section != null) Scrollable.ensureVisible(section);
      });
      return;
    }

    final manager = context.read<CropDataManager>();
    if (_isEdit) {
      final isSameName = _name.text == _storedName;
      manager.updateCropData(
        widget.deviceId,
        name: isSameName ? null : _name.text.trim(),
        plantedDate: _date,
        soilNeed: _soilNeed,
      );
    } else {
      manager.addCrop(CropData(
        devID: widget.deviceId,
        name: _name.text.trim(),
        plantedDate: _date,
        temperature: '',
        humidity: '',
        lightIntensity: '',
        soil: '',
        soilNeed: _soilNeed,
      ));
    }
    Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(widget.now());
    final stored = readCropDate(_date);
    final picked = await showDatePicker(
      context: context,
      initialDate: stored == null || stored.isAfter(today) ? today : stored,
      firstDate: DateTime(2000),
      lastDate: today,
      builder: (_, child) => Theme(data: _formTheme, child: child!),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = writeCropDate(picked));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _textColor,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                // A screen reader announces the title when the screen opens.
                namesRoute: true,
                child: Text(
                  _isEdit ? 'Edit crop' : 'Tell us about this plant',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    color: _textColor,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _nameField(),
              const SizedBox(height: 28),
              _soilField(),
              const SizedBox(height: 28),
              _dateField(),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                ),
                child: Text(
                  _isEdit ? 'Save changes' : 'Save crop',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(20.0),
        borderSide: BorderSide(color: color, width: width),
      );

  Widget _nameField() {
    final error = _nameError;
    return Column(
      key: _nameSection,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // One node, so that a screen reader reads the label with the field.
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('What are you growing?', style: _labelStyle),
              const SizedBox(height: 4),
              const Text(
                'Any plant works. Add its spot if you grow it in two places.',
                style: _helpStyle,
              ),
              const SizedBox(height: 10),
              Theme(
                data: _formTheme,
                child: TextField(
                  controller: _name,
                  style: _bodyStyle,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    enabledBorder: _border(
                      error == null ? _textColor : _errorColor,
                      error == null ? 1 : 2,
                    ),
                    focusedBorder:
                        _border(error == null ? _green : _errorColor, 2),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 20, color: _errorColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      error,
                      style: _helpStyle.copyWith(color: _errorColor),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _soilField() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('How does it like its soil?', style: _labelStyle),
          const SizedBox(height: 4),
          const Text(
            'This sets the good range for soil moisture. '
            'Not sure? Keep it damp.',
            style: _helpStyle,
          ),
          for (final need in SoilNeed.values)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Material(
                color: Colors.white,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.0),
                  side: BorderSide(
                    color: need == _soilNeed ? _green : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: RadioListTile<SoilNeed>(
                  value: need,
                  groupValue: _soilNeed,
                  activeColor: _green,
                  onChanged: (value) => setState(() => _soilNeed = value!),
                  title: Text(need.label, style: _labelStyle),
                  subtitle: Text(
                    '${need.examples}\n${need.low} to ${need.high}%',
                    style: _helpStyle,
                  ),
                ),
              ),
            ),
        ],
      );

  Widget _dateField() => MergeSemantics(
        child: Semantics(
          button: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Date planted', style: _labelStyle),
              const SizedBox(height: 10),
              Material(
                color: Colors.white,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.0),
                  side: const BorderSide(color: _textColor),
                ),
                child: InkWell(
                  key: CropFormPage.dateFieldKey,
                  onTap: _pickDate,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text(_date, style: _bodyStyle)),
                          const SizedBox(width: 8),
                          const Icon(Icons.calendar_today, color: _green),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
