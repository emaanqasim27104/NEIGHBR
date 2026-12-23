typedef RowData = Map<String, dynamic>;
const stages = {
  'Issue': [
    'Submitted',
    'Under Review',
    'Forwarded to Higher Authorities',
    'In Progress',
    'Resolved',
    'Closed',
  ],
  'Private': [
    'Submitted',
    'Received',
    'Under Discussion',
    'Awaiting Confirmation',
    'Resolved',
    'Escalated',
  ],
  'Maintenance': [
    'New Request',
    'Reviewed',
    'Scheduled',
    'In Progress',
    'Completed',
    'Unable to Proceed',
  ],
};
bool visible(RowData r, String id, bool admin) {
  if (r['owner'] == id || r['recipient'] == id) return true;
  if (r['kind'] == 'Private') return admin && r['escalated'] == true;
  return r['kind'] != 'Contribution' || admin;
}

const houses = {'a': 'House 12', 'b': 'House 18', 'c': 'Administrator'};
List<RowData> samples() => [
  for (final (kind, title, detail) in [
    (
      'Notice',
      'Community clean-up',
      'Meet at the park on Sunday at 9 am. Bring gloves.',
    ),
    ('Issue', 'Streetlight out', 'Lane 2 • Opposite the park gate'),
    ('Maintenance', 'Repair the park benches', 'Two seats need replacement.'),
    ('Discussion', 'Weekend cricket', 'Anyone up for a game on Saturday?'),
    ('Private', 'Driveway access', 'Please leave space by the side gate.'),
    ('Contribution', 'Monthly dues', 'January'),
    ('Expense', 'Garden supplies', 'Compost and seeds'),
  ])
    <String, dynamic>{
      'kind': kind,
      'title': title,
      'detail': detail,
      'owner': ['Expense', 'Notice'].contains(kind) ? 'c' : 'a',
      'recipient': kind == 'Private' ? 'b' : null,
      'status': stages[kind]?.first,
      'amount': kind == 'Expense'
          ? 500
          : kind == 'Contribution'
          ? 2000
          : 0,
      'history': [],
    },
];
