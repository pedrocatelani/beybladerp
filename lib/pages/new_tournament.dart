import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/lrb_button.dart';
import '../components/lrb_nav_bar.dart';
import '../components/lrb_text_field.dart';
import '../components/page_title.dart';
import '../components/status_pill.dart';
import '../models/tournament.dart';
import '../theme.dart';
import '../utils/auth_service.dart';
import '../utils/feedback.dart';
import '../utils/formatters.dart';
import '../utils/tournament_repository.dart';

class NewTournamentPage extends StatefulWidget {
  const NewTournamentPage({super.key, this.tournament});

  final Tournament? tournament;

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
  bool _deckCheck = false;
  bool _busy = false;
  bool _loaded = false;

  Tournament? get _editing => widget.tournament;

  @override
  void initState() {
    super.initState();
    final tournament = _editing;
    if (tournament == null) return;
    _name.text = tournament.name;
    _location.text = tournament.location;
    _url.text = tournament.lbbUrl;
    _rounds.text = tournament.swissRounds?.toString() ?? '';
    _deckCheck = tournament.deckCheck;
    _day = tournament.date;
    _hour = TimeOfDay.fromDateTime(tournament.date);
    _date.text = formatFullDate(tournament.date);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final hour = _hour;
    if (!_loaded && _editing != null && hour != null) {
      _loaded = true;
      _time.text = hour.format(context);
    }
  }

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

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final day = _day!;
    final hour = _hour!;
    final date = DateTime(day.year, day.month, day.day, hour.hour, hour.minute);
    final editing = _editing;
    setState(() => _busy = true);
    try {
      if (editing != null) {
        await _repository.update(
          editing.id,
          name: _name.text.trim(),
          date: date,
          location: _location.text.trim(),
          lbbUrl: _url.text.trim(),
          swissRounds: int.tryParse(_rounds.text.trim()),
          deckCheck: _deckCheck,
        );
        if (!mounted) return;
        final navigator = Navigator.of(context);
        showMessage(context, 'Torneio atualizado.');
        navigator.pop();
        return;
      }
      final id = await _repository.create(
        name: _name.text.trim(),
        date: date,
        location: _location.text.trim(),
        lbbUrl: _url.text.trim(),
        swissRounds: int.tryParse(_rounds.text.trim()),
        deckCheck: _deckCheck,
        createdBy: AuthService().currentEmail,
      );
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/tournament', arguments: id);
    } catch (_) {
      if (!mounted) return;
      showMessage(
        context,
        editing != null
            ? 'Não foi possível salvar o torneio.'
            : 'Não foi possível criar o torneio.',
      );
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
                _editing != null
                    ? const PageTitle(call: 'EDITAR', title: 'torneio')
                    : const PageTitle(call: 'CRIAR', title: 'novo torneio'),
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
                const SizedBox(height: 14),
                _DeckCheckCard(
                  value: _deckCheck,
                  onChanged: (value) => setState(() => _deckCheck = value),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label:
                      _editing != null ? 'Salvar alterações' : 'Criar torneio',
                  onPressed: _save,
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

class _DeckCheckCard extends StatelessWidget {
  const _DeckCheckCard({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
    decoration: BoxDecoration(
      color: LrbColors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: value ? LrbColors.petrol : LrbColors.border,
        width: 1.5,
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DECK CHECK', style: LrbText.label()),
              const SizedBox(height: 4),
              Text(
                'Ao adicionar um jogador, o admin registra o deck dele. No report, o juiz confere os decks dos dois.',
                style: LrbText.body(12, color: LrbColors.muted, height: 1.35),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: LrbColors.petrol,
        ),
      ],
    ),
  );
}
