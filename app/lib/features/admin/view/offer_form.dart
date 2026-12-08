import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../models/money.dart';
import 'admin_widgets.dart';
import 'form_checks.dart';

/// Create or edit an offer. Pops with the finished Offer, or null if cancelled.
class OfferForm extends StatefulWidget {
  final Offer? existing;
  const OfferForm({super.key, this.existing});

  @override
  State<OfferForm> createState() => _OfferFormState();
}

class _OfferFormState extends State<OfferForm> {
  final _form = GlobalKey<FormState>();
  late final Offer? _o = widget.existing;
  late final _name = TextEditingController(text: _o?.name ?? '');
  late final _description = TextEditingController(text: _o?.description ?? '');
  late final _minRecharge = TextEditingController(text: '${_o?.minRecharge ?? 2000}');
  late final _bonus = TextEditingController(text: '${_o?.bonus ?? 100}');
  late final _trialDays = TextEditingController(text: '${_o?.trialDays ?? 7}');
  late final _trialPrice = TextEditingController(text: '${_o?.trialDayPrice ?? 1}');
  late final _limit = TextEditingController(text: '${_o?.perCustomerLimit ?? 1}');
  late OfferType _type = _o?.type ?? OfferType.rechargeBonus;
  late bool _newOnly = _o?.newCustomersOnly ?? false;
  late bool _active = _o?.active ?? true;
  late String _start = _o?.startDay ?? IstTime.todayId(DateTime.now());
  late String _end = _o?.endDay ?? IstTime.dayId(IstTime.addDays(IstTime.dayOf(DateTime.now()), 30));
  String? _dateError;

  @override
  void dispose() {
    for (final c in [_name, _description, _minRecharge, _bonus, _trialDays, _trialPrice, _limit]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final current = IstTime.parseDay(isStart ? _start : _end);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    final id = IstTime.dayId(DateTime.utc(picked.year, picked.month, picked.day));
    setState(() {
      if (isStart) {
        _start = id;
      } else {
        _end = id;
      }
      _dateError = _end.compareTo(_start) < 0 ? 'The end date must be on or after the start date' : null;
    });
  }

  int _n(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    if (_end.compareTo(_start) < 0) {
      setState(() => _dateError = 'The end date must be on or after the start date');
      return;
    }
    final isBonus = _type == OfferType.rechargeBonus;
    Navigator.pop(
      context,
      Offer(
        id: _o?.id ?? '',
        name: _name.text.trim(),
        description: _description.text.trim(),
        type: _type,
        minRecharge: isBonus ? _n(_minRecharge) : 0,
        bonus: isBonus ? _n(_bonus) : 0,
        trialDays: isBonus ? 0 : _n(_trialDays),
        trialDayPrice: isBonus ? 0 : _n(_trialPrice),
        newCustomersOnly: _newOnly,
        startDay: _start,
        endDay: _end,
        perCustomerLimit: _n(_limit),
        active: _active,
      ),
    );
  }

  String? _limitCheck(String? v) => FormChecks.wholeNumber(v, max: 100);
  String? _daysCheck(String? v) => FormChecks.wholeNumber(v, max: 90);
  String? _rupees(String? v) => FormChecks.wholeNumber(v);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_o == null ? 'New offer' : 'Edit offer'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Offer name'),
                  validator: (v) => FormChecks.name(v, max: 60),
                ),
                const SizedBox(height: 12),
                TextFormField(controller: _description, decoration: const InputDecoration(labelText: 'Short description (shown to customers)')),
                const SizedBox(height: 16),
                SegmentedButton<OfferType>(
                  segments: const [
                    ButtonSegment(value: OfferType.rechargeBonus, label: Text('Recharge bonus')),
                    ButtonSegment(value: OfferType.trialPrice, label: Text('Trial price')),
                  ],
                  selected: {_type},
                  onSelectionChanged: (v) => setState(() => _type = v.first),
                ),
                const SizedBox(height: 12),
                if (_type == OfferType.rechargeBonus) ...[
                  _number(_minRecharge, 'Minimum recharge', prefix: '₹ '),
                  const SizedBox(height: 12),
                  _number(_bonus, 'Bonus credit', prefix: '₹ '),
                ] else ...[
                  _number(_trialDays, 'Trial length in delivery days', check: _daysCheck),
                  const SizedBox(height: 12),
                  _number(_trialPrice, 'Flat price per day', prefix: '₹ '),
                ],
                const SizedBox(height: 12),
                _number(_limit, 'Uses allowed per customer', check: _limitCheck),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('New customers only'),
                  value: _newOnly,
                  onChanged: (v) => setState(() => _newOnly = v),
                ),
                OutlinedButton.icon(
                  style: compactOutlined,
                  onPressed: () => _pickDate(true),
                  icon: const Icon(Icons.event),
                  label: Text('Starts ${prettyDay(_start)}'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: compactOutlined,
                  onPressed: () => _pickDate(false),
                  icon: const Icon(Icons.event_busy),
                  label: Text('Ends ${prettyDay(_end)}'),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.topLeft,
                  child: _dateError == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(_dateError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Switched on'),
                  subtitle: const Text('Turn off to stop it at once'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(style: compactFilled, onPressed: _submit, child: const Text('Save')),
      ],
    );
  }

  Widget _number(TextEditingController c, String label, {String? prefix, String? Function(String?)? check}) => TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label, prefixText: prefix),
        validator: check ?? _rupees,
      );
}
