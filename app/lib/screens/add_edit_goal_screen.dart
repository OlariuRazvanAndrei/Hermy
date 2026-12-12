import 'package:material_ui/material_ui.dart';

import '../models/goal.dart';
import '../services/api_service.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';

/// Screen for adding a new goal or editing an existing one.
/// Shows a form with fields for title, type, minutes, target, unit, and (for screen_limit) the app package.
class AddEditGoalScreen extends StatefulWidget {
  final Goal? existing;
  final VoidCallback? onSaved;

  const AddEditGoalScreen({
    this.existing,
    this.onSaved,
    super.key,
  });

  @override
  State<AddEditGoalScreen> createState() => _AddEditGoalScreenState();
}

class _AddEditGoalScreenState extends State<AddEditGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _minutesController;
  late TextEditingController _targetController;
  late TextEditingController _unitController;
  late TextEditingController _appController;

  GoalType _type = GoalType.activity;
  bool _isScreenLimit = false;
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final g = widget.existing;
    _titleController = TextEditingController(text: g?.title ?? '');
    _minutesController = TextEditingController(text: g?.minutes.toString() ?? '');
    _targetController = TextEditingController(text: g?.target.toString() ?? '');
    _unitController = TextEditingController(text: g?.unit ?? 'zile');
    _appController = TextEditingController(text: g?.app ?? '');
    _isScreenLimit = g?.isScreenLimit ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _minutesController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    _appController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    _error = null;

    try {
      final goal = Goal(
        id: widget.existing?.id,
        userId: widget.existing?.userId,
        title: _titleController.text.trim(),
        type: _isScreenLimit ? GoalType.screenLimit : GoalType.activity,
        minutes: int.tryParse(_minutesController.text) ?? 0,
        app: _isScreenLimit ? _appController.text.trim() : null,
        target: int.tryParse(_targetController.text) ?? 1,
        unit: _unitController.text.trim() ?? 'zile',
        startDate: DateTime.now(),
        endDate: widget.existing?.endDate != null
            ? DateTime.parse(widget.existing!.endDate)
            : null,
      );

      if (widget.existing == null) {
        await ApiService.instance.addGoal(goal);
      } else {
        await ApiService.instance.updateGoal(goal);
      }

      if (!mounted) return;
      widget.onSaved?.call();
      Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = e.toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Eroare: $_error')),
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final title = isEdit ? 'Editează gol' : 'Adaugă gol nou';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type selection
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<GoalType>(
                      title: const Text('Activitate'),
                      value: GoalType.activity,
                      groupValue: _isScreenLimit ? GoalType.screenLimit : GoalType.activity,
                      onChanged: (GoalType? value) {
                        if (value == null) return;
                        setState(() {
                          _isScreenLimit = value == GoalType.screenLimit;
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<GoalType>(
                      title: const Text('Limită de ecran'),
                      value: GoalType.screenLimit,
                      groupValue: _isScreenLimit ? GoalType.screenLimit : GoalType.activity,
                      onChanged: (GoalType? value) {
                        if (value == null) return;
                        setState(() {
                          _isScreenLimit = value == GoalType.screenLimit;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Fields that always show
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Titlul golului'),
                validator: (v) => v?.trim().isEmpty == true ? 'Cerut' : null,
              ),
              TextFormField(
                controller: _minutesController,
                decoration: const InputDecoration(labelText: 'Minute'),
                keyboardType: const TextInputType.numberWithOptions(decimal: false),
                validator: (v) => int.tryParse(v ?? '') == null ? 'Număr invalid' : null,
              ),
              TextFormField(
                controller: _targetController,
                decoration: const InputDecoration(labelText: 'Target'),
                keyboardType: const TextInputType.numberWithOptions(decimal: false),
                validator: (v) => int.tryParse(v ?? '') == null ? 'Număr invalid' : null,
              ),
              TextFormField(
                controller: _unitController,
                decoration: const InputDecoration(labelText: 'Unitatea (zile/sesiuni)'),
                validator: (v) => v?.trim().isEmpty == true ? 'Cerut' : null,
              ),

              // App field: only for screen_limit
              if (_isScreenLimit) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _appController,
                  decoration: const InputDecoration(
                    labelText: 'Pachet Android (doar la limită)',
                    hintText: 'com.instagram.android',
                  ),
                  validator: (v) =>
                      v?.trim().isEmpty == true ? 'Cerut' : null,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pachetul Android se afișează în card și este folosit la evaluarea automată a screen time-ului.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],

              const SizedBox(height: 24),

              // Save button
              _isSaving
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _save,
                      child: Text(isEdit ? 'Salvează schimbările' : 'Salvează gol'),
                    ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}