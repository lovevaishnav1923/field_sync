import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_theme.dart';
import '../models/visit_outcome.dart';
import '../viewmodels/add_visit_view_model.dart';

class AddVisitScreen extends StatefulWidget {
  const AddVisitScreen({super.key});

  @override
  State<AddVisitScreen> createState() => _AddVisitScreenState();
}

class _AddVisitScreenState extends State<AddVisitScreen> {
  final _form = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _note = TextEditingController();
  VisitOutcome? _outcome;

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final saved = await context.read<AddVisitViewModel>().save(
      _shop.text,
      _outcome!,
      _note.text,
    );
    if (mounted && saved) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AddVisitViewModel>();
    return PopScope(
      canPop: !vm.saving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Add visit'),
          automaticallyImplyLeading: !vm.saving,
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _form,
                autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(20),
                  children: [
                    const _Label('Shop name'),
                    TextFormField(
                      controller: _shop,
                      enabled: !vm.saving,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'Enter shop name',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter a shop name'
                          : null,
                    ),
                    const SizedBox(height: 22),
                    const _Label('Outcome'),
                    DropdownButtonFormField<VisitOutcome>(
                      isExpanded: true,
                      hint: const Text('Select an outcome'),
                      items: [
                        for (final outcome in VisitOutcome.values)
                          DropdownMenuItem(
                            value: outcome,
                            child: Text(outcome.label),
                          ),
                      ],
                      onChanged: vm.saving ? null : (value) => _outcome = value,
                      validator: (value) =>
                          value == null ? 'Choose an outcome' : null,
                    ),
                    const SizedBox(height: 22),
                    const _Label('Note'),
                    TextFormField(
                      controller: _note,
                      enabled: !vm.saving,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 4,
                      maxLines: 8,
                      decoration: const InputDecoration(
                        hintText: 'What happened during the visit?',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter a visit note'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    if (vm.error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          vm.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: vm.saving ? null : _save,
                      icon: vm.saving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(vm.saving ? 'Saving…' : 'Save visit'),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Visits save on this device, even when offline.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
  );
}
