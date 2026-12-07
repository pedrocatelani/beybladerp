import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/lrb_button.dart';
import '../components/lrb_nav_bar.dart';
import '../components/lrb_text_field.dart';
import '../components/page_title.dart';
import '../components/status_pill.dart';
import '../utils/auth_service.dart';
import '../utils/feedback.dart';
import '../utils/formatters.dart';
import '../utils/tournament_repository.dart';

class NewTournamentPage extends StatefulWidget {
  const NewTournamentPage({super.key});

  @override
  State<NewTournamentPage> createState() => _NewTournamentPageState();
}

class _NewTournamentPageState extends State<NewTournamentPage> {
  final _form = GlobalKey<FormState>();
  final _repository = TournamentRepository();
  final _name = TextEditingController();
  final _date = TextEditingController();
  final _time = TextEditingController();
  final _location = TextEditingController();
  final _url = TextEditingController();
  final _rounds = TextEditingController();
  DateTime? _day;
  TimeOfDay? _hour;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _date.dispose();
    _time.dispose();
    _location.dispose();
    _url.dispose();
    _rounds.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() {
      _day = picked;
      _date.text = formatFullDate(picked);
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _hour ?? const TimeOfDay(hour: 14, minute: 0),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _hour = picked;
      _time.text = picked.format(context);
    });
  }

  Future<void> _create() async {
    if (_busy || !_form.currentState!.validate()) return;
    final day = _day!;
    final hour = _hour!;
    setState(() => _busy = true);
    try {
      final id = await _repository.create(
        name: _name.text.trim(),
        date: DateTime(day.year, day.month, day.day, hour.hour, hour.minute),
        location: _location.text.trim(),
        lbbUrl: _url.text.trim(),
        swissRounds: int.tryParse(_rounds.text.trim()),
        createdBy: AuthService().currentEmail,
      );
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/tournament', arguments: id);
    } catch (_) {
      if (!mounted) return;
      showMessage(context, 'Não foi possível criar o torneio.');
      setState(() => _busy = false);
    }
  }

  String? _required(String? value, String message) =>
      (value ?? '').trim().isEmpty ? message : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Transform.translate(
                      offset: const Offset(-10, 0),
                      child: const BackChevron(),
                    ),
                    const StatusPill.admin(),
                  ],
                ),
                const PageTitle(call: 'CRIAR', title: 'novo torneio'),
                const SizedBox(height: 18),
                LrbTextField(
                  label: 'Nome do torneio',
                  controller: _name,
                  hint: 'Ex.: Copa Rio Preto #13',
                  textInputAction: TextInputAction.next,
                  validator: (v) => _required(v, 'Informe o nome do torneio.'),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: LrbTextField(
                        label: 'Data',
                        controller: _date,
                        hint: 'dd/mm/aaaa',
                        readOnly: true,
                        onTap: _pickDate,
                        suffixIcon: Icons.calendar_today_outlined,
                        validator: (v) => _required(v, 'Escolha a data.'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: LrbTextField(
                        label: 'Horário',
                        controller: _time,
                        hint: '14:00',
                        readOnly: true,
                        onTap: _pickTime,
                        suffixIcon: Icons.schedule,
                        validator: (v) => _required(v, 'Escolha o horário.'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                LrbTextField(
                  label: 'Local',
                  controller: _location,
                  hint: 'Ex.: Guardiões Store',
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),
                LrbTextField(
                  label: 'Link da LBB',
                  controller: _url,
                  hint: 'https://...',
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                  helper:
                      'Aparece na tela do torneio para todos. As chaves ficam na LBB.',
                  validator:
                      (v) =>
                          (v ?? '').trim().startsWith('http')
                              ? null
                              : 'Informe um link que comece com http.',
                ),
                const SizedBox(height: 14),
                LrbTextField(
                  label: 'Rodadas do suíço (opcional)',
                  controller: _rounds,
                  hint: 'Ex.: 5',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.isEmpty) return null;
                    final value = int.tryParse(text);
                    return value != null && value >= 1 && value <= 15
                        ? null
                        : 'Use um número de 1 a 15.';
                  },
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Criar torneio',
                  onPressed: _create,
                  loading: _busy,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
