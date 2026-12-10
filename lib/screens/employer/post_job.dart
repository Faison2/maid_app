import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/job.dart';
import '../../widgets/ui.dart';
import 'job_applicants.dart';

/// Create a new job post, or edit an existing one when [job] is given.
class PostJobScreen extends StatefulWidget {
  const PostJobScreen({super.key, this.job});

  final Job? job;

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _title = TextEditingController(text: widget.job?.title ?? '');
  late final _description = TextEditingController(
    text: widget.job?.description ?? '',
  );
  late final _area = TextEditingController(text: widget.job?.area ?? '');
  late final _schedule = TextEditingController(
    text: widget.job?.schedule ?? '',
  );
  late final _pay = TextEditingController(
    text: widget.job == null ? '' : widget.job!.pay.toStringAsFixed(0),
  );

  late JobCategory _category = widget.job?.category ?? JobCategory.cleaning;
  late PayType _payType = widget.job?.payType ?? PayType.hourly;
  late bool _liveIn = widget.job?.liveIn ?? false;
  late DateTime? _startDate = widget.job?.startDate;
  late final Set<String> _skills =
      (widget.job?.requiredSkills ?? const <String>[]).toSet();

  bool get _isEditing => widget.job != null;

  @override
  void dispose() {
    for (final c in [_title, _description, _area, _schedule, _pay]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now.add(const Duration(days: 3)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final state = AppScope.read(context);
    final pay = double.parse(_pay.text.trim());

    if (_isEditing) {
      state.updateJob(widget.job!, (job) {
        job.title = _title.text.trim();
        job.category = _category;
        job.description = _description.text.trim();
        job.area = _area.text.trim();
        job.pay = pay;
        job.payType = _payType;
        job.schedule = _schedule.text.trim();
        job.startDate = _startDate;
        job.requiredSkills = _skills.toList();
        job.liveIn = _liveIn;
      });
      Navigator.of(context).pop();
      showAppSnack(context, 'Job updated.', success: true);
      return;
    }

    final job = state.postJob(
      title: _title.text.trim(),
      category: _category,
      description: _description.text.trim(),
      area: _area.text.trim(),
      pay: pay,
      payType: _payType,
      schedule: _schedule.text.trim(),
      startDate: _startDate,
      requiredSkills: _skills.toList(),
      liveIn: _liveIn,
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => JobApplicantsScreen(jobId: job.id)),
    );
    showAppSnack(context, 'Job posted — maids can see it now.', success: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: Text(_isEditing ? 'Edit job' : 'Post a job')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FieldLabel('Job title'),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g. Weekly house cleaning',
                ),
                validator: (v) => (v == null || v.trim().length < 4)
                    ? 'Give the job a clear title'
                    : null,
              ),
              const SizedBox(height: 20),
              const FieldLabel('Category'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in JobCategory.values)
                    SelectChip(
                      label: category.label,
                      selected: _category == category,
                      onTap: () => setState(() => _category = category),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              const FieldLabel('Area / neighbourhood'),
              TextFormField(
                controller: _area,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'e.g. Montrose',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Where is the job?'
                    : null,
              ),
              const SizedBox(height: 20),
              const FieldLabel('Pay'),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _pay,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        hintText: '160',
                        prefixText: '\$ ',
                      ),
                      validator: (v) {
                        final n = double.tryParse(v?.trim() ?? '');
                        if (n == null || n <= 0) return 'Enter an amount';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<PayType>(
                      initialValue: _payType,
                      decoration: const InputDecoration(),
                      items: [
                        for (final type in PayType.values)
                          DropdownMenuItem(
                            value: type,
                            child: Text(type.label),
                          ),
                      ],
                      onChanged: (v) =>
                          setState(() => _payType = v ?? _payType),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const FieldLabel('Schedule'),
              TextFormField(
                controller: _schedule,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g. Mon – Fri, 8:00 AM – 2:00 PM',
                  prefixIcon: Icon(Icons.schedule_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Describe the working hours'
                    : null,
              ),
              const SizedBox(height: 20),
              const FieldLabel('Start date'),
              InkWell(
                onTap: _pickStartDate,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_rounded,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _startDate == null
                            ? 'Flexible / as soon as possible'
                            : '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}',
                        style: TextStyle(
                          fontSize: 15,
                          color: _startDate == null
                              ? AppColors.textMuted
                              : AppColors.textDark,
                        ),
                      ),
                      const Spacer(),
                      if (_startDate != null)
                        GestureDetector(
                          onTap: () => setState(() => _startDate = null),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const FieldLabel('Skills required'),
              ChipGroup(
                options: Options.skills,
                selected: _skills,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                value: _liveIn,
                onChanged: (v) => setState(() => _liveIn = v),
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primary,
                title: const Text(
                  'Live-in position',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                subtitle: const Text(
                  'Accommodation is provided at the home',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                ),
              ),
              const SizedBox(height: 10),
              const FieldLabel('Description'),
              TextFormField(
                controller: _description,
                maxLines: 6,
                maxLength: 600,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText:
                      'Describe the home, the tasks involved and anything a maid should know.',
                ),
                validator: (v) => (v == null || v.trim().length < 30)
                    ? 'Add a few sentences so maids know what to expect'
                    : null,
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _submit,
                child: Text(_isEditing ? 'SAVE CHANGES' : 'POST THIS JOB'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
