import 'dart:convert';
import 'package:http/http.dart' as http;
import 'sky.dart';
import 'package:flutter/material.dart';
import 'backend.dart';
import 'model.dart';

const url = String.fromEnvironment('URL'), key = String.fromEnvironment('KEY');
const iris = Color(0xff204e40),
    ink = Color(0xff19352e),
    paper = Color(0xfffafaf6),
    muted = Color(0xff5c7068),
    line = Color(0xffe3e7df);
TextStyle display(double size) => TextStyle(
  fontFamily: 'Newsreader',
  fontSize: size,
  letterSpacing: -size * .037,
  height: 1.12,
  color: ink,
);
const small = TextStyle(
  fontWeight: FontWeight.w600,
  fontSize: 13,
  color: muted,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Manrope',
        colorScheme: ColorScheme.fromSeed(
          seedColor: iris,
          primary: iris,
          surface: paper,
          onSurface: ink,
        ),
        scaffoldBackgroundColor: paper,
        splashFactory: InkSparkle.splashFactory,
        dividerColor: line,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 52),
            textStyle: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 19,
          ),
          labelStyle: const TextStyle(color: muted, fontSize: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: line),
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        ),
      ),
      home: const Board(),
    ),
  );
}

List<String> parseOptions(String raw) => raw
    .split('\n')
    .map((v) => v.trim())
    .where((v) => v.isNotEmpty)
    .toSet()
    .toList();

class Board extends StatefulWidget {
  const Board({super.key});
  @override
  State<Board> createState() => _Board();
}

class _Board extends State<Board> {
  final db = url.isEmpty ? null : Backend(url, key);
  final email = TextEditingController(), password = TextEditingController();
  var id = 'a', tab = 0, busy = false, error = '';
  var members = Map.of(houses);
  var records = samples();
  bool admin = false;
  final labels = ['Home', 'Issues', 'Community', 'Repairs', 'Finance'];
  final icons = [
    Icons.home_outlined,
    Icons.flag_outlined,
    Icons.groups_outlined,
    Icons.handyman_outlined,
    Icons.wallet_outlined,
  ];
  final groups = [
    ['Alert', 'Notice', 'Issue', 'Maintenance'],
    ['Issue', 'Private'],
    ['Notice', 'Alert', 'Discussion'],
    ['Maintenance'],
    ['Contribution', 'Expense'],
  ];
  @override
  void initState() {
    super.initState();
    if (db == null) demo();
    if (db != null) {
      id = '';
      search = '';
      searching = false;
      members = {};
      records = [];
      if (db!.uid != null) refresh();
    }
  }

  @override
  void dispose() {
    code.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> refresh([Future<void> Function()? action]) async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await action?.call();
      if (db != null && db!.uid != null) {
        final uid = db!.uid!;
        final people = await db!.read('members');
        if (!people.any((m) => m['id'] == uid))
          throw Exception('Ask the administrator to enroll your account.');
        final data = await db!.read('entries?order=id.desc');
        await loadExtras();
        members = {
          for (final m in people) m['id'] as String: m['label'] as String,
        };
        id = uid;
        admin = people.firstWhere((m) => m['id'] == uid)['admin'];
        records = data;
      }
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted)
        setState(() {
          busy = false;
        });
    }
  }

  Future<void> edit(String kind, [RowData? row]) async {
    final money = ['Contribution', 'Expense'].contains(kind);
    final targeted = ['Contribution', 'Private'].contains(kind);
    final choices = members.keys.where((x) => x != id).toList();
    String? target = choices.firstOrNull;
    var title = '',
        detail = '',
        amount = 0,
        phase = kind == 'Discussion' ? 'Reply' : stages[kind]?[1] ?? '';
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          row == null
              ? (kind == 'Private' ? 'Private complaint' : kind)
              : 'Update $kind',
        ),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (row == null) ...[
                  if (targeted)
                    DropdownButtonFormField<String>(
                      value: target,
                      decoration: const InputDecoration(labelText: 'Recipient'),
                      items: [
                        for (final x in choices)
                          DropdownMenuItem(value: x, child: Text(members[x]!)),
                      ],
                      onChanged: (v) => target = v,
                      validator: (v) =>
                          v == null ? 'No recipient available' : null,
                    ),
                  const SizedBox(height: 12),
                  TextFormField(
                    maxLength: 100,
                    decoration: const InputDecoration(labelText: 'Title'),
                    onChanged: (s) => title = s.trim(),
                    validator: (_) => title.isEmpty ? 'Enter a title' : null,
                  ),
                  if (money)
                    TextFormField(
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Amount (PKR)',
                      ),
                      onChanged: (s) => amount = int.tryParse(s) ?? 0,
                      validator: (_) =>
                          amount <= 0 ? 'Enter a positive whole amount' : null,
                    ),
                ] else if (kind != 'Discussion')
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: phase,
                    items: [
                      for (final x in stages[kind]!.skip(1))
                        DropdownMenuItem(value: x, child: Text(x)),
                    ],
                    onChanged: (v) => phase = v!,
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: row == null ? 'Details or location' : 'Note',
                  ),
                  onChanged: (s) => detail = s.trim(),
                  validator: (_) => kind == 'Discussion' && detail.isEmpty
                      ? 'Write a message'
                      : null,
                ),
                if (kind == 'Private')
                  const Text(
                    'Escalating permanently shares this thread with the administrator.',
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await refresh(() async {
      if (row == null) {
        final RowData data = {
          'kind': kind,
          'title': title,
          'detail': detail,
          'amount': amount,
          'recipient': targeted ? target : null,
        };
        if (db == null) {
          records.insert(0, {
            ...data,
            'owner': id,
            'status': stages[kind]?.first,
            'history': [],
          });
        } else {
          await db!.send('rest/v1/entries', data);
        }
      } else if (db == null) {
        row['status'] = phase;
        if (phase == 'Escalated') row['escalated'] = true;
        row['history'].add('${members[id]} · $phase · $detail');
      } else {
        await db!.send('rest/v1/rpc/advance', {
          'item': row['id'],
          'phase': phase,
          'note': detail,
        });
      }
    });
  }

  bool recovery = false, sent = false;
  final code = TextEditingController();
  String recoveryEmail = '';
  Future<void> requestCode() async {
    final address = email.text.trim();
    if (!address.contains('@'))
      throw Exception('Enter your account email first.');
    await db!.send('auth/v1/recover', {'email': address});
    recoveryEmail = address;
    code.clear();
    password.clear();
    sent = true;
  }

  Future<void> setPassword() async {
    if (password.text.length < 10 || code.text.trim().isEmpty) {
      throw Exception(
        'Paste the reset link and at least 10 password characters.',
      );
    }
    final link = Uri.tryParse(code.text.trim());
    final hash = link?.queryParameters['token'];
    if (link == null ||
        link.scheme != 'https' ||
        link.host != Uri.parse(url).host ||
        link.path != '/auth/v1/verify' ||
        link.queryParameters['type'] != 'recovery' ||
        hash == null ||
        hash.isEmpty) {
      throw Exception(
        'Copy the unopened Reset password link from your latest email.',
      );
    }
    final result = await db!.send('auth/v1/verify', {
      'token_hash': hash,
      'type': 'recovery',
    });
    if ((result['user']['email'] as String).toLowerCase() !=
        recoveryEmail.toLowerCase()) {
      throw Exception('The email does not match. Request a new link.');
    }
    final response = await http
        .put(
          Uri.parse('$url/auth/v1/user'),
          headers: {
            ...db!.headers,
            'Authorization': 'Bearer ${result['access_token']}',
          },
          body: jsonEncode({'password': password.text}),
        )
        .timeout(const Duration(seconds: 20));
    code.clear();
    sent = false;
    if (response.statusCode != 200)
      throw Exception(
        'Password update failed. Request another link and choose a strong password.',
      );
    recovery = false;
    await db!.signInWithPassword(email: recoveryEmail, password: password.text);
    password.clear();
  }

  String view = 'Feed', filter = 'All';
  List<RowData> activities = [];

  final demoVotes = <String, int>{};
  bool ended(RowData a) =>
      !DateTime.parse(a['deadline']).isAfter(DateTime.now());
  bool done(RowData r) => const [
    'Closed',
    'Resolved',
    'Completed',
    'Unable to Proceed',
  ].contains(r['status']);
  String stamp(DateTime d) {
    final l = MaterialLocalizations.of(context);
    return '${l.formatMediumDate(d.toLocal())}  ·  ${l.formatTimeOfDay(TimeOfDay.fromDateTime(d.toLocal()))}';
  }

  void demo() {
    for (int i = 0; i < records.length; i++) {
      records[i]['id'] = records.length - i;
    }
    activities = [
      {
        'id': 1,
        'title': 'Which park upgrade comes first?',
        'kind': 'Poll',
        'choices': ['More shade', 'New benches', 'A walking path'],
        'counts': [1, 0, 1],
        'detail': 'Help choose our next shared project.',
        'deadline': DateTime.now()
            .add(const Duration(days: 4))
            .toIso8601String(),
      },
      {
        'id': 2,
        'title': 'Sunset picnic',
        'kind': 'Event',
        'choices': ['Going', 'Maybe', 'Can’t go'],
        'counts': [1, 1, 0],
        'detail': 'Meet by the east gate. Bring a picnic blanket.',
        'deadline': DateTime.now()
            .add(const Duration(days: 6))
            .toIso8601String(),
      },
    ];
    demoVotes.addAll({'b-1': 0, 'c-1': 2, 'b-2': 0, 'c-2': 1});
  }

  Future<void> loadExtras() async {
    activities = await db!.read('rpc/activity_feed');
  }

  void changeView(String v) => setState(() {
    tab = 0;
    view = v;
    filter = 'All';
    search = '';
    searching = false;
  });
  Future<void> respond(RowData a, int choice) async {
    if (ended(a)) {
      setState(() {});
      return;
    }
    if (db != null) {
      await refresh(() async {
        await db!.send('rest/v1/rpc/respond', {'a': a['id'], 'c': choice});
      });
    } else {
      final key = '$id-${a['id']}';
      setState(() {
        final prior = demoVotes[key];
        if (prior != null) a['counts'][prior]--;
        a['counts'][choice]++;
        demoVotes[key] = choice;
      });
    }
  }

  Future<void> publish(String kind) async {
    final poll = kind == 'Poll';
    final form = GlobalKey<FormState>();
    var title = '', detail = '', options = '';
    DateTime? date;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(poll ? 'Create poll' : 'Plan event', style: display(29)),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    maxLength: 100,
                    decoration: InputDecoration(
                      labelText: poll ? 'Question' : 'Event name',
                    ),
                    onChanged: (v) => title = v.trim(),
                    validator: (_) => title.isEmpty ? 'Enter a title' : null,
                  ),
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: poll ? 'Context' : 'Location and details',
                    ),
                    maxLength: 500,
                    maxLines: 2,
                    onChanged: (v) => detail = v.trim(),
                  ),
                  if (poll)
                    TextFormField(
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Options, one per line',
                      ),
                      onChanged: (v) => options = v,
                      validator: (_) {
                        final n = parseOptions(options).length;
                        return n < 2 || n > 5
                            ? 'Use 2 to 5 distinct options'
                            : null;
                      },
                    ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      date == null
                          ? (poll ? 'Choose closing time' : 'Choose start time')
                          : stamp(date!),
                    ),
                    onPressed: () async {
                      final now = DateTime.now();
                      final day = await showDatePicker(
                        context: ctx,
                        firstDate: now,
                        lastDate: DateTime(now.year + 3),
                        initialDate: date ?? now,
                      );
                      if (day == null || !ctx.mounted) return;
                      final time = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.now(),
                      );
                      if (time != null && ctx.mounted)
                        update(
                          () => date = DateTime(
                            day.year,
                            day.month,
                            day.day,
                            time.hour,
                            time.minute,
                          ),
                        );
                    },
                  ),
                  if (date != null && !date!.isAfter(DateTime.now()))
                    const Text('Choose a future time.'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: date == null || !date!.isAfter(DateTime.now())
                  ? null
                  : () {
                      if (form.currentState!.validate())
                        Navigator.pop(ctx, true);
                    },
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final choices = poll
        ? parseOptions(options)
        : ['Going', 'Maybe', 'Can’t go'];
    final RowData data = {
      'kind': kind,
      'title': title,
      'detail': detail,
      'deadline': date!.toUtc().toIso8601String(),
      'choices': choices,
    };
    await refresh(() async {
      if (db == null) {
        activities.insert(0, {
          ...data,
          'id': activities.length + 1,
          'counts': List<int>.filled(choices.length, 0),
        });
      } else {
        await db!.send('rest/v1/activities', data);
      }
      view = poll ? 'Polls' : 'Events';
      tab = 0;
      searching = false;
      search = '';
    });
  }

  Widget activity(RowData a) {
    final isPoll = a['kind'] == 'Poll', closed = ended(a);
    final List choices = a['choices'];
    final counts = List<int>.from(a['counts']);
    final total = counts.fold<int>(0, (x, y) => x + y);
    final int? mine = db == null ? demoVotes['$id-${a['id']}'] : a['mine'];
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            closed
                ? (isPoll ? 'Poll closed' : 'Event started')
                : '${isPoll ? "Closes" : "Starts"}  ·  ${stamp(DateTime.parse(a['deadline']))}',
            style: small,
          ),
          const SizedBox(height: 14),
          Text(a['title'], style: display(28)),
          if (a['detail'] != '') Text(a['detail']),
          const SizedBox(height: 12),
          for (int i = 0; i < choices.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Material(
                color: mine == i ? const Color(0xffdcebe2) : paper,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  onTap: closed ? null : () => respond(a, i),
                  borderRadius: BorderRadius.circular(15),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              mine == i
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              size: 18,
                              color: iris,
                            ),
                            const SizedBox(width: 9),
                            Expanded(child: Text(choices[i])),
                            Text(
                              isPoll && total > 0
                                  ? '${(counts[i] * 100 / total).round()}%'
                                  : '${counts[i]}',
                              style: small,
                            ),
                          ],
                        ),
                        if (isPoll) ...[
                          const SizedBox(height: 9),
                          TweenAnimationBuilder<double>(
                            duration: Duration(
                              milliseconds:
                                  MediaQuery.disableAnimationsOf(context)
                                  ? 0
                                  : 380,
                            ),
                            tween: Tween(
                              begin: 0.0,
                              end: total == 0 ? 0.0 : counts[i] / total,
                            ),
                            builder: (_, v, __) => LinearProgressIndicator(
                              value: v,
                              backgroundColor: line,
                              color: iris,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            '$total ${total == 1 ? "response" : "responses"}${mine != null && !closed ? "  ·  Tap to change" : ""}',
            style: small,
          ),
        ],
      ),
    );
  }

  Widget shortcuts() => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      children: [
        for (final v in ['Feed', 'Polls', 'Events'])
          Expanded(
            child: InkWell(
              onTap: () => changeView(v),
              borderRadius: BorderRadius.circular(30),
              child: AnimatedContainer(
                duration: Duration(
                  milliseconds: MediaQuery.disableAnimationsOf(context)
                      ? 0
                      : 240,
                ),
                decoration: BoxDecoration(
                  color: view == v ? iris : Colors.transparent,
                  borderRadius: BorderRadius.circular(30),
                ),
                alignment: Alignment.center,
                height: 42,
                child: Text(
                  v,
                  style: small.copyWith(
                    color: view == v ? Colors.white : muted,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
  Widget metrics() {
    final issues = records
        .where((r) => r['kind'] == 'Issue' && !done(r))
        .length;
    final repairs = records
        .where((r) => r['kind'] == 'Maintenance' && !done(r))
        .length;
    final polls = activities
        .where((r) => r['kind'] == 'Poll' && !ended(r))
        .length;
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xffe8efe8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          for (final (count, label, index) in [
            (issues, 'Open issues', 1),
            (repairs, 'Repairs', 3),
            (polls, 'Live polls', 0),
          ])
            Expanded(
              child: InkWell(
                onTap: () {
                  if (index == 0) {
                    changeView('Polls');
                  } else {
                    navigate(index);
                    setState(() => filter = 'Open');
                  }
                },
                child: Column(
                  children: [
                    Text('$count', style: display(29)),
                    Text(label, style: small, textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool searching = false;
  String search = '';
  void navigate(int i) => setState(() {
    tab = i;
    view = 'Feed';
    filter = 'All';
    search = '';
    searching = false;
  });
  IconData symbol(String k) => switch (k) {
    'Poll' => Icons.poll_outlined,
    'Event' => Icons.event_outlined,
    'Alert' => Icons.campaign_rounded,
    'Notice' => Icons.push_pin_outlined,
    'Maintenance' => Icons.handyman_outlined,
    'Issue' => Icons.flag_outlined,
    'Private' => Icons.lock_outline,
    'Discussion' => Icons.forum_outlined,
    _ => Icons.account_balance_wallet_outlined,
  };

  Widget card(RowData r) {
    final String k = r['kind'];
    final status = r['status'] ?? stages[k]?.first;
    final can =
        k == 'Discussion' || k == 'Private' || admin && stages.containsKey(k);
    return Card(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide.none,
      ),
      color: paper,
      elevation: 0,
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(vertical: 10),
        collapsedShape: const Border(bottom: BorderSide(color: line)),
        shape: const Border(bottom: BorderSide(color: line)),
        leading: CircleAvatar(
          backgroundColor: k == 'Alert' || k == 'Issue'
              ? const Color(0xffffe7db)
              : const Color(0xffe8efe8),
          child: Icon(
            symbol(k),
            size: 19,
            color: k == 'Alert' || k == 'Issue'
                ? const Color(0xffad4218)
                : iris,
          ),
        ),
        title: Text(
          r['title'],
          style: const TextStyle(
            fontSize: 16,
            letterSpacing: -.35,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          [
            k,
            if (r['id'] != null) '#${r['id']}',
            if (status != null) status,
            if (r['amount'] > 0) 'Rs ${r['amount']}',
          ].join('  ·  '),
          style: small,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.all(18),
        children: [
          SizedBox(
            width: double.infinity,
            child: Text(
              '${members[r['owner']]} ${r['recipient'] == null ? "" : "→ ${members[r['recipient']]}"}',
            ),
          ),
          Text(r['detail']),
          for (final line in r['history']) Text(line),
          if (can)
            TextButton(
              onPressed: () => edit(k, r),
              child: Text(k == 'Discussion' ? 'Reply' : 'Update status'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = records
        .where((r) => visible(r, id, admin) && groups[tab].contains(r['kind']))
        .toList();
    final special = tab == 0 && view != 'Feed';
    final activityKind = view == 'Polls' ? 'Poll' : 'Event';
    final active = activities
        .where(
          (a) =>
              a['kind'] == activityKind &&
              ('${a['title']} ${a['detail']}').toLowerCase().contains(
                search.toLowerCase(),
              ),
        )
        .toList();
    final actions =
        (special
                ? [activityKind]
                : tab == 0
                ? [
                    'Issue',
                    'Private',
                    'Maintenance',
                    if (admin) ...['Poll', 'Event'],
                  ]
                : groups[tab])
            .where(
              (k) =>
                  admin ||
                  ['Issue', 'Private', 'Maintenance', 'Discussion'].contains(k),
            );
    final wide = MediaQuery.sizeOf(context).width >= 1040 && id.isNotEmpty;
    final shown = list.where(
      (r) =>
          (filter == 'All' || (filter == 'Open' ? !done(r) : done(r))) &&
          [
            r['title'],
            r['kind'],
            r['detail'],
            r['status'],
            r['id'],
          ].join(' ').toLowerCase().contains(search.toLowerCase()),
    );
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = Duration(milliseconds: reduce ? 0 : 360);
    final phone = MediaQuery.sizeOf(context).width < 650;
    Widget scene(double height) => ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduce ? 1.0 : 0.0, end: 1.0),
        duration: Duration(milliseconds: reduce ? 0 : 1150),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => CustomPaint(
          painter: Skyline(v),
          child: SizedBox(width: double.infinity, height: height),
        ),
      ),
    );
    Widget brand() => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.holiday_village_rounded, size: 27, color: iris),
        const SizedBox(width: 7),
        Text(
          'neighbr',
          style: display(28).copyWith(fontWeight: FontWeight.w600, height: 1),
        ),
      ],
    );
    Widget reveal(Widget child) => AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, .028),
            end: Offset.zero,
          ).animate(a),
          child: child,
        ),
      ),
      child: child,
    );
    Widget feedback() => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(error, style: const TextStyle(color: Color(0xffa63c2e))),
    );
    if (busy)
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    if (id.isEmpty)
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 395),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: brand()),
                    const SizedBox(height: 30),
                    if (!sent) ...[
                      scene(phone ? 128 : 158),
                      const SizedBox(height: 32),
                    ],
                    if (error.isNotEmpty) feedback(),
                    reveal(
                      Column(
                        key: ValueKey('$recovery-$sent'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            recovery ? 'Set your password' : 'Welcome back',
                            style: display(40),
                          ),
                          const SizedBox(height: 26),
                          TextField(
                            controller: email,
                            enabled: !sent,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (sent) ...[
                            const Text(
                              'In your email, press and hold Reset password, then choose Copy link. Paste it below without opening it.',
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: code,
                              obscureText: true,
                              enableSuggestions: false,
                              autocorrect: false,
                              decoration: const InputDecoration(
                                labelText: 'Private reset link',
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (!recovery || sent)
                            TextField(
                              controller: password,
                              obscureText: true,
                              decoration: InputDecoration(
                                labelText: recovery
                                    ? 'New password (10+ characters)'
                                    : 'Password',
                              ),
                            ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: () => refresh(() async {
                              if (!recovery) {
                                await db!.signInWithPassword(
                                  email: email.text.trim(),
                                  password: password.text,
                                );
                                password.clear();
                              } else if (sent) {
                                await setPassword();
                              } else {
                                await requestCode();
                              }
                            }),
                            child: Text(
                              !recovery
                                  ? 'Sign in'
                                  : sent
                                  ? 'Save password and sign in'
                                  : 'Send reset email',
                            ),
                          ),
                          if (sent)
                            TextButton(
                              onPressed: () => refresh(requestCode),
                              child: const Text('Resend email'),
                            ),
                          TextButton(
                            onPressed: () => setState(() {
                              recovery = !recovery;
                              sent = false;
                              error = '';
                              password.clear();
                              code.clear();
                            }),
                            child: Text(
                              recovery
                                  ? 'Back to sign in'
                                  : 'Set or reset password',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    Future<void> choose() async {
      if (special) {
        await publish(activityKind);
        return;
      }
      if (actions.length == 1) {
        await edit(actions.first);
        return;
      }
      final kind = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        constraints: const BoxConstraints(maxWidth: 480),
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Create', style: display(32)),
                const SizedBox(height: 14),
                for (final k in actions)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 5,
                    ),
                    leading: Icon(symbol(k), color: iris),
                    title: Text(k),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                    ),
                    onTap: () => Navigator.pop(ctx, k),
                  ),
              ],
            ),
          ),
        ),
      );
      if (kind != null && mounted) {
        if (kind == 'Poll' || kind == 'Event') {
          await publish(kind);
        } else {
          await edit(kind);
        }
      }
    }

    final who = members[id] ?? 'Resident';
    final title = [
      'Neighbourhood',
      'Issues',
      'Community',
      'Repairs',
      'Finance',
    ][tab];
    final header = Container(
      padding: EdgeInsets.symmetric(horizontal: wide ? 44 : 20),
      height: wide ? 86 : 68,
      child: Row(
        children: [
          brand(),
          const Spacer(),
          if (wide) ...[
            for (int i = 0; i < labels.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: TextButton(
                  onPressed: () => navigate(i),
                  style: TextButton.styleFrom(
                    foregroundColor: tab == i ? Colors.white : muted,
                    backgroundColor: tab == i ? iris : Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 14,
                    ),
                  ),
                  child: Text(
                    labels[i],
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            const Spacer(),
          ],
          PopupMenuButton<String>(
            tooltip: 'Account',
            onSelected: (x) {
              if (x == 'refresh') {
                refresh();
                return;
              }
              if (x == 'logout') {
                activities = [];
                refresh(() async {
                  await db!.signOut();
                  id = '';
                  admin = false;
                  tab = 0;
                  view = 'Feed';
                  filter = 'All';
                  search = '';
                  searching = false;
                  members = {};
                  records = [];
                });
                return;
              }
              setState(() {
                id = x;
                admin = x == 'c';
                tab = 0;
                view = 'Feed';
                filter = 'All';
                search = '';
                searching = false;
              });
            },
            itemBuilder: (_) => db == null
                ? [
                    for (final x in houses.keys)
                      PopupMenuItem(value: x, child: Text(houses[x]!)),
                  ]
                : const [
                    PopupMenuItem(value: 'refresh', child: Text('Refresh')),
                    PopupMenuItem(value: 'logout', child: Text('Sign out')),
                  ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 140 : 105),
                  child: Text(
                    who,
                    overflow: TextOverflow.ellipsis,
                    style: small,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.expand_more, size: 18, color: muted),
                const SizedBox(height: 48),
              ],
            ),
          ),
        ],
      ),
    );
    final page = ListView(
      key: ValueKey('$id-$tab-$view'),
      padding: EdgeInsets.fromLTRB(
        phone ? 22 : 40,
        phone ? 22 : 50,
        phone ? 22 : 40,
        54,
      ),
      children: [
        if (error.isNotEmpty) feedback(),
        if (tab == 0) ...[
          if (!special) ...[
            scene(phone ? 126 : 175),
            const SizedBox(height: 18),
          ],
          shortcuts(),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                special
                    ? (view == 'Polls' ? 'Have your say' : 'Events')
                    : tab == 0
                    ? 'What’s new'
                    : title,
                style: display(phone ? 36 : 52),
              ),
            ),
            IconButton(
              tooltip: 'Search',
              onPressed: () => setState(() {
                searching = !searching;
                search = '';
              }),
              icon: Icon(searching ? Icons.close : Icons.search_rounded),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(width: 6),
              Tooltip(
                message: 'Create',
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(46, 46),
                    padding: EdgeInsets.symmetric(horizontal: phone ? 0 : 18),
                  ),
                  onPressed: choose,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add, size: 21),
                      if (!phone) const Text('  Create'),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 18),
        AnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          child: searching
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TextField(
                    autofocus: true,
                    onChanged: (v) => setState(() => search = v),
                    decoration: const InputDecoration(
                      hintText: 'Search this section',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        if (special) ...[
          if (active.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Text(
                search.isNotEmpty
                    ? 'No matches found'
                    : admin
                    ? 'Use + to publish the first one.'
                    : 'No ${view.toLowerCase()} published yet.',
                style: small,
              ),
            ),
          for (final a in active) activity(a),
        ] else ...[
          if (tab == 0 && !searching) metrics(),
          if (tab == 1 || tab == 3)
            Wrap(
              spacing: 8,
              children: [
                for (final x in ['All', 'Open', 'Finished'])
                  ChoiceChip(
                    label: Text(x),
                    showCheckmark: false,
                    selected: filter == x,
                    onSelected: (_) => setState(() => filter = x),
                  ),
              ],
            ),
          if (tab == 2)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              leading: const Icon(Icons.people_outline),
              title: const Text('Household directory'),
              children: [
                for (final name in members.values) ListTile(title: Text(name)),
              ],
            ),
          if (tab == 4) ...[
            for (final k in groups[4])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Text(
                      k == 'Contribution'
                          ? (admin ? 'Contributions' : 'Your contributions')
                          : 'Shared expenses',
                      style: small,
                    ),
                    const Spacer(),
                    Flexible(
                      child: Text(
                        'Rs ${list.where((r) => r['kind'] == k).fold<int>(0, (s, r) => s + (r['amount'] as int))}',
                        style: display(25),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
          ],
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 52),
              child: Center(
                child: Text(
                  search.isEmpty ? 'No updates yet' : 'No matches found',
                  style: small,
                ),
              ),
            ),
          for (final r in shown) card(r),
        ],
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            header,
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: reveal(page),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              backgroundColor: paper,
              surfaceTintColor: Colors.transparent,
              indicatorColor: const Color(0xffe1ece3),
              height: 72,
              selectedIndex: tab,
              onDestinationSelected: navigate,
              animationDuration: duration,
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              destinations: [
                for (int i = 0; i < 5; i++)
                  NavigationDestination(
                    icon: Icon(icons[i], size: 23),
                    label: labels[i],
                  ),
              ],
            ),
    );
  }
}
