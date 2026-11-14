import 'package:material_ui/material_ui.dart';

import '../models/models.dart';

class EditorField {
  const EditorField(
    this.key,
    this.label, {
    this.initial = '',
    this.options,
    this.password = false,
    this.multiline = false,
    this.date = false,
    this.email = false,
  });
  final String key, label, initial;
  final Map<String, String>? options;
  final bool password, multiline, date, email;
}

class EditorPage extends StatefulWidget {
  const EditorPage({
    super.key,
    required this.title,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    this.introduction,
    this.footer,
  });
  final String title, submitLabel;
  final String? introduction;
  final List<EditorField> fields;
  final Future<void> Function(Json values) onSubmit;
  final Widget? footer;
  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final form = GlobalKey<FormState>();
  late final controllers = {
    for (final field in widget.fields)
      field.key: TextEditingController(text: field.initial),
  };
  bool busy = false;
  bool showPasswords = false;
  String? error;
  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.onSubmit({
        for (final entry in controllers.entries) entry.key: entry.value.text,
      });
    } catch (failure) {
      if (mounted) setState(() => error = failure.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget input(EditorField field) {
    final controller = controllers[field.key]!;
    if (field.options != null) {
      return DropdownButtonFormField<String>(
        initialValue: controller.text.isEmpty ? null : controller.text,
        isExpanded: true,
        decoration: InputDecoration(labelText: field.label),
        items: field.options!.entries
            .map(
              (entry) => DropdownMenuItem(
                value: entry.key,
                child: Text(entry.value, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: busy ? null : (value) => controller.text = value ?? '',
        validator: (value) =>
            value == null || value.isEmpty ? 'Выберите значение' : null,
      );
    }
    return TextFormField(
      controller: controller,
      enabled: !busy,
      obscureText: field.password && !showPasswords,
      readOnly: field.date,
      maxLines: field.multiline ? 4 : 1,
      keyboardType: field.email
          ? TextInputType.emailAddress
          : TextInputType.text,
      textCapitalization: field.email || field.password
          ? TextCapitalization.none
          : TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: field.label,
        suffixIcon: field.password
            ? IconButton(
                tooltip: showPasswords ? 'Скрыть пароль' : 'Показать пароль',
                onPressed: () => setState(() => showPasswords = !showPasswords),
                icon: Icon(
                  showPasswords
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : field.date
            ? const Icon(Icons.calendar_today_outlined)
            : null,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) return 'Заполните поле';
        if (field.password && value.length < 8) return 'Минимум 8 символов';
        if (field.email &&
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
          return 'Проверьте почту';
        }
        return null;
      },
      onTap: !field.date
          ? null
          : () async {
              final current =
                  DateTime.tryParse(controller.text) ?? DateTime.now();
              final selected = await showDatePicker(
                context: context,
                initialDate: current,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (selected != null) {
                controller.text = selected.toIso8601String().substring(0, 10);
              }
            },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (widget.introduction != null) ...[
              Text(
                widget.introduction!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 28),
            ],
            Form(
              key: form,
              child: Column(
                children: [
                  for (final field in widget.fields)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: input(field),
                    ),
                ],
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            FilledButton(
              onPressed: busy ? null : save,
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.submitLabel),
            ),
            if (widget.footer != null) widget.footer!,
          ],
        ),
      ),
    ),
  );
}
