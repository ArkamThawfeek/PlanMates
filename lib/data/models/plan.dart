import 'package:cloud_firestore/cloud_firestore.dart';

import 'plan_category.dart';
import 'plan_covers.dart';

enum PlanStatus {
  voting('Voting'),
  confirmed('Confirmed'),
  completed('Completed'),
  cancelled('Cancelled');

  const PlanStatus(this.label);
  final String label;

  static PlanStatus fromName(String? name) => PlanStatus.values.firstWhere(
    (s) => s.name == name,
    orElse: () => PlanStatus.voting,
  );
}

/// Reads a date that may be stored as a Firestore Timestamp (remote),
/// int milliseconds (Hive cache) or an ISO string.
DateTime? readDate(Object? v) {
  if (v == null) return null;
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
  if (v is String) return DateTime.tryParse(v);
  return null;
}

Object _writeDate(DateTime d, bool forFirestore) =>
    forFirestore ? Timestamp.fromDate(d) : d.millisecondsSinceEpoch;

Map<String, dynamic> _asMap(Object? v) =>
    v is Map ? v.map((k, val) => MapEntry(k.toString(), val)) : {};

List<T> _asList<T>(Object? v) => v is List ? v.whereType<T>().toList() : <T>[];

class Participant {
  const Participant({required this.uid, required this.name, this.joinedAt});

  final String uid;
  final String name;
  final DateTime? joinedAt;

  factory Participant.fromMap(String uid, Map<String, dynamic> m) =>
      Participant(
        uid: uid,
        name: (m['name'] as String?)?.trim().isNotEmpty == true
            ? m['name'] as String
            : 'Friend',
        joinedAt: readDate(m['joinedAt']),
      );

  Map<String, dynamic> toMap(bool forFirestore) => {
    'name': name,
    if (joinedAt != null) 'joinedAt': _writeDate(joinedAt!, forFirestore),
  };
}

/// An activity suggestion inside a plan that members can vote on.
class ActivityIdea {
  const ActivityIdea({
    required this.id,
    required this.title,
    required this.byId,
    required this.byName,
    required this.voterIds,
    this.createdAt,
  });

  final String id;
  final String title;
  final String byId;
  final String byName;
  final List<String> voterIds;
  final DateTime? createdAt;

  factory ActivityIdea.fromMap(String id, Map<String, dynamic> m) =>
      ActivityIdea(
        id: id,
        title: (m['title'] as String?) ?? 'Idea',
        byId: (m['byId'] as String?) ?? '',
        byName: (m['byName'] as String?) ?? 'Friend',
        voterIds: _asList<String>(m['voterIds']),
        createdAt: readDate(m['createdAt']),
      );

  Map<String, dynamic> toMap(bool forFirestore) => {
    'title': title,
    'byId': byId,
    'byName': byName,
    'voterIds': voterIds,
    if (createdAt != null) 'createdAt': _writeDate(createdAt!, forFirestore),
  };
}

/// A group plan (stored in `plans/{id}` and cached in Hive).
class Plan {
  const Plan({
    required this.id,
    required this.title,
    required this.category,
    required this.coverImage,
    required this.description,
    required this.dateTime,
    required this.location,
    required this.budget,
    required this.maxParticipants,
    required this.candidateDates,
    required this.votingDeadline,
    required this.votingClosed,
    required this.status,
    required this.hostId,
    required this.hostName,
    required this.inviteCode,
    required this.isPublic,
    required this.members,
    required this.pendingInvites,
    required this.dateVotes,
    required this.ideas,
    required this.lastActivity,
    required this.lastActivityAt,
    required this.createdAt,
    required this.updatedAt,
    this.votingClosedAt,
    this.syncPending = false,
  });

  final String id;
  final String title;
  final PlanCategory category;

  /// Key of a bundled cover image (e.g. "movies_2"), always valid.
  final String coverImage;
  final String description;
  final DateTime dateTime;
  final String location;
  final double budget;
  final int maxParticipants;
  final List<DateTime> candidateDates;
  final DateTime? votingDeadline;
  final bool votingClosed;
  final PlanStatus status;
  final String hostId;
  final String hostName;
  final String inviteCode;
  final bool isPublic;
  final Map<String, Participant> members;
  final List<String> pendingInvites;
  final Map<String, int> dateVotes;
  final Map<String, ActivityIdea> ideas;
  final String lastActivity;
  final DateTime lastActivityAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// When the organiser closed voting by confirming a date (null for older
  /// plans or when voting ended because the deadline passed).
  final DateTime? votingClosedAt;

  /// True when this plan was changed offline and is waiting to be uploaded.
  final bool syncPending;

  // ---------- Derived values ----------

  List<String> get memberIds => members.keys.toList();
  int get memberCount => members.length;
  bool get isFull => memberCount >= maxParticipants;
  int get spotsLeft => (maxParticipants - memberCount).clamp(0, 999);
  bool isHost(String? uid) => uid != null && uid == hostId;
  bool isMember(String? uid) => uid != null && members.containsKey(uid);
  bool hasVoted(String? uid) => uid != null && dateVotes.containsKey(uid);
  int get votedCount => dateVotes.keys.where(members.containsKey).length;
  bool get isActive =>
      status == PlanStatus.voting || status == PlanStatus.confirmed;

  int votesFor(int index) => dateVotes.entries
      .where((e) => e.value == index && members.containsKey(e.key))
      .length;

  bool isVotingOpen(DateTime now) =>
      status == PlanStatus.voting &&
      !votingClosed &&
      candidateDates.isNotEmpty &&
      (votingDeadline == null || now.isBefore(votingDeadline!));

  /// Index of the candidate date with the most votes (earliest wins ties).
  int? get leadingDateIndex {
    if (candidateDates.isEmpty) return null;
    var best = 0;
    for (var i = 1; i < candidateDates.length; i++) {
      if (votesFor(i) > votesFor(best)) best = i;
    }
    return votesFor(best) == 0 ? null : best;
  }

  /// Participants with the host first, then by join time.
  List<Participant> get participants {
    final list = members.values.toList()
      ..sort((a, b) {
        if (a.uid == hostId) return -1;
        if (b.uid == hostId) return 1;
        return (a.joinedAt ?? createdAt).compareTo(b.joinedAt ?? createdAt);
      });
    return list;
  }

  List<ActivityIdea> get sortedIdeas =>
      ideas.values.toList()
        ..sort((a, b) => b.voterIds.length.compareTo(a.voterIds.length));

  /// Asset path of the cover image.
  String get coverAsset => PlanCovers.assetPath(coverImage);

  // ---------- Serialisation ----------

  factory Plan.fromMap(String id, Map<String, dynamic> m) {
    final category = PlanCategory.fromName(m['category'] as String?);
    final membersMap = _asMap(m['members']);
    final ideasMap = _asMap(m['ideas']);
    final votes = _asMap(m['dateVotes']);
    final created = readDate(m['createdAt']) ?? DateTime.now();
    return Plan(
      id: id,
      title: (m['title'] as String?) ?? 'Untitled plan',
      category: category,
      // Missing (old plans) or unknown values fall back to the category default.
      coverImage: PlanCovers.resolve(m['coverImage'], category),
      description: (m['description'] as String?) ?? '',
      dateTime: readDate(m['dateTime']) ?? created,
      location: (m['location'] as String?) ?? '',
      budget: (m['budget'] as num?)?.toDouble() ?? 0,
      maxParticipants: (m['maxParticipants'] as num?)?.toInt() ?? 10,
      candidateDates: (m['candidateDates'] is List)
          ? (m['candidateDates'] as List)
                .map(readDate)
                .whereType<DateTime>()
                .toList()
          : <DateTime>[],
      votingDeadline: readDate(m['votingDeadline']),
      votingClosed: (m['votingClosed'] as bool?) ?? false,
      status: PlanStatus.fromName(m['status'] as String?),
      hostId: (m['hostId'] as String?) ?? '',
      hostName: (m['hostName'] as String?) ?? 'Host',
      inviteCode: (m['inviteCode'] as String?) ?? '------',
      isPublic: (m['isPublic'] as bool?) ?? false,
      members: membersMap.map(
        (uid, v) => MapEntry(uid, Participant.fromMap(uid, _asMap(v))),
      ),
      pendingInvites: _asList<String>(m['pendingInvites']),
      dateVotes: votes.map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0)),
      ideas: ideasMap.map(
        (k, v) => MapEntry(k, ActivityIdea.fromMap(k, _asMap(v))),
      ),
      lastActivity: (m['lastActivity'] as String?) ?? '',
      lastActivityAt: readDate(m['lastActivityAt']) ?? created,
      createdAt: created,
      updatedAt: readDate(m['updatedAt']) ?? created,
      votingClosedAt: readDate(m['votingClosedAt']),
      syncPending: (m['syncPending'] as bool?) ?? false,
    );
  }

  /// Fields the host can change on the Create / Edit screen. Used when a
  /// pending offline edit is synced, so votes and members are never overwritten.
  Map<String, dynamic> editableFields({bool forFirestore = true}) => {
    'title': title,
    'category': category.name,
    'coverImage': coverImage,
    'description': description,
    'dateTime': _writeDate(dateTime, forFirestore),
    'location': location,
    'budget': budget,
    'maxParticipants': maxParticipants,
    'candidateDates': candidateDates
        .map((d) => _writeDate(d, forFirestore))
        .toList(),
    'votingDeadline': votingDeadline == null
        ? null
        : _writeDate(votingDeadline!, forFirestore),
    'votingClosed': votingClosed,
    'status': status.name,
    'isPublic': isPublic,
    'lastActivity': lastActivity,
    'lastActivityAt': _writeDate(lastActivityAt, forFirestore),
    'updatedAt': _writeDate(updatedAt, forFirestore),
  };

  Map<String, dynamic> toMap({bool forFirestore = true}) => {
    ...editableFields(forFirestore: forFirestore),
    'hostId': hostId,
    'hostName': hostName,
    'inviteCode': inviteCode,
    'memberIds': memberIds,
    'members': members.map((k, v) => MapEntry(k, v.toMap(forFirestore))),
    'pendingInvites': pendingInvites,
    'dateVotes': dateVotes,
    'ideas': ideas.map((k, v) => MapEntry(k, v.toMap(forFirestore))),
    'createdAt': _writeDate(createdAt, forFirestore),
    if (votingClosedAt != null)
      'votingClosedAt': _writeDate(votingClosedAt!, forFirestore),
    if (!forFirestore) 'syncPending': syncPending,
  };

  Plan copyWith({
    String? title,
    PlanCategory? category,
    String? coverImage,
    String? description,
    DateTime? dateTime,
    String? location,
    double? budget,
    int? maxParticipants,
    List<DateTime>? candidateDates,
    DateTime? votingDeadline,
    bool clearDeadline = false,
    bool? votingClosed,
    PlanStatus? status,
    String? inviteCode,
    bool? isPublic,
    Map<String, Participant>? members,
    List<String>? pendingInvites,
    Map<String, int>? dateVotes,
    Map<String, ActivityIdea>? ideas,
    String? lastActivity,
    DateTime? lastActivityAt,
    DateTime? updatedAt,
    bool? syncPending,
  }) {
    return Plan(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      coverImage: coverImage ?? this.coverImage,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      location: location ?? this.location,
      budget: budget ?? this.budget,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      candidateDates: candidateDates ?? this.candidateDates,
      votingDeadline: clearDeadline
          ? null
          : (votingDeadline ?? this.votingDeadline),
      votingClosed: votingClosed ?? this.votingClosed,
      status: status ?? this.status,
      hostId: hostId,
      hostName: hostName,
      inviteCode: inviteCode ?? this.inviteCode,
      isPublic: isPublic ?? this.isPublic,
      members: members ?? this.members,
      pendingInvites: pendingInvites ?? this.pendingInvites,
      dateVotes: dateVotes ?? this.dateVotes,
      ideas: ideas ?? this.ideas,
      lastActivity: lastActivity ?? this.lastActivity,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      votingClosedAt: votingClosedAt,
      syncPending: syncPending ?? this.syncPending,
    );
  }
}
