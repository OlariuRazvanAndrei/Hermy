import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../config.dart';
import '../models/goal.dart';
import '../services/api_service.dart';
import '../theme.dart';

/// Apps offered as one-tap choices for a screen limit. The package field stays
/// editable, so any other app can still be typed by hand.
const _commonApps = <String, String>{
  'com.instagram.android': 'Instagram',
  'com.zhiliaoapp.musically': 'TikTok',
  'com.google.android.youtube': 'YouTube',
  'com.facebook.katana': 'Facebook',
};

/// Manual form for creating, editing and deleting a goal (issues #22, #24).
///
/// Everything the mascot can do with goals must also be doable by hand
/// (rule 1 in AGENTS.md), so this screen calls the same [ApiService] methods
/// the chat's tool calls end up in.
///
/// Open it with [AddEditGoalScreen.open]. It pops `true` when a goal was
/// saved or deleted, so the caller knows to reload its list.
class AddEditGoalScreen extends StatefulWidget {
  const AddEditGoalScreen({this.goal, super.key});

  /// The goal to edit; `null` or a goal without an id creates a new one.
  final Goal? goal;

  static Future<bool> open(BuildContext context, {Goal? goal}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddEditGoalScreen(goal: goal)),
    );
    return changed ?? false;
  }

  @override
  State<AddEditGoalScreen> createState() => _AddEditGoalScreenState();
}

class _AddEditGoalScreenState extends State<AddEditGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _aiController = TextEditingController();
  late final TextEditingController _titleController;
  late final TextEditingController _minutesController;
  late final TextEditingController _targetController;
  late final TextEditingController _unitController;
  late final TextEditingController _appController;

  late GoalType _type;
  late DateTime _startDate;
  DateTime? _endDate;
  bool _isBusy = false;
  bool _isDrafting = false;
  String? _aiError;
  String? _error;

  /// A goal without an id is an AI draft (`POST /chat/goal-draft`): it only
  /// pre-fills the form and is still created, not updated.
  bool get _isEdit => widget.goal?.id != null;

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    _titleController = TextEditingController(text: goal?.title ?? '');
    _minutesController = TextEditingController(
      text: goal == null ? '' : '${goal.minutes}',
    );
    _targetController = TextEditingController(
      text: goal == null ? '' : '${goal.target}',
    );
    _unitController = TextEditingController(text: goal?.unit ?? 'zile');
    _appController = TextEditingController(text: goal?.app ?? '');
    _type = goal?.type ?? GoalType.activity;
    _startDate = _dateOnly(goal?.startDate ?? ApiService.instance.now());
    _endDate = goal?.endDate;
  }

  @override
  void dispose() {
    _aiController.dispose();
    _titleController.dispose();
    _minutesController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    _appController.dispose();
    super.dispose();
  }

  Goal _goalFromForm() => Goal(
    id: widget.goal?.id,
    userId: widget.goal?.userId,
    title: _titleController.text.trim(),
    type: _type,
    minutes: int.parse(_minutesController.text.trim()),
    app: _type == GoalType.screenLimit ? _appController.text.trim() : null,
    target: int.parse(_targetController.text.trim()),
    unit: _unitController.text.trim(),
    startDate: _startDate,
    endDate: _endDate,
  );

  Future<void> _save() async {
    if (_isBusy || !_formKey.currentState!.validate()) return;
    final goal = _goalFromForm();
    await _run(
      () => _isEdit
          ? ApiService.instance.updateGoal(goal)
          : ApiService.instance.addGoal(goal),
    );
  }

  Future<void> _delete() async {
    final goalId = widget.goal?.id;
    if (_isBusy || goalId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _DeleteGoalDialog(title: widget.goal!.title),
    );
    if (confirmed != true) return;
    await _run(() => ApiService.instance.deleteGoal(goalId));
  }

  /// Runs one API write, then closes the screen with `true` on success or
  /// keeps it open with an inline error, so nothing typed is lost.
  Future<void> _run(Future<void> Function() write) async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await write();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = 'Nu am putut salva. Verifică internetul și mai încearcă.';
      });
    }
  }

  /// Sends the free text to the AI and puts the answer in the form fields.
  /// Nothing is saved: the user still checks the fields and taps save.
  Future<void> _fillWithAi() async {
    final text = _aiController.text.trim();
    if (text.isEmpty || _isDrafting) return;
    setState(() {
      _isDrafting = true;
      _aiError = null;
    });
    try {
      final draft = await ApiService.instance.createGoalDraft(text);
      if (!mounted) return;
      setState(() {
        _applyDraft(draft);
        _isDrafting = false;
      });
    } on ApiException catch (error) {
      _showAiError(error.message);
    } catch (_) {
      _showAiError('Nu am putut vorbi cu AI-ul. Completează golul de mână.');
    }
  }

  void _showAiError(String message) {
    if (!mounted) return;
    setState(() {
      _isDrafting = false;
      _aiError = message;
    });
  }

  void _applyDraft(Goal draft) {
    _titleController.text = draft.title;
    _minutesController.text = '${draft.minutes}';
    _targetController.text = '${draft.target}';
    _unitController.text = draft.unit;
    _appController.text = draft.app ?? '';
    _type = draft.type;
    _startDate = _dateOnly(draft.startDate);
    _endDate = draft.endDate;
  }

  Future<void> _pickStartDate() async {
    final picked = await _pickDate(_startDate, helpText: 'Data de start');
    if (picked == null) return;
    setState(() {
      _startDate = picked;
      // An end date before the new start would be invalid, so drop it.
      if (_endDate != null && _endDate!.isBefore(picked)) _endDate = null;
    });
  }

  Future<void> _pickEndDate() async {
    final picked = await _pickDate(
      _endDate ?? _startDate,
      firstDate: _startDate,
      helpText: 'Data de final',
    );
    if (picked != null) setState(() => _endDate = picked);
  }

  Future<DateTime?> _pickDate(
    DateTime initial, {
    DateTime? firstDate,
    required String helpText,
  }) => showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: firstDate ?? DateTime(2024),
    lastDate: DateTime(2030, 12, 31),
    helpText: helpText,
  );

  Widget _aiSection() {
    final tokens = HermesTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _aiController,
          enabled: !_isDrafting && !_isBusy,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Spune-i lui $kMascotName ce vrei',
            hintText: 'ex: vreau la sală 20 de zile',
          ),
        ),
        const SizedBox(height: HermesSpace.s),
        OutlinedButton(
          onPressed: _isDrafting || _isBusy ? null : _fillWithAi,
          child: Text(_isDrafting ? 'Se gândește...' : 'Completează cu AI'),
        ),
        if (_aiError != null)
          Padding(
            padding: const EdgeInsets.only(top: HermesSpace.s),
            child: Text(_aiError!, style: TextStyle(color: tokens.danger)),
          ),
        const SizedBox(height: HermesSpace.xs),
        Text(
          'Verifici câmpurile de mai jos înainte să salvezi, sau le completezi singur.',
          style: TextStyle(color: tokens.mutedInk),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Editează golul' : 'Gol nou'),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Șterge golul',
              onPressed: _isBusy ? null : _delete,
              icon: PhosphorIcon(
                PhosphorIconsDuotone.trash,
                color: tokens.danger,
                duotoneSecondaryOpacity: 0.25,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(HermesSpace.m),
            children: [
              if (widget.goal == null) ...[
                _aiSection(),
                const SizedBox(height: HermesSpace.l),
              ],
              _typeSelector(),
              const SizedBox(height: HermesSpace.s),
              Text(
                _type == GoalType.activity
                    ? 'O bifezi tu la check-in, când ai făcut-o.'
                    : 'Se verifică automat din screen time, fără bifat.',
                style: TextStyle(color: tokens.mutedInk),
              ),
              const SizedBox(height: HermesSpace.l),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Titlu',
                  hintText: _type == GoalType.activity
                      ? 'ex: Sală'
                      : 'ex: Max 1h Instagram',
                ),
                validator: _requiredText,
              ),
              const SizedBox(height: HermesSpace.m),
              TextFormField(
                controller: _minutesController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _type == GoalType.activity
                      ? 'Minute pe sesiune'
                      : 'Limită pe zi (minute)',
                  suffixText: 'min',
                ),
                validator: _positiveNumber,
              ),
              if (_type == GoalType.screenLimit) ...[
                const SizedBox(height: HermesSpace.m),
                _appField(),
              ],
              const SizedBox(height: HermesSpace.m),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _targetController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Țintă'),
                      validator: _positiveNumber,
                    ),
                  ),
                  const SizedBox(width: HermesSpace.m),
                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      decoration: const InputDecoration(
                        labelText: 'Unitate',
                        hintText: 'zile, sesiuni',
                      ),
                      validator: _requiredText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: HermesSpace.m),
              _DateTile(
                label: 'Start',
                value: _formatDate(_startDate),
                onTap: _isBusy ? null : _pickStartDate,
              ),
              _DateTile(
                label: 'Final',
                value: _endDate == null
                    ? 'Fără dată de final'
                    : _formatDate(_endDate!),
                onTap: _isBusy ? null : _pickEndDate,
                onClear: _endDate == null || _isBusy
                    ? null
                    : () => setState(() => _endDate = null),
              ),
              if (_error != null) ...[
                const SizedBox(height: HermesSpace.m),
                Text(_error!, style: TextStyle(color: tokens.danger)),
              ],
              const SizedBox(height: HermesSpace.l),
              FilledButton.icon(
                onPressed: _isBusy ? null : _save,
                icon: _isBusy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const PhosphorIcon(
                        PhosphorIconsDuotone.checkCircle,
                        size: 20,
                        duotoneSecondaryOpacity: 0.25,
                      ),
                label: Text(_isEdit ? 'Salvează modificările' : 'Adaugă golul'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeSelector() => SegmentedButton<GoalType>(
    segments: [
      for (final type in GoalType.values)
        ButtonSegment(
          value: type,
          label: Text(type.label),
          icon: PhosphorIcon(
            type == GoalType.activity
                ? PhosphorIconsDuotone.personSimpleRun
                : PhosphorIconsDuotone.deviceMobile,
            size: 18,
            duotoneSecondaryOpacity: 0.25,
          ),
        ),
    ],
    selected: {_type},
    onSelectionChanged: _isBusy
        ? null
        : (value) => setState(() => _type = value.first),
  );

  Widget _appField() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: HermesSpace.s,
        runSpacing: HermesSpace.xs,
        children: [
          for (final entry in _commonApps.entries)
            ChoiceChip(
              label: Text(entry.value),
              selected: _appController.text.trim() == entry.key,
              onSelected: (_) =>
                  setState(() => _appController.text = entry.key),
            ),
        ],
      ),
      const SizedBox(height: HermesSpace.s),
      TextFormField(
        controller: _appController,
        keyboardType: TextInputType.url,
        autocorrect: false,
        decoration: const InputDecoration(
          labelText: 'Aplicația (pachet Android)',
          hintText: 'com.instagram.android',
        ),
        // Rebuild so the matching chip lights up while typing.
        onChanged: (_) => setState(() {}),
        validator: _requiredText,
      ),
    ],
  );
}

/// Confirmation before a delete; a dialog instead of a SnackBar because the
/// delete cannot be undone and must not be confirmed by accident.
class _DeleteGoalDialog extends StatelessWidget {
  const _DeleteGoalDialog({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return AlertDialog(
      title: const Text('Ștergi golul?'),
      content: Text('„$title” și check-in-urile lui dispar definitiv.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Renunță'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: tokens.danger),
          child: const Text('Șterge'),
        ),
      ],
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: PhosphorIcon(
        PhosphorIconsDuotone.calendarBlank,
        color: tokens.ink,
        duotoneSecondaryOpacity: 0.25,
      ),
      title: Text(label),
      subtitle: Text(value),
      onTap: onTap,
      trailing: onClear == null
          ? null
          : IconButton(
              tooltip: 'Fără dată de final',
              onPressed: onClear,
              icon: PhosphorIcon(
                PhosphorIconsDuotone.xCircle,
                color: tokens.mutedInk,
                duotoneSecondaryOpacity: 0.25,
              ),
            ),
    );
  }
}

String? _requiredText(String? value) =>
    (value == null || value.trim().isEmpty) ? 'Completează câmpul' : null;

String? _positiveNumber(String? value) {
  final number = int.tryParse(value?.trim() ?? '');
  return (number == null || number <= 0)
      ? 'Scrie un număr mai mare ca 0'
      : null;
}

DateTime _dateOnly(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.'
    '${date.month.toString().padLeft(2, '0')}.${date.year}';
