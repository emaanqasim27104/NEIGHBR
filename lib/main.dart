import 'dart:convert';
import 'package:http/http.dart' as http;
import 'sky.dart';
import 'package:flutter/material.dart';
import 'backend.dart';
import 'model.dart';

const url = String.fromEnvironment('URL'), key = String.fromEnvironment('KEY');
const iris = Color(0xff5246df);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: iris, primary: iris),
        scaffoldBackgroundColor: const Color(0xfff5f5fb),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(18)),borderSide: BorderSide.none),
        ),
      ),
      home: const Board(),
    ),
  );
}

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
    if (db != null) {
      id = ''; search='';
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

  bool recovery=false, sent=false;
  final code=TextEditingController();
  String recoveryEmail='';
  Future<void> requestCode() async {
    final address=email.text.trim();
    if(!address.contains('@')) throw Exception('Enter your account email first.');
    await db!.send('auth/v1/recover',{'email':address});
    recoveryEmail=address;
    code.clear();
    password.clear();
    sent=true;
  }

  Future<void> setPassword() async {
    if(password.text.length<10 || code.text.trim().isEmpty) {
      throw Exception('Paste the reset link and at least 10 password characters.');
    }
    final link=Uri.tryParse(code.text.trim());
    final hash=link?.queryParameters['token'];
    if(link==null || link.scheme!='https' || link.host!=Uri.parse(url).host ||
        link.path!='/auth/v1/verify' || link.queryParameters['type']!='recovery' ||
        hash==null || hash.isEmpty) {
      throw Exception('Copy the unopened Reset password link from your latest email.');
    }
    final result=await db!.send('auth/v1/verify',{'token_hash':hash,'type':'recovery'});
    if((result['user']['email'] as String).toLowerCase()!=recoveryEmail.toLowerCase()){
      throw Exception('The email does not match. Request a new link.');
    }
    final response=await http.put(Uri.parse('$url/auth/v1/user'),
      headers:{...db!.headers,'Authorization':'Bearer ${result['access_token']}'},
      body:jsonEncode({'password':password.text})).timeout(const Duration(seconds:20));
    code.clear();
    sent=false;
    if(response.statusCode!=200) throw Exception('Password update failed. Request another link and choose a strong password.');
    recovery=false;
    await db!.signInWithPassword(email:recoveryEmail,password:password.text);
    password.clear();
  }

  String search = '';
  void navigate(int i) => setState(() {tab=i; search='';});
  IconData symbol(String k) => switch(k) {
    'Alert'=>Icons.campaign_rounded,'Notice'=>Icons.push_pin_outlined,
    'Maintenance'=>Icons.handyman_outlined,'Issue'=>Icons.flag_outlined,
    'Private'=>Icons.lock_outline,'Discussion'=>Icons.forum_outlined,
    _=>Icons.account_balance_wallet_outlined,
  };

  Widget card(RowData r) {
    final String k = r['kind'];
    final status = r['status'] ?? stages[k]?.first;
    final can =
        k == 'Discussion' || k == 'Private' || admin && stages.containsKey(k);
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        shape: const Border(),
        leading: CircleAvatar(
          backgroundColor: k=='Alert'||k=='Issue'?const Color(0xffffe7db):const Color(0xffeeecff),
          child: Icon(symbol(k),color:k=='Alert'||k=='Issue'?const Color(0xffad4218):iris)),
        title: Text(
          r['title'],
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [
            k,
            if (r['id'] != null) '#${r['id']}',
            if (status != null) status,
            if (r['amount'] > 0) 'Rs ${r['amount']}',
          ].join(' · '),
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
    final actions =
        (tab == 0 ? ['Issue', 'Private', 'Maintenance'] : groups[tab]).where(
          (k) =>
              admin ||
              ['Issue', 'Private', 'Maintenance', 'Discussion'].contains(k),
        );
    final wide=MediaQuery.sizeOf(context).width>=960 && id.isNotEmpty;
    final shown=list.where((r)=>[r['title'],r['kind'],r['detail'],r['status'],r['id']].join(' ').toLowerCase().contains(search.toLowerCase()));
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,toolbarHeight:72,
        leading: const Icon(Icons.holiday_village_rounded,color:iris,size:34),
        titleSpacing:0,
        title: const Text('neighbr',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:-1.4,fontSize:27)),
        actions: [
          if(id.isNotEmpty) Text(members[id]??'',style:const TextStyle(fontWeight:FontWeight.bold)),
          if (db == null)
            PopupMenuButton<String>(
              tooltip: 'Switch demo user',
              onSelected: (x) => setState(() {
                id = x; search='';
                admin = id == 'c';
                tab = 0;
              }),
              itemBuilder: (_) => [
                for (final x in houses.keys)
                  PopupMenuItem(value: x, child: Text(houses[x]!)),
              ],
            )
          else ...[
            IconButton(
              onPressed: busy ? null : () => refresh(),
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              onPressed: busy
                  ? null
                  : () => refresh(() async {
                      await db!.signOut();
                      id = ''; search='';
                      admin = false;
                      records = [];
                      members = {};
                      tab = 0;
                    }),
              icon: const Icon(Icons.logout),
            ),
          ],
        ],
      ),
      body: busy
          ? const Center(child: CircularProgressIndicator())
          : Row(children:[
              if(wide) Container(width:218,color:Colors.white,padding:const EdgeInsets.all(16),
                child:Column(children:[
                  for(int i=0;i<labels.length;i++)
                    Padding(padding:const EdgeInsets.only(bottom:8),child:ListTile(
                      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),
                      selected:i==tab,selectedTileColor:iris,selectedColor:Colors.white,
                      leading:Icon(icons[i]),title:Text(labels[i]),onTap:()=>navigate(i))),
                  const Spacer(),Text(db==null?'Demo workspace':'Community workspace'),
                ])),
              Expanded(child:Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: id.isEmpty ? 460.0 : 1050.0),
                child: ListView(
                  key: ValueKey('$id-$tab'),
                  padding: const EdgeInsets.all(18),
                  children: [
                    if (error.isNotEmpty)
                      Text(error, style: const TextStyle(color: Colors.red)),
                    if (id.isEmpty) ...[
                      Text(recovery?'Set your password':'Resident sign in',
                        style:const TextStyle(fontSize:26,fontWeight:FontWeight.bold)),
                      const SizedBox(height:20),
                      TextField(controller:email,enabled:!sent,keyboardType:TextInputType.emailAddress,
                        decoration:const InputDecoration(labelText:'Email')),
                      const SizedBox(height:12),
                      if(sent)...[
                        const Text('In your email, press and hold Reset password, then choose Copy link. Paste it below without opening it.'),
                        const SizedBox(height:12),
                        TextField(controller:code,obscureText:true,enableSuggestions:false,autocorrect:false,
                          decoration:const InputDecoration(labelText:'Private reset link')),
                        const SizedBox(height:12),
                      ],
                      if(!recovery || sent) TextField(controller:password,obscureText:true,
                        decoration:InputDecoration(labelText:recovery?'New password (10+ characters)':'Password')),
                      const SizedBox(height:18),
                      FilledButton(onPressed:()=>refresh(() async {
                        if(!recovery){
                          await db!.signInWithPassword(email:email.text.trim(),password:password.text);
                          password.clear();
                        } else if(sent) {
                          await setPassword();
                        } else {
                          await requestCode();
                        }
                      }),child:Text(!recovery?'Sign in':sent?'Save password and sign in':'Send reset email')),
                      if(sent) TextButton(onPressed:()=>refresh(requestCode),child:const Text('Resend email')),
                      TextButton(onPressed:()=>setState((){
                        recovery=!recovery;sent=false;error='';password.clear();code.clear();
                      }),child:Text(recovery?'Back to sign in':'Set or reset password')),
                    ] else ...[
                      Container(
                        clipBehavior:Clip.antiAlias,
                        decoration:BoxDecoration(color:iris,borderRadius:BorderRadius.circular(28)),
                        child:LayoutBuilder(builder:(context,box){
                          final narrow=box.maxWidth<620;
                          return CustomPaint(painter:const Skyline(),child:Padding(
                            padding:EdgeInsets.fromLTRB(24,26,narrow?18:300,narrow?144:36),
                            child:DefaultTextStyle(style:const TextStyle(color:Colors.white,fontSize:15),
                              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                                Text(db==null?'DEMO   /   ${members[id]}':'NEIGHBR   /   ${members[id]}',style:const TextStyle(letterSpacing:1.4,fontSize:12)),
                                const SizedBox(height:12),
                                Text(tab==0?'Your neighbourhood':labels[tab],style:TextStyle(fontSize:narrow?26:34,fontWeight:FontWeight.w800,letterSpacing:-1)),
                                const SizedBox(height:10),
                                if(tab==4)...[
                                  for(final k in groups[4]) Text('$k • Rs ${list.where((r)=>r['kind']==k).fold<int>(0,(s,r)=>s+(r['amount'] as int))}'),
                                  if(!admin) const Text('Your contributions and all community expenses'),
                                ] else Text(['${list.where((r)=>r['kind']=='Notice').length} notices   /   ${list.where((r)=>r['kind']=='Alert').length} alerts','Track reports and private conversations','Announcements, discussions and directory','Follow maintenance requests'][tab]),
                              ]))));
                        })),
                      const SizedBox(height:18),
                      Wrap(spacing:10,runSpacing:10,children:[
                        for(final k in actions)
                          FilledButton.tonalIcon(style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:iris,minimumSize:const Size(0,48)),
                            icon:Icon(symbol(k),size:19),label:Text(k),onPressed:()=>edit(k)),
                      ]),
                      const SizedBox(height:20),
                      Text(tab==0?'Latest activity':labels[tab],style:const TextStyle(fontWeight:FontWeight.w800,fontSize:22)),
                      const SizedBox(height:12),
                      TextField(key:ValueKey("search-$tab-$id"),onChanged:(v)=>setState(()=>search=v),
                        decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search by title, status or number')),
                      const SizedBox(height:16),
                      if (tab == 2)
                        ExpansionTile(
                          title: const Text('Directory'),
                          children: [
                            for (final name in members.values)
                              ListTile(title: Text(name)),
                          ],
                        ),
                      if (shown.isEmpty)
                        const Center(child: Text('No records yet.')),
                      for (final r in shown) card(r),
                    ],
                  ],
                ),
              ),
            ),
      )]),
      bottomNavigationBar: wide || id.isEmpty
          ? null
          : NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: navigate,
              destinations: [
                for (int i = 0; i < 5; i++)
                  NavigationDestination(icon: Icon(icons[i]), label: labels[i]),
              ],
            ),
    );
  }
}
