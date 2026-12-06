// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $MailboxesTable extends Mailboxes
    with TableInfo<$MailboxesTable, Mailboxe> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MailboxesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imapHostMeta = const VerificationMeta(
    'imapHost',
  );
  @override
  late final GeneratedColumn<String> imapHost = GeneratedColumn<String>(
    'imap_host',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('imap.gmail.com'),
  );
  static const VerificationMeta _portMeta = const VerificationMeta('port');
  @override
  late final GeneratedColumn<int> port = GeneratedColumn<int>(
    'port',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(993),
  );
  static const VerificationMeta _folderMeta = const VerificationMeta('folder');
  @override
  late final GeneratedColumn<String> folder = GeneratedColumn<String>(
    'folder',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[Gmail]/All Mail'),
  );
  static const VerificationMeta _lastUidMeta = const VerificationMeta(
    'lastUid',
  );
  @override
  late final GeneratedColumn<int> lastUid = GeneratedColumn<int>(
    'last_uid',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uidValidityMeta = const VerificationMeta(
    'uidValidity',
  );
  @override
  late final GeneratedColumn<int> uidValidity = GeneratedColumn<int>(
    'uid_validity',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastPullAtMeta = const VerificationMeta(
    'lastPullAt',
  );
  @override
  late final GeneratedColumn<String> lastPullAt = GeneratedColumn<String>(
    'last_pull_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    label,
    email,
    imapHost,
    port,
    folder,
    lastUid,
    uidValidity,
    lastPullAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mailboxes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Mailboxe> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('imap_host')) {
      context.handle(
        _imapHostMeta,
        imapHost.isAcceptableOrUnknown(data['imap_host']!, _imapHostMeta),
      );
    }
    if (data.containsKey('port')) {
      context.handle(
        _portMeta,
        port.isAcceptableOrUnknown(data['port']!, _portMeta),
      );
    }
    if (data.containsKey('folder')) {
      context.handle(
        _folderMeta,
        folder.isAcceptableOrUnknown(data['folder']!, _folderMeta),
      );
    }
    if (data.containsKey('last_uid')) {
      context.handle(
        _lastUidMeta,
        lastUid.isAcceptableOrUnknown(data['last_uid']!, _lastUidMeta),
      );
    }
    if (data.containsKey('uid_validity')) {
      context.handle(
        _uidValidityMeta,
        uidValidity.isAcceptableOrUnknown(
          data['uid_validity']!,
          _uidValidityMeta,
        ),
      );
    }
    if (data.containsKey('last_pull_at')) {
      context.handle(
        _lastPullAtMeta,
        lastPullAt.isAcceptableOrUnknown(
          data['last_pull_at']!,
          _lastPullAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Mailboxe map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Mailboxe(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      imapHost: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}imap_host'],
      )!,
      port: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}port'],
      )!,
      folder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder'],
      )!,
      lastUid: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_uid'],
      ),
      uidValidity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}uid_validity'],
      ),
      lastPullAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_pull_at'],
      ),
    );
  }

  @override
  $MailboxesTable createAlias(String alias) {
    return $MailboxesTable(attachedDatabase, alias);
  }
}

class Mailboxe extends DataClass implements Insertable<Mailboxe> {
  final int id;
  final String label;
  final String email;
  final String imapHost;
  final int port;
  final String folder;
  final int? lastUid;
  final int? uidValidity;
  final String? lastPullAt;
  const Mailboxe({
    required this.id,
    required this.label,
    required this.email,
    required this.imapHost,
    required this.port,
    required this.folder,
    this.lastUid,
    this.uidValidity,
    this.lastPullAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['label'] = Variable<String>(label);
    map['email'] = Variable<String>(email);
    map['imap_host'] = Variable<String>(imapHost);
    map['port'] = Variable<int>(port);
    map['folder'] = Variable<String>(folder);
    if (!nullToAbsent || lastUid != null) {
      map['last_uid'] = Variable<int>(lastUid);
    }
    if (!nullToAbsent || uidValidity != null) {
      map['uid_validity'] = Variable<int>(uidValidity);
    }
    if (!nullToAbsent || lastPullAt != null) {
      map['last_pull_at'] = Variable<String>(lastPullAt);
    }
    return map;
  }

  MailboxesCompanion toCompanion(bool nullToAbsent) {
    return MailboxesCompanion(
      id: Value(id),
      label: Value(label),
      email: Value(email),
      imapHost: Value(imapHost),
      port: Value(port),
      folder: Value(folder),
      lastUid: lastUid == null && nullToAbsent
          ? const Value.absent()
          : Value(lastUid),
      uidValidity: uidValidity == null && nullToAbsent
          ? const Value.absent()
          : Value(uidValidity),
      lastPullAt: lastPullAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPullAt),
    );
  }

  factory Mailboxe.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Mailboxe(
      id: serializer.fromJson<int>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      email: serializer.fromJson<String>(json['email']),
      imapHost: serializer.fromJson<String>(json['imapHost']),
      port: serializer.fromJson<int>(json['port']),
      folder: serializer.fromJson<String>(json['folder']),
      lastUid: serializer.fromJson<int?>(json['lastUid']),
      uidValidity: serializer.fromJson<int?>(json['uidValidity']),
      lastPullAt: serializer.fromJson<String?>(json['lastPullAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'label': serializer.toJson<String>(label),
      'email': serializer.toJson<String>(email),
      'imapHost': serializer.toJson<String>(imapHost),
      'port': serializer.toJson<int>(port),
      'folder': serializer.toJson<String>(folder),
      'lastUid': serializer.toJson<int?>(lastUid),
      'uidValidity': serializer.toJson<int?>(uidValidity),
      'lastPullAt': serializer.toJson<String?>(lastPullAt),
    };
  }

  Mailboxe copyWith({
    int? id,
    String? label,
    String? email,
    String? imapHost,
    int? port,
    String? folder,
    Value<int?> lastUid = const Value.absent(),
    Value<int?> uidValidity = const Value.absent(),
    Value<String?> lastPullAt = const Value.absent(),
  }) => Mailboxe(
    id: id ?? this.id,
    label: label ?? this.label,
    email: email ?? this.email,
    imapHost: imapHost ?? this.imapHost,
    port: port ?? this.port,
    folder: folder ?? this.folder,
    lastUid: lastUid.present ? lastUid.value : this.lastUid,
    uidValidity: uidValidity.present ? uidValidity.value : this.uidValidity,
    lastPullAt: lastPullAt.present ? lastPullAt.value : this.lastPullAt,
  );
  Mailboxe copyWithCompanion(MailboxesCompanion data) {
    return Mailboxe(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      email: data.email.present ? data.email.value : this.email,
      imapHost: data.imapHost.present ? data.imapHost.value : this.imapHost,
      port: data.port.present ? data.port.value : this.port,
      folder: data.folder.present ? data.folder.value : this.folder,
      lastUid: data.lastUid.present ? data.lastUid.value : this.lastUid,
      uidValidity: data.uidValidity.present
          ? data.uidValidity.value
          : this.uidValidity,
      lastPullAt: data.lastPullAt.present
          ? data.lastPullAt.value
          : this.lastPullAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Mailboxe(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('email: $email, ')
          ..write('imapHost: $imapHost, ')
          ..write('port: $port, ')
          ..write('folder: $folder, ')
          ..write('lastUid: $lastUid, ')
          ..write('uidValidity: $uidValidity, ')
          ..write('lastPullAt: $lastPullAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    label,
    email,
    imapHost,
    port,
    folder,
    lastUid,
    uidValidity,
    lastPullAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Mailboxe &&
          other.id == this.id &&
          other.label == this.label &&
          other.email == this.email &&
          other.imapHost == this.imapHost &&
          other.port == this.port &&
          other.folder == this.folder &&
          other.lastUid == this.lastUid &&
          other.uidValidity == this.uidValidity &&
          other.lastPullAt == this.lastPullAt);
}

class MailboxesCompanion extends UpdateCompanion<Mailboxe> {
  final Value<int> id;
  final Value<String> label;
  final Value<String> email;
  final Value<String> imapHost;
  final Value<int> port;
  final Value<String> folder;
  final Value<int?> lastUid;
  final Value<int?> uidValidity;
  final Value<String?> lastPullAt;
  const MailboxesCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.email = const Value.absent(),
    this.imapHost = const Value.absent(),
    this.port = const Value.absent(),
    this.folder = const Value.absent(),
    this.lastUid = const Value.absent(),
    this.uidValidity = const Value.absent(),
    this.lastPullAt = const Value.absent(),
  });
  MailboxesCompanion.insert({
    this.id = const Value.absent(),
    required String label,
    required String email,
    this.imapHost = const Value.absent(),
    this.port = const Value.absent(),
    this.folder = const Value.absent(),
    this.lastUid = const Value.absent(),
    this.uidValidity = const Value.absent(),
    this.lastPullAt = const Value.absent(),
  }) : label = Value(label),
       email = Value(email);
  static Insertable<Mailboxe> custom({
    Expression<int>? id,
    Expression<String>? label,
    Expression<String>? email,
    Expression<String>? imapHost,
    Expression<int>? port,
    Expression<String>? folder,
    Expression<int>? lastUid,
    Expression<int>? uidValidity,
    Expression<String>? lastPullAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (email != null) 'email': email,
      if (imapHost != null) 'imap_host': imapHost,
      if (port != null) 'port': port,
      if (folder != null) 'folder': folder,
      if (lastUid != null) 'last_uid': lastUid,
      if (uidValidity != null) 'uid_validity': uidValidity,
      if (lastPullAt != null) 'last_pull_at': lastPullAt,
    });
  }

  MailboxesCompanion copyWith({
    Value<int>? id,
    Value<String>? label,
    Value<String>? email,
    Value<String>? imapHost,
    Value<int>? port,
    Value<String>? folder,
    Value<int?>? lastUid,
    Value<int?>? uidValidity,
    Value<String?>? lastPullAt,
  }) {
    return MailboxesCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      email: email ?? this.email,
      imapHost: imapHost ?? this.imapHost,
      port: port ?? this.port,
      folder: folder ?? this.folder,
      lastUid: lastUid ?? this.lastUid,
      uidValidity: uidValidity ?? this.uidValidity,
      lastPullAt: lastPullAt ?? this.lastPullAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (imapHost.present) {
      map['imap_host'] = Variable<String>(imapHost.value);
    }
    if (port.present) {
      map['port'] = Variable<int>(port.value);
    }
    if (folder.present) {
      map['folder'] = Variable<String>(folder.value);
    }
    if (lastUid.present) {
      map['last_uid'] = Variable<int>(lastUid.value);
    }
    if (uidValidity.present) {
      map['uid_validity'] = Variable<int>(uidValidity.value);
    }
    if (lastPullAt.present) {
      map['last_pull_at'] = Variable<String>(lastPullAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MailboxesCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('email: $email, ')
          ..write('imapHost: $imapHost, ')
          ..write('port: $port, ')
          ..write('folder: $folder, ')
          ..write('lastUid: $lastUid, ')
          ..write('uidValidity: $uidValidity, ')
          ..write('lastPullAt: $lastPullAt')
          ..write(')'))
        .toString();
  }
}

class $RawEmailsTable extends RawEmails
    with TableInfo<$RawEmailsTable, RawEmail> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawEmailsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _mailboxIdMeta = const VerificationMeta(
    'mailboxId',
  );
  @override
  late final GeneratedColumn<int> mailboxId = GeneratedColumn<int>(
    'mailbox_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES mailboxes (id)',
    ),
  );
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<int> uid = GeneratedColumn<int>(
    'uid',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _gmMsgidMeta = const VerificationMeta(
    'gmMsgid',
  );
  @override
  late final GeneratedColumn<String> gmMsgid = GeneratedColumn<String>(
    'gm_msgid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fromAddrMeta = const VerificationMeta(
    'fromAddr',
  );
  @override
  late final GeneratedColumn<String> fromAddr = GeneratedColumn<String>(
    'from_addr',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<String> receivedAt = GeneratedColumn<String>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bodyTextMeta = const VerificationMeta(
    'bodyText',
  );
  @override
  late final GeneratedColumn<String> bodyText = GeneratedColumn<String>(
    'body_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mailboxId,
    uid,
    messageId,
    gmMsgid,
    fromAddr,
    subject,
    receivedAt,
    status,
    reason,
    bodyText,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_emails';
  @override
  VerificationContext validateIntegrity(
    Insertable<RawEmail> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('mailbox_id')) {
      context.handle(
        _mailboxIdMeta,
        mailboxId.isAcceptableOrUnknown(data['mailbox_id']!, _mailboxIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mailboxIdMeta);
    }
    if (data.containsKey('uid')) {
      context.handle(
        _uidMeta,
        uid.isAcceptableOrUnknown(data['uid']!, _uidMeta),
      );
    } else if (isInserting) {
      context.missing(_uidMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('gm_msgid')) {
      context.handle(
        _gmMsgidMeta,
        gmMsgid.isAcceptableOrUnknown(data['gm_msgid']!, _gmMsgidMeta),
      );
    }
    if (data.containsKey('from_addr')) {
      context.handle(
        _fromAddrMeta,
        fromAddr.isAcceptableOrUnknown(data['from_addr']!, _fromAddrMeta),
      );
    } else if (isInserting) {
      context.missing(_fromAddrMeta);
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('body_text')) {
      context.handle(
        _bodyTextMeta,
        bodyText.isAcceptableOrUnknown(data['body_text']!, _bodyTextMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RawEmail map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawEmail(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mailboxId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mailbox_id'],
      )!,
      uid: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}uid'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      gmMsgid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gm_msgid'],
      ),
      fromAddr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_addr'],
      )!,
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}received_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      bodyText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body_text'],
      ),
    );
  }

  @override
  $RawEmailsTable createAlias(String alias) {
    return $RawEmailsTable(attachedDatabase, alias);
  }
}

class RawEmail extends DataClass implements Insertable<RawEmail> {
  final int id;
  final int mailboxId;
  final int uid;
  final String messageId;

  /// Gmail X-GM-MSGID as lowercase hex: the workbook's "Source message ID" column.
  final String? gmMsgid;
  final String fromAddr;
  final String subject;
  final String receivedAt;

  /// parsed | ignored | failed
  final String status;
  final String? reason;

  /// The body as plain text lines (HTML already converted; shown as text only, SPEC §11).
  final String? bodyText;
  const RawEmail({
    required this.id,
    required this.mailboxId,
    required this.uid,
    required this.messageId,
    this.gmMsgid,
    required this.fromAddr,
    required this.subject,
    required this.receivedAt,
    required this.status,
    this.reason,
    this.bodyText,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['mailbox_id'] = Variable<int>(mailboxId);
    map['uid'] = Variable<int>(uid);
    map['message_id'] = Variable<String>(messageId);
    if (!nullToAbsent || gmMsgid != null) {
      map['gm_msgid'] = Variable<String>(gmMsgid);
    }
    map['from_addr'] = Variable<String>(fromAddr);
    map['subject'] = Variable<String>(subject);
    map['received_at'] = Variable<String>(receivedAt);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || bodyText != null) {
      map['body_text'] = Variable<String>(bodyText);
    }
    return map;
  }

  RawEmailsCompanion toCompanion(bool nullToAbsent) {
    return RawEmailsCompanion(
      id: Value(id),
      mailboxId: Value(mailboxId),
      uid: Value(uid),
      messageId: Value(messageId),
      gmMsgid: gmMsgid == null && nullToAbsent
          ? const Value.absent()
          : Value(gmMsgid),
      fromAddr: Value(fromAddr),
      subject: Value(subject),
      receivedAt: Value(receivedAt),
      status: Value(status),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      bodyText: bodyText == null && nullToAbsent
          ? const Value.absent()
          : Value(bodyText),
    );
  }

  factory RawEmail.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawEmail(
      id: serializer.fromJson<int>(json['id']),
      mailboxId: serializer.fromJson<int>(json['mailboxId']),
      uid: serializer.fromJson<int>(json['uid']),
      messageId: serializer.fromJson<String>(json['messageId']),
      gmMsgid: serializer.fromJson<String?>(json['gmMsgid']),
      fromAddr: serializer.fromJson<String>(json['fromAddr']),
      subject: serializer.fromJson<String>(json['subject']),
      receivedAt: serializer.fromJson<String>(json['receivedAt']),
      status: serializer.fromJson<String>(json['status']),
      reason: serializer.fromJson<String?>(json['reason']),
      bodyText: serializer.fromJson<String?>(json['bodyText']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mailboxId': serializer.toJson<int>(mailboxId),
      'uid': serializer.toJson<int>(uid),
      'messageId': serializer.toJson<String>(messageId),
      'gmMsgid': serializer.toJson<String?>(gmMsgid),
      'fromAddr': serializer.toJson<String>(fromAddr),
      'subject': serializer.toJson<String>(subject),
      'receivedAt': serializer.toJson<String>(receivedAt),
      'status': serializer.toJson<String>(status),
      'reason': serializer.toJson<String?>(reason),
      'bodyText': serializer.toJson<String?>(bodyText),
    };
  }

  RawEmail copyWith({
    int? id,
    int? mailboxId,
    int? uid,
    String? messageId,
    Value<String?> gmMsgid = const Value.absent(),
    String? fromAddr,
    String? subject,
    String? receivedAt,
    String? status,
    Value<String?> reason = const Value.absent(),
    Value<String?> bodyText = const Value.absent(),
  }) => RawEmail(
    id: id ?? this.id,
    mailboxId: mailboxId ?? this.mailboxId,
    uid: uid ?? this.uid,
    messageId: messageId ?? this.messageId,
    gmMsgid: gmMsgid.present ? gmMsgid.value : this.gmMsgid,
    fromAddr: fromAddr ?? this.fromAddr,
    subject: subject ?? this.subject,
    receivedAt: receivedAt ?? this.receivedAt,
    status: status ?? this.status,
    reason: reason.present ? reason.value : this.reason,
    bodyText: bodyText.present ? bodyText.value : this.bodyText,
  );
  RawEmail copyWithCompanion(RawEmailsCompanion data) {
    return RawEmail(
      id: data.id.present ? data.id.value : this.id,
      mailboxId: data.mailboxId.present ? data.mailboxId.value : this.mailboxId,
      uid: data.uid.present ? data.uid.value : this.uid,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      gmMsgid: data.gmMsgid.present ? data.gmMsgid.value : this.gmMsgid,
      fromAddr: data.fromAddr.present ? data.fromAddr.value : this.fromAddr,
      subject: data.subject.present ? data.subject.value : this.subject,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      status: data.status.present ? data.status.value : this.status,
      reason: data.reason.present ? data.reason.value : this.reason,
      bodyText: data.bodyText.present ? data.bodyText.value : this.bodyText,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawEmail(')
          ..write('id: $id, ')
          ..write('mailboxId: $mailboxId, ')
          ..write('uid: $uid, ')
          ..write('messageId: $messageId, ')
          ..write('gmMsgid: $gmMsgid, ')
          ..write('fromAddr: $fromAddr, ')
          ..write('subject: $subject, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('status: $status, ')
          ..write('reason: $reason, ')
          ..write('bodyText: $bodyText')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mailboxId,
    uid,
    messageId,
    gmMsgid,
    fromAddr,
    subject,
    receivedAt,
    status,
    reason,
    bodyText,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawEmail &&
          other.id == this.id &&
          other.mailboxId == this.mailboxId &&
          other.uid == this.uid &&
          other.messageId == this.messageId &&
          other.gmMsgid == this.gmMsgid &&
          other.fromAddr == this.fromAddr &&
          other.subject == this.subject &&
          other.receivedAt == this.receivedAt &&
          other.status == this.status &&
          other.reason == this.reason &&
          other.bodyText == this.bodyText);
}

class RawEmailsCompanion extends UpdateCompanion<RawEmail> {
  final Value<int> id;
  final Value<int> mailboxId;
  final Value<int> uid;
  final Value<String> messageId;
  final Value<String?> gmMsgid;
  final Value<String> fromAddr;
  final Value<String> subject;
  final Value<String> receivedAt;
  final Value<String> status;
  final Value<String?> reason;
  final Value<String?> bodyText;
  const RawEmailsCompanion({
    this.id = const Value.absent(),
    this.mailboxId = const Value.absent(),
    this.uid = const Value.absent(),
    this.messageId = const Value.absent(),
    this.gmMsgid = const Value.absent(),
    this.fromAddr = const Value.absent(),
    this.subject = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.reason = const Value.absent(),
    this.bodyText = const Value.absent(),
  });
  RawEmailsCompanion.insert({
    this.id = const Value.absent(),
    required int mailboxId,
    required int uid,
    required String messageId,
    this.gmMsgid = const Value.absent(),
    required String fromAddr,
    required String subject,
    required String receivedAt,
    required String status,
    this.reason = const Value.absent(),
    this.bodyText = const Value.absent(),
  }) : mailboxId = Value(mailboxId),
       uid = Value(uid),
       messageId = Value(messageId),
       fromAddr = Value(fromAddr),
       subject = Value(subject),
       receivedAt = Value(receivedAt),
       status = Value(status);
  static Insertable<RawEmail> custom({
    Expression<int>? id,
    Expression<int>? mailboxId,
    Expression<int>? uid,
    Expression<String>? messageId,
    Expression<String>? gmMsgid,
    Expression<String>? fromAddr,
    Expression<String>? subject,
    Expression<String>? receivedAt,
    Expression<String>? status,
    Expression<String>? reason,
    Expression<String>? bodyText,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mailboxId != null) 'mailbox_id': mailboxId,
      if (uid != null) 'uid': uid,
      if (messageId != null) 'message_id': messageId,
      if (gmMsgid != null) 'gm_msgid': gmMsgid,
      if (fromAddr != null) 'from_addr': fromAddr,
      if (subject != null) 'subject': subject,
      if (receivedAt != null) 'received_at': receivedAt,
      if (status != null) 'status': status,
      if (reason != null) 'reason': reason,
      if (bodyText != null) 'body_text': bodyText,
    });
  }

  RawEmailsCompanion copyWith({
    Value<int>? id,
    Value<int>? mailboxId,
    Value<int>? uid,
    Value<String>? messageId,
    Value<String?>? gmMsgid,
    Value<String>? fromAddr,
    Value<String>? subject,
    Value<String>? receivedAt,
    Value<String>? status,
    Value<String?>? reason,
    Value<String?>? bodyText,
  }) {
    return RawEmailsCompanion(
      id: id ?? this.id,
      mailboxId: mailboxId ?? this.mailboxId,
      uid: uid ?? this.uid,
      messageId: messageId ?? this.messageId,
      gmMsgid: gmMsgid ?? this.gmMsgid,
      fromAddr: fromAddr ?? this.fromAddr,
      subject: subject ?? this.subject,
      receivedAt: receivedAt ?? this.receivedAt,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      bodyText: bodyText ?? this.bodyText,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mailboxId.present) {
      map['mailbox_id'] = Variable<int>(mailboxId.value);
    }
    if (uid.present) {
      map['uid'] = Variable<int>(uid.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (gmMsgid.present) {
      map['gm_msgid'] = Variable<String>(gmMsgid.value);
    }
    if (fromAddr.present) {
      map['from_addr'] = Variable<String>(fromAddr.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<String>(receivedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (bodyText.present) {
      map['body_text'] = Variable<String>(bodyText.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawEmailsCompanion(')
          ..write('id: $id, ')
          ..write('mailboxId: $mailboxId, ')
          ..write('uid: $uid, ')
          ..write('messageId: $messageId, ')
          ..write('gmMsgid: $gmMsgid, ')
          ..write('fromAddr: $fromAddr, ')
          ..write('subject: $subject, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('status: $status, ')
          ..write('reason: $reason, ')
          ..write('bodyText: $bodyText')
          ..write(')'))
        .toString();
  }
}

class $CustomersTable extends Customers
    with TableInfo<$CustomersTable, Customer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _defaultFileIdMeta = const VerificationMeta(
    'defaultFileId',
  );
  @override
  late final GeneratedColumn<int> defaultFileId = GeneratedColumn<int>(
    'default_file_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    phone,
    defaultFileId,
    isActive,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'customers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Customer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('default_file_id')) {
      context.handle(
        _defaultFileIdMeta,
        defaultFileId.isAcceptableOrUnknown(
          data['default_file_id']!,
          _defaultFileIdMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Customer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Customer(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      defaultFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_file_id'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CustomersTable createAlias(String alias) {
    return $CustomersTable(attachedDatabase, alias);
  }
}

class Customer extends DataClass implements Insertable<Customer> {
  final int id;
  final String name;
  final String? phone;
  final int? defaultFileId;
  final bool isActive;
  final String createdAt;
  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.defaultFileId,
    required this.isActive,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    if (!nullToAbsent || defaultFileId != null) {
      map['default_file_id'] = Variable<int>(defaultFileId);
    }
    map['is_active'] = Variable<bool>(isActive);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  CustomersCompanion toCompanion(bool nullToAbsent) {
    return CustomersCompanion(
      id: Value(id),
      name: Value(name),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      defaultFileId: defaultFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultFileId),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
    );
  }

  factory Customer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Customer(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String?>(json['phone']),
      defaultFileId: serializer.fromJson<int?>(json['defaultFileId']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String?>(phone),
      'defaultFileId': serializer.toJson<int?>(defaultFileId),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  Customer copyWith({
    int? id,
    String? name,
    Value<String?> phone = const Value.absent(),
    Value<int?> defaultFileId = const Value.absent(),
    bool? isActive,
    String? createdAt,
  }) => Customer(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone.present ? phone.value : this.phone,
    defaultFileId: defaultFileId.present
        ? defaultFileId.value
        : this.defaultFileId,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
  );
  Customer copyWithCompanion(CustomersCompanion data) {
    return Customer(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      defaultFileId: data.defaultFileId.present
          ? data.defaultFileId.value
          : this.defaultFileId,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Customer(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('defaultFileId: $defaultFileId, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, phone, defaultFileId, isActive, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Customer &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.defaultFileId == this.defaultFileId &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt);
}

class CustomersCompanion extends UpdateCompanion<Customer> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> phone;
  final Value<int?> defaultFileId;
  final Value<bool> isActive;
  final Value<String> createdAt;
  const CustomersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.defaultFileId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CustomersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.phone = const Value.absent(),
    this.defaultFileId = const Value.absent(),
    this.isActive = const Value.absent(),
    required String createdAt,
  }) : name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<Customer> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<int>? defaultFileId,
    Expression<bool>? isActive,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (defaultFileId != null) 'default_file_id': defaultFileId,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CustomersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? phone,
    Value<int?>? defaultFileId,
    Value<bool>? isActive,
    Value<String>? createdAt,
  }) {
    return CustomersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      defaultFileId: defaultFileId ?? this.defaultFileId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (defaultFileId.present) {
      map['default_file_id'] = Variable<int>(defaultFileId.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('defaultFileId: $defaultFileId, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, Transaction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _paypalTxnIdMeta = const VerificationMeta(
    'paypalTxnId',
  );
  @override
  late final GeneratedColumn<String> paypalTxnId = GeneratedColumn<String>(
    'paypal_txn_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventStatusMeta = const VerificationMeta(
    'eventStatus',
  );
  @override
  late final GeneratedColumn<String> eventStatus = GeneratedColumn<String>(
    'event_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderNameMeta = const VerificationMeta(
    'senderName',
  );
  @override
  late final GeneratedColumn<String> senderName = GeneratedColumn<String>(
    'sender_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderEmailMeta = const VerificationMeta(
    'senderEmail',
  );
  @override
  late final GeneratedColumn<String> senderEmail = GeneratedColumn<String>(
    'sender_email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recipientEmailMeta = const VerificationMeta(
    'recipientEmail',
  );
  @override
  late final GeneratedColumn<String> recipientEmail = GeneratedColumn<String>(
    'recipient_email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageStatusMeta = const VerificationMeta(
    'messageStatus',
  );
  @override
  late final GeneratedColumn<String> messageStatus = GeneratedColumn<String>(
    'message_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grossMinorMeta = const VerificationMeta(
    'grossMinor',
  );
  @override
  late final GeneratedColumn<int> grossMinor = GeneratedColumn<int>(
    'gross_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _feeMinorMeta = const VerificationMeta(
    'feeMinor',
  );
  @override
  late final GeneratedColumn<int> feeMinor = GeneratedColumn<int>(
    'fee_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _netMinorMeta = const VerificationMeta(
    'netMinor',
  );
  @override
  late final GeneratedColumn<int> netMinor = GeneratedColumn<int>(
    'net_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _netUsdMinorMeta = const VerificationMeta(
    'netUsdMinor',
  );
  @override
  late final GeneratedColumn<int> netUsdMinor = GeneratedColumn<int>(
    'net_usd_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<String> receivedAt = GeneratedColumn<String>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relatedTxnIdMeta = const VerificationMeta(
    'relatedTxnId',
  );
  @override
  late final GeneratedColumn<String> relatedTxnId = GeneratedColumn<String>(
    'related_txn_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  @override
  late final GeneratedColumn<int> customerId = GeneratedColumn<int>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES customers (id)',
    ),
  );
  static const VerificationMeta _rawEmailIdMeta = const VerificationMeta(
    'rawEmailId',
  );
  @override
  late final GeneratedColumn<int> rawEmailId = GeneratedColumn<int>(
    'raw_email_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES raw_emails (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    paypalTxnId,
    type,
    eventStatus,
    senderName,
    senderEmail,
    recipientEmail,
    subject,
    messageStatus,
    note,
    currency,
    grossMinor,
    feeMinor,
    netMinor,
    netUsdMinor,
    receivedAt,
    relatedTxnId,
    customerId,
    rawEmailId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Transaction> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('paypal_txn_id')) {
      context.handle(
        _paypalTxnIdMeta,
        paypalTxnId.isAcceptableOrUnknown(
          data['paypal_txn_id']!,
          _paypalTxnIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_paypalTxnIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('event_status')) {
      context.handle(
        _eventStatusMeta,
        eventStatus.isAcceptableOrUnknown(
          data['event_status']!,
          _eventStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_eventStatusMeta);
    }
    if (data.containsKey('sender_name')) {
      context.handle(
        _senderNameMeta,
        senderName.isAcceptableOrUnknown(data['sender_name']!, _senderNameMeta),
      );
    } else if (isInserting) {
      context.missing(_senderNameMeta);
    }
    if (data.containsKey('sender_email')) {
      context.handle(
        _senderEmailMeta,
        senderEmail.isAcceptableOrUnknown(
          data['sender_email']!,
          _senderEmailMeta,
        ),
      );
    }
    if (data.containsKey('recipient_email')) {
      context.handle(
        _recipientEmailMeta,
        recipientEmail.isAcceptableOrUnknown(
          data['recipient_email']!,
          _recipientEmailMeta,
        ),
      );
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('message_status')) {
      context.handle(
        _messageStatusMeta,
        messageStatus.isAcceptableOrUnknown(
          data['message_status']!,
          _messageStatusMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('gross_minor')) {
      context.handle(
        _grossMinorMeta,
        grossMinor.isAcceptableOrUnknown(data['gross_minor']!, _grossMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_grossMinorMeta);
    }
    if (data.containsKey('fee_minor')) {
      context.handle(
        _feeMinorMeta,
        feeMinor.isAcceptableOrUnknown(data['fee_minor']!, _feeMinorMeta),
      );
    }
    if (data.containsKey('net_minor')) {
      context.handle(
        _netMinorMeta,
        netMinor.isAcceptableOrUnknown(data['net_minor']!, _netMinorMeta),
      );
    }
    if (data.containsKey('net_usd_minor')) {
      context.handle(
        _netUsdMinorMeta,
        netUsdMinor.isAcceptableOrUnknown(
          data['net_usd_minor']!,
          _netUsdMinorMeta,
        ),
      );
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('related_txn_id')) {
      context.handle(
        _relatedTxnIdMeta,
        relatedTxnId.isAcceptableOrUnknown(
          data['related_txn_id']!,
          _relatedTxnIdMeta,
        ),
      );
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    }
    if (data.containsKey('raw_email_id')) {
      context.handle(
        _rawEmailIdMeta,
        rawEmailId.isAcceptableOrUnknown(
          data['raw_email_id']!,
          _rawEmailIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Transaction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Transaction(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      paypalTxnId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paypal_txn_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      eventStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_status'],
      )!,
      senderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_name'],
      )!,
      senderEmail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_email'],
      ),
      recipientEmail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recipient_email'],
      ),
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      messageStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_status'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      grossMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}gross_minor'],
      )!,
      feeMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fee_minor'],
      ),
      netMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}net_minor'],
      ),
      netUsdMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}net_usd_minor'],
      ),
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}received_at'],
      )!,
      relatedTxnId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}related_txn_id'],
      ),
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}customer_id'],
      ),
      rawEmailId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}raw_email_id'],
      ),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class Transaction extends DataClass implements Insertable<Transaction> {
  final int id;
  final String paypalTxnId;

  /// received | sent | refund | reversal
  final String type;

  /// completed | pending | failed | refunded
  final String eventStatus;
  final String senderName;
  final String? senderEmail;
  final String? recipientEmail;
  final String subject;

  /// Status text as written in the email (workbook column "الحالة في الرسالة").
  final String? messageStatus;
  final String? note;
  final String currency;
  final int grossMinor;

  /// Null = not known yet ("needs net" badge).
  final int? feeMinor;

  /// PayPal net after its fee, in the transaction currency.
  final int? netMinor;

  /// Net in USD for ILS/EUR sheets (column E "USD Amount"); equals netMinor for USD.
  final int? netUsdMinor;
  final String receivedAt;

  /// For refund/reversal emails: the original transfer's PayPal id.
  final String? relatedTxnId;
  final int? customerId;
  final int? rawEmailId;
  const Transaction({
    required this.id,
    required this.paypalTxnId,
    required this.type,
    required this.eventStatus,
    required this.senderName,
    this.senderEmail,
    this.recipientEmail,
    required this.subject,
    this.messageStatus,
    this.note,
    required this.currency,
    required this.grossMinor,
    this.feeMinor,
    this.netMinor,
    this.netUsdMinor,
    required this.receivedAt,
    this.relatedTxnId,
    this.customerId,
    this.rawEmailId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['paypal_txn_id'] = Variable<String>(paypalTxnId);
    map['type'] = Variable<String>(type);
    map['event_status'] = Variable<String>(eventStatus);
    map['sender_name'] = Variable<String>(senderName);
    if (!nullToAbsent || senderEmail != null) {
      map['sender_email'] = Variable<String>(senderEmail);
    }
    if (!nullToAbsent || recipientEmail != null) {
      map['recipient_email'] = Variable<String>(recipientEmail);
    }
    map['subject'] = Variable<String>(subject);
    if (!nullToAbsent || messageStatus != null) {
      map['message_status'] = Variable<String>(messageStatus);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['currency'] = Variable<String>(currency);
    map['gross_minor'] = Variable<int>(grossMinor);
    if (!nullToAbsent || feeMinor != null) {
      map['fee_minor'] = Variable<int>(feeMinor);
    }
    if (!nullToAbsent || netMinor != null) {
      map['net_minor'] = Variable<int>(netMinor);
    }
    if (!nullToAbsent || netUsdMinor != null) {
      map['net_usd_minor'] = Variable<int>(netUsdMinor);
    }
    map['received_at'] = Variable<String>(receivedAt);
    if (!nullToAbsent || relatedTxnId != null) {
      map['related_txn_id'] = Variable<String>(relatedTxnId);
    }
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<int>(customerId);
    }
    if (!nullToAbsent || rawEmailId != null) {
      map['raw_email_id'] = Variable<int>(rawEmailId);
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      paypalTxnId: Value(paypalTxnId),
      type: Value(type),
      eventStatus: Value(eventStatus),
      senderName: Value(senderName),
      senderEmail: senderEmail == null && nullToAbsent
          ? const Value.absent()
          : Value(senderEmail),
      recipientEmail: recipientEmail == null && nullToAbsent
          ? const Value.absent()
          : Value(recipientEmail),
      subject: Value(subject),
      messageStatus: messageStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(messageStatus),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      currency: Value(currency),
      grossMinor: Value(grossMinor),
      feeMinor: feeMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(feeMinor),
      netMinor: netMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(netMinor),
      netUsdMinor: netUsdMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(netUsdMinor),
      receivedAt: Value(receivedAt),
      relatedTxnId: relatedTxnId == null && nullToAbsent
          ? const Value.absent()
          : Value(relatedTxnId),
      customerId: customerId == null && nullToAbsent
          ? const Value.absent()
          : Value(customerId),
      rawEmailId: rawEmailId == null && nullToAbsent
          ? const Value.absent()
          : Value(rawEmailId),
    );
  }

  factory Transaction.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Transaction(
      id: serializer.fromJson<int>(json['id']),
      paypalTxnId: serializer.fromJson<String>(json['paypalTxnId']),
      type: serializer.fromJson<String>(json['type']),
      eventStatus: serializer.fromJson<String>(json['eventStatus']),
      senderName: serializer.fromJson<String>(json['senderName']),
      senderEmail: serializer.fromJson<String?>(json['senderEmail']),
      recipientEmail: serializer.fromJson<String?>(json['recipientEmail']),
      subject: serializer.fromJson<String>(json['subject']),
      messageStatus: serializer.fromJson<String?>(json['messageStatus']),
      note: serializer.fromJson<String?>(json['note']),
      currency: serializer.fromJson<String>(json['currency']),
      grossMinor: serializer.fromJson<int>(json['grossMinor']),
      feeMinor: serializer.fromJson<int?>(json['feeMinor']),
      netMinor: serializer.fromJson<int?>(json['netMinor']),
      netUsdMinor: serializer.fromJson<int?>(json['netUsdMinor']),
      receivedAt: serializer.fromJson<String>(json['receivedAt']),
      relatedTxnId: serializer.fromJson<String?>(json['relatedTxnId']),
      customerId: serializer.fromJson<int?>(json['customerId']),
      rawEmailId: serializer.fromJson<int?>(json['rawEmailId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'paypalTxnId': serializer.toJson<String>(paypalTxnId),
      'type': serializer.toJson<String>(type),
      'eventStatus': serializer.toJson<String>(eventStatus),
      'senderName': serializer.toJson<String>(senderName),
      'senderEmail': serializer.toJson<String?>(senderEmail),
      'recipientEmail': serializer.toJson<String?>(recipientEmail),
      'subject': serializer.toJson<String>(subject),
      'messageStatus': serializer.toJson<String?>(messageStatus),
      'note': serializer.toJson<String?>(note),
      'currency': serializer.toJson<String>(currency),
      'grossMinor': serializer.toJson<int>(grossMinor),
      'feeMinor': serializer.toJson<int?>(feeMinor),
      'netMinor': serializer.toJson<int?>(netMinor),
      'netUsdMinor': serializer.toJson<int?>(netUsdMinor),
      'receivedAt': serializer.toJson<String>(receivedAt),
      'relatedTxnId': serializer.toJson<String?>(relatedTxnId),
      'customerId': serializer.toJson<int?>(customerId),
      'rawEmailId': serializer.toJson<int?>(rawEmailId),
    };
  }

  Transaction copyWith({
    int? id,
    String? paypalTxnId,
    String? type,
    String? eventStatus,
    String? senderName,
    Value<String?> senderEmail = const Value.absent(),
    Value<String?> recipientEmail = const Value.absent(),
    String? subject,
    Value<String?> messageStatus = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? currency,
    int? grossMinor,
    Value<int?> feeMinor = const Value.absent(),
    Value<int?> netMinor = const Value.absent(),
    Value<int?> netUsdMinor = const Value.absent(),
    String? receivedAt,
    Value<String?> relatedTxnId = const Value.absent(),
    Value<int?> customerId = const Value.absent(),
    Value<int?> rawEmailId = const Value.absent(),
  }) => Transaction(
    id: id ?? this.id,
    paypalTxnId: paypalTxnId ?? this.paypalTxnId,
    type: type ?? this.type,
    eventStatus: eventStatus ?? this.eventStatus,
    senderName: senderName ?? this.senderName,
    senderEmail: senderEmail.present ? senderEmail.value : this.senderEmail,
    recipientEmail: recipientEmail.present
        ? recipientEmail.value
        : this.recipientEmail,
    subject: subject ?? this.subject,
    messageStatus: messageStatus.present
        ? messageStatus.value
        : this.messageStatus,
    note: note.present ? note.value : this.note,
    currency: currency ?? this.currency,
    grossMinor: grossMinor ?? this.grossMinor,
    feeMinor: feeMinor.present ? feeMinor.value : this.feeMinor,
    netMinor: netMinor.present ? netMinor.value : this.netMinor,
    netUsdMinor: netUsdMinor.present ? netUsdMinor.value : this.netUsdMinor,
    receivedAt: receivedAt ?? this.receivedAt,
    relatedTxnId: relatedTxnId.present ? relatedTxnId.value : this.relatedTxnId,
    customerId: customerId.present ? customerId.value : this.customerId,
    rawEmailId: rawEmailId.present ? rawEmailId.value : this.rawEmailId,
  );
  Transaction copyWithCompanion(TransactionsCompanion data) {
    return Transaction(
      id: data.id.present ? data.id.value : this.id,
      paypalTxnId: data.paypalTxnId.present
          ? data.paypalTxnId.value
          : this.paypalTxnId,
      type: data.type.present ? data.type.value : this.type,
      eventStatus: data.eventStatus.present
          ? data.eventStatus.value
          : this.eventStatus,
      senderName: data.senderName.present
          ? data.senderName.value
          : this.senderName,
      senderEmail: data.senderEmail.present
          ? data.senderEmail.value
          : this.senderEmail,
      recipientEmail: data.recipientEmail.present
          ? data.recipientEmail.value
          : this.recipientEmail,
      subject: data.subject.present ? data.subject.value : this.subject,
      messageStatus: data.messageStatus.present
          ? data.messageStatus.value
          : this.messageStatus,
      note: data.note.present ? data.note.value : this.note,
      currency: data.currency.present ? data.currency.value : this.currency,
      grossMinor: data.grossMinor.present
          ? data.grossMinor.value
          : this.grossMinor,
      feeMinor: data.feeMinor.present ? data.feeMinor.value : this.feeMinor,
      netMinor: data.netMinor.present ? data.netMinor.value : this.netMinor,
      netUsdMinor: data.netUsdMinor.present
          ? data.netUsdMinor.value
          : this.netUsdMinor,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      relatedTxnId: data.relatedTxnId.present
          ? data.relatedTxnId.value
          : this.relatedTxnId,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      rawEmailId: data.rawEmailId.present
          ? data.rawEmailId.value
          : this.rawEmailId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Transaction(')
          ..write('id: $id, ')
          ..write('paypalTxnId: $paypalTxnId, ')
          ..write('type: $type, ')
          ..write('eventStatus: $eventStatus, ')
          ..write('senderName: $senderName, ')
          ..write('senderEmail: $senderEmail, ')
          ..write('recipientEmail: $recipientEmail, ')
          ..write('subject: $subject, ')
          ..write('messageStatus: $messageStatus, ')
          ..write('note: $note, ')
          ..write('currency: $currency, ')
          ..write('grossMinor: $grossMinor, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('netMinor: $netMinor, ')
          ..write('netUsdMinor: $netUsdMinor, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('relatedTxnId: $relatedTxnId, ')
          ..write('customerId: $customerId, ')
          ..write('rawEmailId: $rawEmailId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    paypalTxnId,
    type,
    eventStatus,
    senderName,
    senderEmail,
    recipientEmail,
    subject,
    messageStatus,
    note,
    currency,
    grossMinor,
    feeMinor,
    netMinor,
    netUsdMinor,
    receivedAt,
    relatedTxnId,
    customerId,
    rawEmailId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Transaction &&
          other.id == this.id &&
          other.paypalTxnId == this.paypalTxnId &&
          other.type == this.type &&
          other.eventStatus == this.eventStatus &&
          other.senderName == this.senderName &&
          other.senderEmail == this.senderEmail &&
          other.recipientEmail == this.recipientEmail &&
          other.subject == this.subject &&
          other.messageStatus == this.messageStatus &&
          other.note == this.note &&
          other.currency == this.currency &&
          other.grossMinor == this.grossMinor &&
          other.feeMinor == this.feeMinor &&
          other.netMinor == this.netMinor &&
          other.netUsdMinor == this.netUsdMinor &&
          other.receivedAt == this.receivedAt &&
          other.relatedTxnId == this.relatedTxnId &&
          other.customerId == this.customerId &&
          other.rawEmailId == this.rawEmailId);
}

class TransactionsCompanion extends UpdateCompanion<Transaction> {
  final Value<int> id;
  final Value<String> paypalTxnId;
  final Value<String> type;
  final Value<String> eventStatus;
  final Value<String> senderName;
  final Value<String?> senderEmail;
  final Value<String?> recipientEmail;
  final Value<String> subject;
  final Value<String?> messageStatus;
  final Value<String?> note;
  final Value<String> currency;
  final Value<int> grossMinor;
  final Value<int?> feeMinor;
  final Value<int?> netMinor;
  final Value<int?> netUsdMinor;
  final Value<String> receivedAt;
  final Value<String?> relatedTxnId;
  final Value<int?> customerId;
  final Value<int?> rawEmailId;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.paypalTxnId = const Value.absent(),
    this.type = const Value.absent(),
    this.eventStatus = const Value.absent(),
    this.senderName = const Value.absent(),
    this.senderEmail = const Value.absent(),
    this.recipientEmail = const Value.absent(),
    this.subject = const Value.absent(),
    this.messageStatus = const Value.absent(),
    this.note = const Value.absent(),
    this.currency = const Value.absent(),
    this.grossMinor = const Value.absent(),
    this.feeMinor = const Value.absent(),
    this.netMinor = const Value.absent(),
    this.netUsdMinor = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.relatedTxnId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.rawEmailId = const Value.absent(),
  });
  TransactionsCompanion.insert({
    this.id = const Value.absent(),
    required String paypalTxnId,
    required String type,
    required String eventStatus,
    required String senderName,
    this.senderEmail = const Value.absent(),
    this.recipientEmail = const Value.absent(),
    required String subject,
    this.messageStatus = const Value.absent(),
    this.note = const Value.absent(),
    required String currency,
    required int grossMinor,
    this.feeMinor = const Value.absent(),
    this.netMinor = const Value.absent(),
    this.netUsdMinor = const Value.absent(),
    required String receivedAt,
    this.relatedTxnId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.rawEmailId = const Value.absent(),
  }) : paypalTxnId = Value(paypalTxnId),
       type = Value(type),
       eventStatus = Value(eventStatus),
       senderName = Value(senderName),
       subject = Value(subject),
       currency = Value(currency),
       grossMinor = Value(grossMinor),
       receivedAt = Value(receivedAt);
  static Insertable<Transaction> custom({
    Expression<int>? id,
    Expression<String>? paypalTxnId,
    Expression<String>? type,
    Expression<String>? eventStatus,
    Expression<String>? senderName,
    Expression<String>? senderEmail,
    Expression<String>? recipientEmail,
    Expression<String>? subject,
    Expression<String>? messageStatus,
    Expression<String>? note,
    Expression<String>? currency,
    Expression<int>? grossMinor,
    Expression<int>? feeMinor,
    Expression<int>? netMinor,
    Expression<int>? netUsdMinor,
    Expression<String>? receivedAt,
    Expression<String>? relatedTxnId,
    Expression<int>? customerId,
    Expression<int>? rawEmailId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (paypalTxnId != null) 'paypal_txn_id': paypalTxnId,
      if (type != null) 'type': type,
      if (eventStatus != null) 'event_status': eventStatus,
      if (senderName != null) 'sender_name': senderName,
      if (senderEmail != null) 'sender_email': senderEmail,
      if (recipientEmail != null) 'recipient_email': recipientEmail,
      if (subject != null) 'subject': subject,
      if (messageStatus != null) 'message_status': messageStatus,
      if (note != null) 'note': note,
      if (currency != null) 'currency': currency,
      if (grossMinor != null) 'gross_minor': grossMinor,
      if (feeMinor != null) 'fee_minor': feeMinor,
      if (netMinor != null) 'net_minor': netMinor,
      if (netUsdMinor != null) 'net_usd_minor': netUsdMinor,
      if (receivedAt != null) 'received_at': receivedAt,
      if (relatedTxnId != null) 'related_txn_id': relatedTxnId,
      if (customerId != null) 'customer_id': customerId,
      if (rawEmailId != null) 'raw_email_id': rawEmailId,
    });
  }

  TransactionsCompanion copyWith({
    Value<int>? id,
    Value<String>? paypalTxnId,
    Value<String>? type,
    Value<String>? eventStatus,
    Value<String>? senderName,
    Value<String?>? senderEmail,
    Value<String?>? recipientEmail,
    Value<String>? subject,
    Value<String?>? messageStatus,
    Value<String?>? note,
    Value<String>? currency,
    Value<int>? grossMinor,
    Value<int?>? feeMinor,
    Value<int?>? netMinor,
    Value<int?>? netUsdMinor,
    Value<String>? receivedAt,
    Value<String?>? relatedTxnId,
    Value<int?>? customerId,
    Value<int?>? rawEmailId,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      paypalTxnId: paypalTxnId ?? this.paypalTxnId,
      type: type ?? this.type,
      eventStatus: eventStatus ?? this.eventStatus,
      senderName: senderName ?? this.senderName,
      senderEmail: senderEmail ?? this.senderEmail,
      recipientEmail: recipientEmail ?? this.recipientEmail,
      subject: subject ?? this.subject,
      messageStatus: messageStatus ?? this.messageStatus,
      note: note ?? this.note,
      currency: currency ?? this.currency,
      grossMinor: grossMinor ?? this.grossMinor,
      feeMinor: feeMinor ?? this.feeMinor,
      netMinor: netMinor ?? this.netMinor,
      netUsdMinor: netUsdMinor ?? this.netUsdMinor,
      receivedAt: receivedAt ?? this.receivedAt,
      relatedTxnId: relatedTxnId ?? this.relatedTxnId,
      customerId: customerId ?? this.customerId,
      rawEmailId: rawEmailId ?? this.rawEmailId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (paypalTxnId.present) {
      map['paypal_txn_id'] = Variable<String>(paypalTxnId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (eventStatus.present) {
      map['event_status'] = Variable<String>(eventStatus.value);
    }
    if (senderName.present) {
      map['sender_name'] = Variable<String>(senderName.value);
    }
    if (senderEmail.present) {
      map['sender_email'] = Variable<String>(senderEmail.value);
    }
    if (recipientEmail.present) {
      map['recipient_email'] = Variable<String>(recipientEmail.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (messageStatus.present) {
      map['message_status'] = Variable<String>(messageStatus.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (grossMinor.present) {
      map['gross_minor'] = Variable<int>(grossMinor.value);
    }
    if (feeMinor.present) {
      map['fee_minor'] = Variable<int>(feeMinor.value);
    }
    if (netMinor.present) {
      map['net_minor'] = Variable<int>(netMinor.value);
    }
    if (netUsdMinor.present) {
      map['net_usd_minor'] = Variable<int>(netUsdMinor.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<String>(receivedAt.value);
    }
    if (relatedTxnId.present) {
      map['related_txn_id'] = Variable<String>(relatedTxnId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<int>(customerId.value);
    }
    if (rawEmailId.present) {
      map['raw_email_id'] = Variable<int>(rawEmailId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('paypalTxnId: $paypalTxnId, ')
          ..write('type: $type, ')
          ..write('eventStatus: $eventStatus, ')
          ..write('senderName: $senderName, ')
          ..write('senderEmail: $senderEmail, ')
          ..write('recipientEmail: $recipientEmail, ')
          ..write('subject: $subject, ')
          ..write('messageStatus: $messageStatus, ')
          ..write('note: $note, ')
          ..write('currency: $currency, ')
          ..write('grossMinor: $grossMinor, ')
          ..write('feeMinor: $feeMinor, ')
          ..write('netMinor: $netMinor, ')
          ..write('netUsdMinor: $netUsdMinor, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('relatedTxnId: $relatedTxnId, ')
          ..write('customerId: $customerId, ')
          ..write('rawEmailId: $rawEmailId')
          ..write(')'))
        .toString();
  }
}

class $LedgerFilesTable extends LedgerFiles
    with TableInfo<$LedgerFilesTable, LedgerFile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LedgerFilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _displayPathMeta = const VerificationMeta(
    'displayPath',
  );
  @override
  late final GeneratedColumn<String> displayPath = GeneratedColumn<String>(
    'display_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  @override
  late final GeneratedColumn<int> customerId = GeneratedColumn<int>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES customers (id)',
    ),
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastWrittenAtMeta = const VerificationMeta(
    'lastWrittenAt',
  );
  @override
  late final GeneratedColumn<String> lastWrittenAt = GeneratedColumn<String>(
    'last_written_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastKnownSummaryMeta = const VerificationMeta(
    'lastKnownSummary',
  );
  @override
  late final GeneratedColumn<String> lastKnownSummary = GeneratedColumn<String>(
    'last_known_summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    uri,
    displayPath,
    customerId,
    isDefault,
    lastWrittenAt,
    lastKnownSummary,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ledger_files';
  @override
  VerificationContext validateIntegrity(
    Insertable<LedgerFile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('uri')) {
      context.handle(
        _uriMeta,
        uri.isAcceptableOrUnknown(data['uri']!, _uriMeta),
      );
    } else if (isInserting) {
      context.missing(_uriMeta);
    }
    if (data.containsKey('display_path')) {
      context.handle(
        _displayPathMeta,
        displayPath.isAcceptableOrUnknown(
          data['display_path']!,
          _displayPathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayPathMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('last_written_at')) {
      context.handle(
        _lastWrittenAtMeta,
        lastWrittenAt.isAcceptableOrUnknown(
          data['last_written_at']!,
          _lastWrittenAtMeta,
        ),
      );
    }
    if (data.containsKey('last_known_summary')) {
      context.handle(
        _lastKnownSummaryMeta,
        lastKnownSummary.isAcceptableOrUnknown(
          data['last_known_summary']!,
          _lastKnownSummaryMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LedgerFile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LedgerFile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      )!,
      displayPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_path'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}customer_id'],
      ),
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      lastWrittenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_written_at'],
      ),
      lastKnownSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_known_summary'],
      ),
    );
  }

  @override
  $LedgerFilesTable createAlias(String alias) {
    return $LedgerFilesTable(attachedDatabase, alias);
  }
}

class LedgerFile extends DataClass implements Insertable<LedgerFile> {
  final int id;
  final String title;

  /// Persistable SAF content URI.
  final String uri;
  final String displayPath;
  final int? customerId;
  final bool isDefault;
  final String? lastWrittenAt;

  /// Last summary read from the file (JSON), to show it offline without reopening.
  final String? lastKnownSummary;
  const LedgerFile({
    required this.id,
    required this.title,
    required this.uri,
    required this.displayPath,
    this.customerId,
    required this.isDefault,
    this.lastWrittenAt,
    this.lastKnownSummary,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['uri'] = Variable<String>(uri);
    map['display_path'] = Variable<String>(displayPath);
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<int>(customerId);
    }
    map['is_default'] = Variable<bool>(isDefault);
    if (!nullToAbsent || lastWrittenAt != null) {
      map['last_written_at'] = Variable<String>(lastWrittenAt);
    }
    if (!nullToAbsent || lastKnownSummary != null) {
      map['last_known_summary'] = Variable<String>(lastKnownSummary);
    }
    return map;
  }

  LedgerFilesCompanion toCompanion(bool nullToAbsent) {
    return LedgerFilesCompanion(
      id: Value(id),
      title: Value(title),
      uri: Value(uri),
      displayPath: Value(displayPath),
      customerId: customerId == null && nullToAbsent
          ? const Value.absent()
          : Value(customerId),
      isDefault: Value(isDefault),
      lastWrittenAt: lastWrittenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastWrittenAt),
      lastKnownSummary: lastKnownSummary == null && nullToAbsent
          ? const Value.absent()
          : Value(lastKnownSummary),
    );
  }

  factory LedgerFile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LedgerFile(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      uri: serializer.fromJson<String>(json['uri']),
      displayPath: serializer.fromJson<String>(json['displayPath']),
      customerId: serializer.fromJson<int?>(json['customerId']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      lastWrittenAt: serializer.fromJson<String?>(json['lastWrittenAt']),
      lastKnownSummary: serializer.fromJson<String?>(json['lastKnownSummary']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'uri': serializer.toJson<String>(uri),
      'displayPath': serializer.toJson<String>(displayPath),
      'customerId': serializer.toJson<int?>(customerId),
      'isDefault': serializer.toJson<bool>(isDefault),
      'lastWrittenAt': serializer.toJson<String?>(lastWrittenAt),
      'lastKnownSummary': serializer.toJson<String?>(lastKnownSummary),
    };
  }

  LedgerFile copyWith({
    int? id,
    String? title,
    String? uri,
    String? displayPath,
    Value<int?> customerId = const Value.absent(),
    bool? isDefault,
    Value<String?> lastWrittenAt = const Value.absent(),
    Value<String?> lastKnownSummary = const Value.absent(),
  }) => LedgerFile(
    id: id ?? this.id,
    title: title ?? this.title,
    uri: uri ?? this.uri,
    displayPath: displayPath ?? this.displayPath,
    customerId: customerId.present ? customerId.value : this.customerId,
    isDefault: isDefault ?? this.isDefault,
    lastWrittenAt: lastWrittenAt.present
        ? lastWrittenAt.value
        : this.lastWrittenAt,
    lastKnownSummary: lastKnownSummary.present
        ? lastKnownSummary.value
        : this.lastKnownSummary,
  );
  LedgerFile copyWithCompanion(LedgerFilesCompanion data) {
    return LedgerFile(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      uri: data.uri.present ? data.uri.value : this.uri,
      displayPath: data.displayPath.present
          ? data.displayPath.value
          : this.displayPath,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      lastWrittenAt: data.lastWrittenAt.present
          ? data.lastWrittenAt.value
          : this.lastWrittenAt,
      lastKnownSummary: data.lastKnownSummary.present
          ? data.lastKnownSummary.value
          : this.lastKnownSummary,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LedgerFile(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('uri: $uri, ')
          ..write('displayPath: $displayPath, ')
          ..write('customerId: $customerId, ')
          ..write('isDefault: $isDefault, ')
          ..write('lastWrittenAt: $lastWrittenAt, ')
          ..write('lastKnownSummary: $lastKnownSummary')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    uri,
    displayPath,
    customerId,
    isDefault,
    lastWrittenAt,
    lastKnownSummary,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LedgerFile &&
          other.id == this.id &&
          other.title == this.title &&
          other.uri == this.uri &&
          other.displayPath == this.displayPath &&
          other.customerId == this.customerId &&
          other.isDefault == this.isDefault &&
          other.lastWrittenAt == this.lastWrittenAt &&
          other.lastKnownSummary == this.lastKnownSummary);
}

class LedgerFilesCompanion extends UpdateCompanion<LedgerFile> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> uri;
  final Value<String> displayPath;
  final Value<int?> customerId;
  final Value<bool> isDefault;
  final Value<String?> lastWrittenAt;
  final Value<String?> lastKnownSummary;
  const LedgerFilesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.uri = const Value.absent(),
    this.displayPath = const Value.absent(),
    this.customerId = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.lastWrittenAt = const Value.absent(),
    this.lastKnownSummary = const Value.absent(),
  });
  LedgerFilesCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required String uri,
    required String displayPath,
    this.customerId = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.lastWrittenAt = const Value.absent(),
    this.lastKnownSummary = const Value.absent(),
  }) : title = Value(title),
       uri = Value(uri),
       displayPath = Value(displayPath);
  static Insertable<LedgerFile> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? uri,
    Expression<String>? displayPath,
    Expression<int>? customerId,
    Expression<bool>? isDefault,
    Expression<String>? lastWrittenAt,
    Expression<String>? lastKnownSummary,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (uri != null) 'uri': uri,
      if (displayPath != null) 'display_path': displayPath,
      if (customerId != null) 'customer_id': customerId,
      if (isDefault != null) 'is_default': isDefault,
      if (lastWrittenAt != null) 'last_written_at': lastWrittenAt,
      if (lastKnownSummary != null) 'last_known_summary': lastKnownSummary,
    });
  }

  LedgerFilesCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? uri,
    Value<String>? displayPath,
    Value<int?>? customerId,
    Value<bool>? isDefault,
    Value<String?>? lastWrittenAt,
    Value<String?>? lastKnownSummary,
  }) {
    return LedgerFilesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      uri: uri ?? this.uri,
      displayPath: displayPath ?? this.displayPath,
      customerId: customerId ?? this.customerId,
      isDefault: isDefault ?? this.isDefault,
      lastWrittenAt: lastWrittenAt ?? this.lastWrittenAt,
      lastKnownSummary: lastKnownSummary ?? this.lastKnownSummary,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (displayPath.present) {
      map['display_path'] = Variable<String>(displayPath.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<int>(customerId.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (lastWrittenAt.present) {
      map['last_written_at'] = Variable<String>(lastWrittenAt.value);
    }
    if (lastKnownSummary.present) {
      map['last_known_summary'] = Variable<String>(lastKnownSummary.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LedgerFilesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('uri: $uri, ')
          ..write('displayPath: $displayPath, ')
          ..write('customerId: $customerId, ')
          ..write('isDefault: $isDefault, ')
          ..write('lastWrittenAt: $lastWrittenAt, ')
          ..write('lastKnownSummary: $lastKnownSummary')
          ..write(')'))
        .toString();
  }
}

class $FileItemsTable extends FileItems
    with TableInfo<$FileItemsTable, FileItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FileItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<int> fileId = GeneratedColumn<int>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES ledger_files (id)',
    ),
  );
  static const VerificationMeta _sheetNameMeta = const VerificationMeta(
    'sheetName',
  );
  @override
  late final GeneratedColumn<String> sheetName = GeneratedColumn<String>(
    'sheet_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemKindMeta = const VerificationMeta(
    'itemKind',
  );
  @override
  late final GeneratedColumn<String> itemKind = GeneratedColumn<String>(
    'item_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rowNumberMeta = const VerificationMeta(
    'rowNumber',
  );
  @override
  late final GeneratedColumn<int> rowNumber = GeneratedColumn<int>(
    'row_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seqNumberMeta = const VerificationMeta(
    'seqNumber',
  );
  @override
  late final GeneratedColumn<int> seqNumber = GeneratedColumn<int>(
    'seq_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sentAtMeta = const VerificationMeta('sentAt');
  @override
  late final GeneratedColumn<String> sentAt = GeneratedColumn<String>(
    'sent_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    fileId,
    sheetName,
    itemKind,
    itemId,
    rowNumber,
    seqNumber,
    sentAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'file_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<FileItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('sheet_name')) {
      context.handle(
        _sheetNameMeta,
        sheetName.isAcceptableOrUnknown(data['sheet_name']!, _sheetNameMeta),
      );
    } else if (isInserting) {
      context.missing(_sheetNameMeta);
    }
    if (data.containsKey('item_kind')) {
      context.handle(
        _itemKindMeta,
        itemKind.isAcceptableOrUnknown(data['item_kind']!, _itemKindMeta),
      );
    } else if (isInserting) {
      context.missing(_itemKindMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('row_number')) {
      context.handle(
        _rowNumberMeta,
        rowNumber.isAcceptableOrUnknown(data['row_number']!, _rowNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_rowNumberMeta);
    }
    if (data.containsKey('seq_number')) {
      context.handle(
        _seqNumberMeta,
        seqNumber.isAcceptableOrUnknown(data['seq_number']!, _seqNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_seqNumberMeta);
    }
    if (data.containsKey('sent_at')) {
      context.handle(
        _sentAtMeta,
        sentAt.isAcceptableOrUnknown(data['sent_at']!, _sentAtMeta),
      );
    } else if (isInserting) {
      context.missing(_sentAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId, itemKind, itemId};
  @override
  FileItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FileItem(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_id'],
      )!,
      sheetName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sheet_name'],
      )!,
      itemKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_kind'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}item_id'],
      )!,
      rowNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_number'],
      )!,
      seqNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq_number'],
      )!,
      sentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sent_at'],
      )!,
    );
  }

  @override
  $FileItemsTable createAlias(String alias) {
    return $FileItemsTable(attachedDatabase, alias);
  }
}

class FileItem extends DataClass implements Insertable<FileItem> {
  final int fileId;
  final String sheetName;

  /// txn | payment
  final String itemKind;
  final int itemId;
  final int rowNumber;

  /// The "#" written in column A.
  final int seqNumber;
  final String sentAt;
  const FileItem({
    required this.fileId,
    required this.sheetName,
    required this.itemKind,
    required this.itemId,
    required this.rowNumber,
    required this.seqNumber,
    required this.sentAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<int>(fileId);
    map['sheet_name'] = Variable<String>(sheetName);
    map['item_kind'] = Variable<String>(itemKind);
    map['item_id'] = Variable<int>(itemId);
    map['row_number'] = Variable<int>(rowNumber);
    map['seq_number'] = Variable<int>(seqNumber);
    map['sent_at'] = Variable<String>(sentAt);
    return map;
  }

  FileItemsCompanion toCompanion(bool nullToAbsent) {
    return FileItemsCompanion(
      fileId: Value(fileId),
      sheetName: Value(sheetName),
      itemKind: Value(itemKind),
      itemId: Value(itemId),
      rowNumber: Value(rowNumber),
      seqNumber: Value(seqNumber),
      sentAt: Value(sentAt),
    );
  }

  factory FileItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FileItem(
      fileId: serializer.fromJson<int>(json['fileId']),
      sheetName: serializer.fromJson<String>(json['sheetName']),
      itemKind: serializer.fromJson<String>(json['itemKind']),
      itemId: serializer.fromJson<int>(json['itemId']),
      rowNumber: serializer.fromJson<int>(json['rowNumber']),
      seqNumber: serializer.fromJson<int>(json['seqNumber']),
      sentAt: serializer.fromJson<String>(json['sentAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<int>(fileId),
      'sheetName': serializer.toJson<String>(sheetName),
      'itemKind': serializer.toJson<String>(itemKind),
      'itemId': serializer.toJson<int>(itemId),
      'rowNumber': serializer.toJson<int>(rowNumber),
      'seqNumber': serializer.toJson<int>(seqNumber),
      'sentAt': serializer.toJson<String>(sentAt),
    };
  }

  FileItem copyWith({
    int? fileId,
    String? sheetName,
    String? itemKind,
    int? itemId,
    int? rowNumber,
    int? seqNumber,
    String? sentAt,
  }) => FileItem(
    fileId: fileId ?? this.fileId,
    sheetName: sheetName ?? this.sheetName,
    itemKind: itemKind ?? this.itemKind,
    itemId: itemId ?? this.itemId,
    rowNumber: rowNumber ?? this.rowNumber,
    seqNumber: seqNumber ?? this.seqNumber,
    sentAt: sentAt ?? this.sentAt,
  );
  FileItem copyWithCompanion(FileItemsCompanion data) {
    return FileItem(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      sheetName: data.sheetName.present ? data.sheetName.value : this.sheetName,
      itemKind: data.itemKind.present ? data.itemKind.value : this.itemKind,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      rowNumber: data.rowNumber.present ? data.rowNumber.value : this.rowNumber,
      seqNumber: data.seqNumber.present ? data.seqNumber.value : this.seqNumber,
      sentAt: data.sentAt.present ? data.sentAt.value : this.sentAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FileItem(')
          ..write('fileId: $fileId, ')
          ..write('sheetName: $sheetName, ')
          ..write('itemKind: $itemKind, ')
          ..write('itemId: $itemId, ')
          ..write('rowNumber: $rowNumber, ')
          ..write('seqNumber: $seqNumber, ')
          ..write('sentAt: $sentAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    fileId,
    sheetName,
    itemKind,
    itemId,
    rowNumber,
    seqNumber,
    sentAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FileItem &&
          other.fileId == this.fileId &&
          other.sheetName == this.sheetName &&
          other.itemKind == this.itemKind &&
          other.itemId == this.itemId &&
          other.rowNumber == this.rowNumber &&
          other.seqNumber == this.seqNumber &&
          other.sentAt == this.sentAt);
}

class FileItemsCompanion extends UpdateCompanion<FileItem> {
  final Value<int> fileId;
  final Value<String> sheetName;
  final Value<String> itemKind;
  final Value<int> itemId;
  final Value<int> rowNumber;
  final Value<int> seqNumber;
  final Value<String> sentAt;
  final Value<int> rowid;
  const FileItemsCompanion({
    this.fileId = const Value.absent(),
    this.sheetName = const Value.absent(),
    this.itemKind = const Value.absent(),
    this.itemId = const Value.absent(),
    this.rowNumber = const Value.absent(),
    this.seqNumber = const Value.absent(),
    this.sentAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FileItemsCompanion.insert({
    required int fileId,
    required String sheetName,
    required String itemKind,
    required int itemId,
    required int rowNumber,
    required int seqNumber,
    required String sentAt,
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       sheetName = Value(sheetName),
       itemKind = Value(itemKind),
       itemId = Value(itemId),
       rowNumber = Value(rowNumber),
       seqNumber = Value(seqNumber),
       sentAt = Value(sentAt);
  static Insertable<FileItem> custom({
    Expression<int>? fileId,
    Expression<String>? sheetName,
    Expression<String>? itemKind,
    Expression<int>? itemId,
    Expression<int>? rowNumber,
    Expression<int>? seqNumber,
    Expression<String>? sentAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (sheetName != null) 'sheet_name': sheetName,
      if (itemKind != null) 'item_kind': itemKind,
      if (itemId != null) 'item_id': itemId,
      if (rowNumber != null) 'row_number': rowNumber,
      if (seqNumber != null) 'seq_number': seqNumber,
      if (sentAt != null) 'sent_at': sentAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FileItemsCompanion copyWith({
    Value<int>? fileId,
    Value<String>? sheetName,
    Value<String>? itemKind,
    Value<int>? itemId,
    Value<int>? rowNumber,
    Value<int>? seqNumber,
    Value<String>? sentAt,
    Value<int>? rowid,
  }) {
    return FileItemsCompanion(
      fileId: fileId ?? this.fileId,
      sheetName: sheetName ?? this.sheetName,
      itemKind: itemKind ?? this.itemKind,
      itemId: itemId ?? this.itemId,
      rowNumber: rowNumber ?? this.rowNumber,
      seqNumber: seqNumber ?? this.seqNumber,
      sentAt: sentAt ?? this.sentAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<int>(fileId.value);
    }
    if (sheetName.present) {
      map['sheet_name'] = Variable<String>(sheetName.value);
    }
    if (itemKind.present) {
      map['item_kind'] = Variable<String>(itemKind.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (rowNumber.present) {
      map['row_number'] = Variable<int>(rowNumber.value);
    }
    if (seqNumber.present) {
      map['seq_number'] = Variable<int>(seqNumber.value);
    }
    if (sentAt.present) {
      map['sent_at'] = Variable<String>(sentAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FileItemsCompanion(')
          ..write('fileId: $fileId, ')
          ..write('sheetName: $sheetName, ')
          ..write('itemKind: $itemKind, ')
          ..write('itemId: $itemId, ')
          ..write('rowNumber: $rowNumber, ')
          ..write('seqNumber: $seqNumber, ')
          ..write('sentAt: $sentAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PaymentsTable extends Payments with TableInfo<$PaymentsTable, Payment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<int> fileId = GeneratedColumn<int>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES ledger_files (id)',
    ),
  );
  static const VerificationMeta _sheetNameMeta = const VerificationMeta(
    'sheetName',
  );
  @override
  late final GeneratedColumn<String> sheetName = GeneratedColumn<String>(
    'sheet_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paidAtMeta = const VerificationMeta('paidAt');
  @override
  late final GeneratedColumn<String> paidAt = GeneratedColumn<String>(
    'paid_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _networkMeta = const VerificationMeta(
    'network',
  );
  @override
  late final GeneratedColumn<String> network = GeneratedColumn<String>(
    'network',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _txIdMeta = const VerificationMeta('txId');
  @override
  late final GeneratedColumn<String> txId = GeneratedColumn<String>(
    'tx_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _walletMeta = const VerificationMeta('wallet');
  @override
  late final GeneratedColumn<String> wallet = GeneratedColumn<String>(
    'wallet',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fileId,
    sheetName,
    amountMinor,
    currency,
    paidAt,
    method,
    network,
    txId,
    wallet,
    note,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Payment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('sheet_name')) {
      context.handle(
        _sheetNameMeta,
        sheetName.isAcceptableOrUnknown(data['sheet_name']!, _sheetNameMeta),
      );
    } else if (isInserting) {
      context.missing(_sheetNameMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('paid_at')) {
      context.handle(
        _paidAtMeta,
        paidAt.isAcceptableOrUnknown(data['paid_at']!, _paidAtMeta),
      );
    } else if (isInserting) {
      context.missing(_paidAtMeta);
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    }
    if (data.containsKey('network')) {
      context.handle(
        _networkMeta,
        network.isAcceptableOrUnknown(data['network']!, _networkMeta),
      );
    }
    if (data.containsKey('tx_id')) {
      context.handle(
        _txIdMeta,
        txId.isAcceptableOrUnknown(data['tx_id']!, _txIdMeta),
      );
    }
    if (data.containsKey('wallet')) {
      context.handle(
        _walletMeta,
        wallet.isAcceptableOrUnknown(data['wallet']!, _walletMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Payment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Payment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_id'],
      )!,
      sheetName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sheet_name'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      paidAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paid_at'],
      )!,
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      ),
      network: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}network'],
      ),
      txId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tx_id'],
      ),
      wallet: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wallet'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PaymentsTable createAlias(String alias) {
    return $PaymentsTable(attachedDatabase, alias);
  }
}

class Payment extends DataClass implements Insertable<Payment> {
  final int id;
  final int fileId;
  final String sheetName;
  final int amountMinor;
  final String currency;
  final String paidAt;

  /// Values from the workbook's own lists (SPEC §5.1).
  final String? method;
  final String? network;
  final String? txId;
  final String? wallet;
  final String? note;
  final String createdAt;
  const Payment({
    required this.id,
    required this.fileId,
    required this.sheetName,
    required this.amountMinor,
    required this.currency,
    required this.paidAt,
    this.method,
    this.network,
    this.txId,
    this.wallet,
    this.note,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['file_id'] = Variable<int>(fileId);
    map['sheet_name'] = Variable<String>(sheetName);
    map['amount_minor'] = Variable<int>(amountMinor);
    map['currency'] = Variable<String>(currency);
    map['paid_at'] = Variable<String>(paidAt);
    if (!nullToAbsent || method != null) {
      map['method'] = Variable<String>(method);
    }
    if (!nullToAbsent || network != null) {
      map['network'] = Variable<String>(network);
    }
    if (!nullToAbsent || txId != null) {
      map['tx_id'] = Variable<String>(txId);
    }
    if (!nullToAbsent || wallet != null) {
      map['wallet'] = Variable<String>(wallet);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  PaymentsCompanion toCompanion(bool nullToAbsent) {
    return PaymentsCompanion(
      id: Value(id),
      fileId: Value(fileId),
      sheetName: Value(sheetName),
      amountMinor: Value(amountMinor),
      currency: Value(currency),
      paidAt: Value(paidAt),
      method: method == null && nullToAbsent
          ? const Value.absent()
          : Value(method),
      network: network == null && nullToAbsent
          ? const Value.absent()
          : Value(network),
      txId: txId == null && nullToAbsent ? const Value.absent() : Value(txId),
      wallet: wallet == null && nullToAbsent
          ? const Value.absent()
          : Value(wallet),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory Payment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Payment(
      id: serializer.fromJson<int>(json['id']),
      fileId: serializer.fromJson<int>(json['fileId']),
      sheetName: serializer.fromJson<String>(json['sheetName']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      currency: serializer.fromJson<String>(json['currency']),
      paidAt: serializer.fromJson<String>(json['paidAt']),
      method: serializer.fromJson<String?>(json['method']),
      network: serializer.fromJson<String?>(json['network']),
      txId: serializer.fromJson<String?>(json['txId']),
      wallet: serializer.fromJson<String?>(json['wallet']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'fileId': serializer.toJson<int>(fileId),
      'sheetName': serializer.toJson<String>(sheetName),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'currency': serializer.toJson<String>(currency),
      'paidAt': serializer.toJson<String>(paidAt),
      'method': serializer.toJson<String?>(method),
      'network': serializer.toJson<String?>(network),
      'txId': serializer.toJson<String?>(txId),
      'wallet': serializer.toJson<String?>(wallet),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  Payment copyWith({
    int? id,
    int? fileId,
    String? sheetName,
    int? amountMinor,
    String? currency,
    String? paidAt,
    Value<String?> method = const Value.absent(),
    Value<String?> network = const Value.absent(),
    Value<String?> txId = const Value.absent(),
    Value<String?> wallet = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? createdAt,
  }) => Payment(
    id: id ?? this.id,
    fileId: fileId ?? this.fileId,
    sheetName: sheetName ?? this.sheetName,
    amountMinor: amountMinor ?? this.amountMinor,
    currency: currency ?? this.currency,
    paidAt: paidAt ?? this.paidAt,
    method: method.present ? method.value : this.method,
    network: network.present ? network.value : this.network,
    txId: txId.present ? txId.value : this.txId,
    wallet: wallet.present ? wallet.value : this.wallet,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
  );
  Payment copyWithCompanion(PaymentsCompanion data) {
    return Payment(
      id: data.id.present ? data.id.value : this.id,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      sheetName: data.sheetName.present ? data.sheetName.value : this.sheetName,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      currency: data.currency.present ? data.currency.value : this.currency,
      paidAt: data.paidAt.present ? data.paidAt.value : this.paidAt,
      method: data.method.present ? data.method.value : this.method,
      network: data.network.present ? data.network.value : this.network,
      txId: data.txId.present ? data.txId.value : this.txId,
      wallet: data.wallet.present ? data.wallet.value : this.wallet,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Payment(')
          ..write('id: $id, ')
          ..write('fileId: $fileId, ')
          ..write('sheetName: $sheetName, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('paidAt: $paidAt, ')
          ..write('method: $method, ')
          ..write('network: $network, ')
          ..write('txId: $txId, ')
          ..write('wallet: $wallet, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    fileId,
    sheetName,
    amountMinor,
    currency,
    paidAt,
    method,
    network,
    txId,
    wallet,
    note,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Payment &&
          other.id == this.id &&
          other.fileId == this.fileId &&
          other.sheetName == this.sheetName &&
          other.amountMinor == this.amountMinor &&
          other.currency == this.currency &&
          other.paidAt == this.paidAt &&
          other.method == this.method &&
          other.network == this.network &&
          other.txId == this.txId &&
          other.wallet == this.wallet &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class PaymentsCompanion extends UpdateCompanion<Payment> {
  final Value<int> id;
  final Value<int> fileId;
  final Value<String> sheetName;
  final Value<int> amountMinor;
  final Value<String> currency;
  final Value<String> paidAt;
  final Value<String?> method;
  final Value<String?> network;
  final Value<String?> txId;
  final Value<String?> wallet;
  final Value<String?> note;
  final Value<String> createdAt;
  const PaymentsCompanion({
    this.id = const Value.absent(),
    this.fileId = const Value.absent(),
    this.sheetName = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.currency = const Value.absent(),
    this.paidAt = const Value.absent(),
    this.method = const Value.absent(),
    this.network = const Value.absent(),
    this.txId = const Value.absent(),
    this.wallet = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PaymentsCompanion.insert({
    this.id = const Value.absent(),
    required int fileId,
    required String sheetName,
    required int amountMinor,
    required String currency,
    required String paidAt,
    this.method = const Value.absent(),
    this.network = const Value.absent(),
    this.txId = const Value.absent(),
    this.wallet = const Value.absent(),
    this.note = const Value.absent(),
    required String createdAt,
  }) : fileId = Value(fileId),
       sheetName = Value(sheetName),
       amountMinor = Value(amountMinor),
       currency = Value(currency),
       paidAt = Value(paidAt),
       createdAt = Value(createdAt);
  static Insertable<Payment> custom({
    Expression<int>? id,
    Expression<int>? fileId,
    Expression<String>? sheetName,
    Expression<int>? amountMinor,
    Expression<String>? currency,
    Expression<String>? paidAt,
    Expression<String>? method,
    Expression<String>? network,
    Expression<String>? txId,
    Expression<String>? wallet,
    Expression<String>? note,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fileId != null) 'file_id': fileId,
      if (sheetName != null) 'sheet_name': sheetName,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (currency != null) 'currency': currency,
      if (paidAt != null) 'paid_at': paidAt,
      if (method != null) 'method': method,
      if (network != null) 'network': network,
      if (txId != null) 'tx_id': txId,
      if (wallet != null) 'wallet': wallet,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PaymentsCompanion copyWith({
    Value<int>? id,
    Value<int>? fileId,
    Value<String>? sheetName,
    Value<int>? amountMinor,
    Value<String>? currency,
    Value<String>? paidAt,
    Value<String?>? method,
    Value<String?>? network,
    Value<String?>? txId,
    Value<String?>? wallet,
    Value<String?>? note,
    Value<String>? createdAt,
  }) {
    return PaymentsCompanion(
      id: id ?? this.id,
      fileId: fileId ?? this.fileId,
      sheetName: sheetName ?? this.sheetName,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      paidAt: paidAt ?? this.paidAt,
      method: method ?? this.method,
      network: network ?? this.network,
      txId: txId ?? this.txId,
      wallet: wallet ?? this.wallet,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (fileId.present) {
      map['file_id'] = Variable<int>(fileId.value);
    }
    if (sheetName.present) {
      map['sheet_name'] = Variable<String>(sheetName.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (paidAt.present) {
      map['paid_at'] = Variable<String>(paidAt.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (network.present) {
      map['network'] = Variable<String>(network.value);
    }
    if (txId.present) {
      map['tx_id'] = Variable<String>(txId.value);
    }
    if (wallet.present) {
      map['wallet'] = Variable<String>(wallet.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentsCompanion(')
          ..write('id: $id, ')
          ..write('fileId: $fileId, ')
          ..write('sheetName: $sheetName, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('paidAt: $paidAt, ')
          ..write('method: $method, ')
          ..write('network: $network, ')
          ..write('txId: $txId, ')
          ..write('wallet: $wallet, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings with TableInfo<$SettingsTable, Setting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Setting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  Setting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Setting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class Setting extends DataClass implements Insertable<Setting> {
  final String key;
  final String value;
  const Setting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory Setting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Setting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  Setting copyWith({String? key, String? value}) =>
      Setting(key: key ?? this.key, value: value ?? this.value);
  Setting copyWithCompanion(SettingsCompanion data) {
    return Setting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Setting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Setting && other.key == this.key && other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<Setting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<Setting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AuditLogTable extends AuditLog
    with TableInfo<$AuditLogTable, AuditLogData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuditLogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<String> at = GeneratedColumn<String>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<int> entityId = GeneratedColumn<int>(
    'entity_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _detailsMeta = const VerificationMeta(
    'details',
  );
  @override
  late final GeneratedColumn<String> details = GeneratedColumn<String>(
    'details',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    at,
    action,
    entity,
    entityId,
    details,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audit_log';
  @override
  VerificationContext validateIntegrity(
    Insertable<AuditLogData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    }
    if (data.containsKey('details')) {
      context.handle(
        _detailsMeta,
        details.isAcceptableOrUnknown(data['details']!, _detailsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AuditLogData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditLogData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}at'],
      )!,
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entity_id'],
      ),
      details: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}details'],
      ),
    );
  }

  @override
  $AuditLogTable createAlias(String alias) {
    return $AuditLogTable(attachedDatabase, alias);
  }
}

class AuditLogData extends DataClass implements Insertable<AuditLogData> {
  final int id;
  final String at;
  final String action;
  final String entity;
  final int? entityId;
  final String? details;
  const AuditLogData({
    required this.id,
    required this.at,
    required this.action,
    required this.entity,
    this.entityId,
    this.details,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['at'] = Variable<String>(at);
    map['action'] = Variable<String>(action);
    map['entity'] = Variable<String>(entity);
    if (!nullToAbsent || entityId != null) {
      map['entity_id'] = Variable<int>(entityId);
    }
    if (!nullToAbsent || details != null) {
      map['details'] = Variable<String>(details);
    }
    return map;
  }

  AuditLogCompanion toCompanion(bool nullToAbsent) {
    return AuditLogCompanion(
      id: Value(id),
      at: Value(at),
      action: Value(action),
      entity: Value(entity),
      entityId: entityId == null && nullToAbsent
          ? const Value.absent()
          : Value(entityId),
      details: details == null && nullToAbsent
          ? const Value.absent()
          : Value(details),
    );
  }

  factory AuditLogData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditLogData(
      id: serializer.fromJson<int>(json['id']),
      at: serializer.fromJson<String>(json['at']),
      action: serializer.fromJson<String>(json['action']),
      entity: serializer.fromJson<String>(json['entity']),
      entityId: serializer.fromJson<int?>(json['entityId']),
      details: serializer.fromJson<String?>(json['details']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'at': serializer.toJson<String>(at),
      'action': serializer.toJson<String>(action),
      'entity': serializer.toJson<String>(entity),
      'entityId': serializer.toJson<int?>(entityId),
      'details': serializer.toJson<String?>(details),
    };
  }

  AuditLogData copyWith({
    int? id,
    String? at,
    String? action,
    String? entity,
    Value<int?> entityId = const Value.absent(),
    Value<String?> details = const Value.absent(),
  }) => AuditLogData(
    id: id ?? this.id,
    at: at ?? this.at,
    action: action ?? this.action,
    entity: entity ?? this.entity,
    entityId: entityId.present ? entityId.value : this.entityId,
    details: details.present ? details.value : this.details,
  );
  AuditLogData copyWithCompanion(AuditLogCompanion data) {
    return AuditLogData(
      id: data.id.present ? data.id.value : this.id,
      at: data.at.present ? data.at.value : this.at,
      action: data.action.present ? data.action.value : this.action,
      entity: data.entity.present ? data.entity.value : this.entity,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      details: data.details.present ? data.details.value : this.details,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditLogData(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('action: $action, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('details: $details')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, at, action, entity, entityId, details);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditLogData &&
          other.id == this.id &&
          other.at == this.at &&
          other.action == this.action &&
          other.entity == this.entity &&
          other.entityId == this.entityId &&
          other.details == this.details);
}

class AuditLogCompanion extends UpdateCompanion<AuditLogData> {
  final Value<int> id;
  final Value<String> at;
  final Value<String> action;
  final Value<String> entity;
  final Value<int?> entityId;
  final Value<String?> details;
  const AuditLogCompanion({
    this.id = const Value.absent(),
    this.at = const Value.absent(),
    this.action = const Value.absent(),
    this.entity = const Value.absent(),
    this.entityId = const Value.absent(),
    this.details = const Value.absent(),
  });
  AuditLogCompanion.insert({
    this.id = const Value.absent(),
    required String at,
    required String action,
    required String entity,
    this.entityId = const Value.absent(),
    this.details = const Value.absent(),
  }) : at = Value(at),
       action = Value(action),
       entity = Value(entity);
  static Insertable<AuditLogData> custom({
    Expression<int>? id,
    Expression<String>? at,
    Expression<String>? action,
    Expression<String>? entity,
    Expression<int>? entityId,
    Expression<String>? details,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (at != null) 'at': at,
      if (action != null) 'action': action,
      if (entity != null) 'entity': entity,
      if (entityId != null) 'entity_id': entityId,
      if (details != null) 'details': details,
    });
  }

  AuditLogCompanion copyWith({
    Value<int>? id,
    Value<String>? at,
    Value<String>? action,
    Value<String>? entity,
    Value<int?>? entityId,
    Value<String?>? details,
  }) {
    return AuditLogCompanion(
      id: id ?? this.id,
      at: at ?? this.at,
      action: action ?? this.action,
      entity: entity ?? this.entity,
      entityId: entityId ?? this.entityId,
      details: details ?? this.details,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (at.present) {
      map['at'] = Variable<String>(at.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<int>(entityId.value);
    }
    if (details.present) {
      map['details'] = Variable<String>(details.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditLogCompanion(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('action: $action, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('details: $details')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $MailboxesTable mailboxes = $MailboxesTable(this);
  late final $RawEmailsTable rawEmails = $RawEmailsTable(this);
  late final $CustomersTable customers = $CustomersTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $LedgerFilesTable ledgerFiles = $LedgerFilesTable(this);
  late final $FileItemsTable fileItems = $FileItemsTable(this);
  late final $PaymentsTable payments = $PaymentsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $AuditLogTable auditLog = $AuditLogTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    mailboxes,
    rawEmails,
    customers,
    transactions,
    ledgerFiles,
    fileItems,
    payments,
    settings,
    auditLog,
  ];
}

typedef $$MailboxesTableCreateCompanionBuilder = MailboxesCompanion Function({
  Value<int> id,
  required String label,
  required String email,
  Value<String> imapHost,
  Value<int> port,
  Value<String> folder,
  Value<int?> lastUid,
  Value<int?> uidValidity,
  Value<String?> lastPullAt,
});
typedef $$MailboxesTableUpdateCompanionBuilder = MailboxesCompanion Function({
  Value<int> id,
  Value<String> label,
  Value<String> email,
  Value<String> imapHost,
  Value<int> port,
  Value<String> folder,
  Value<int?> lastUid,
  Value<int?> uidValidity,
  Value<String?> lastPullAt,
});

final class $$MailboxesTableReferences
    extends BaseReferences<_$AppDatabase, $MailboxesTable, Mailboxe> {
  $$MailboxesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RawEmailsTable, List<RawEmail>>
  _rawEmailsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.rawEmails,
    aliasName: 'mailboxes__id__raw_emails__mailbox_id',
  );

  $$RawEmailsTableProcessedTableManager get rawEmailsRefs {
    final manager = $$RawEmailsTableTableManager(
      $_db,
      $_db.rawEmails,
    ).filter((f) => f.mailboxId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_rawEmailsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MailboxesTableFilterComposer
    extends Composer<_$AppDatabase, $MailboxesTable> {
  $$MailboxesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imapHost => $composableBuilder(
    column: $table.imapHost,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastUid => $composableBuilder(
    column: $table.lastUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uidValidity => $composableBuilder(
    column: $table.uidValidity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastPullAt => $composableBuilder(
    column: $table.lastPullAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> rawEmailsRefs(
    Expression<bool> Function($$RawEmailsTableFilterComposer f) f,
  ) {
    final $$RawEmailsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rawEmails,
      getReferencedColumn: (t) => t.mailboxId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEmailsTableFilterComposer(
            $db: $db,
            $table: $db.rawEmails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MailboxesTableOrderingComposer
    extends Composer<_$AppDatabase, $MailboxesTable> {
  $$MailboxesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imapHost => $composableBuilder(
    column: $table.imapHost,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastUid => $composableBuilder(
    column: $table.lastUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uidValidity => $composableBuilder(
    column: $table.uidValidity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastPullAt => $composableBuilder(
    column: $table.lastPullAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MailboxesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MailboxesTable> {
  $$MailboxesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get imapHost =>
      $composableBuilder(column: $table.imapHost, builder: (column) => column);

  GeneratedColumn<int> get port =>
      $composableBuilder(column: $table.port, builder: (column) => column);

  GeneratedColumn<String> get folder =>
      $composableBuilder(column: $table.folder, builder: (column) => column);

  GeneratedColumn<int> get lastUid =>
      $composableBuilder(column: $table.lastUid, builder: (column) => column);

  GeneratedColumn<int> get uidValidity => $composableBuilder(
    column: $table.uidValidity,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastPullAt => $composableBuilder(
    column: $table.lastPullAt,
    builder: (column) => column,
  );

  Expression<T> rawEmailsRefs<T extends Object>(
    Expression<T> Function($$RawEmailsTableAnnotationComposer a) f,
  ) {
    final $$RawEmailsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rawEmails,
      getReferencedColumn: (t) => t.mailboxId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEmailsTableAnnotationComposer(
            $db: $db,
            $table: $db.rawEmails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MailboxesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MailboxesTable,
          Mailboxe,
          $$MailboxesTableFilterComposer,
          $$MailboxesTableOrderingComposer,
          $$MailboxesTableAnnotationComposer,
          $$MailboxesTableCreateCompanionBuilder,
          $$MailboxesTableUpdateCompanionBuilder,
          (Mailboxe, $$MailboxesTableReferences),
          Mailboxe,
          PrefetchHooks Function({bool rawEmailsRefs})
        > {
  $$MailboxesTableTableManager(_$AppDatabase db, $MailboxesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MailboxesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MailboxesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MailboxesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> imapHost = const Value.absent(),
                Value<int> port = const Value.absent(),
                Value<String> folder = const Value.absent(),
                Value<int?> lastUid = const Value.absent(),
                Value<int?> uidValidity = const Value.absent(),
                Value<String?> lastPullAt = const Value.absent(),
              }) => MailboxesCompanion(
                id: id,
                label: label,
                email: email,
                imapHost: imapHost,
                port: port,
                folder: folder,
                lastUid: lastUid,
                uidValidity: uidValidity,
                lastPullAt: lastPullAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String label,
                required String email,
                Value<String> imapHost = const Value.absent(),
                Value<int> port = const Value.absent(),
                Value<String> folder = const Value.absent(),
                Value<int?> lastUid = const Value.absent(),
                Value<int?> uidValidity = const Value.absent(),
                Value<String?> lastPullAt = const Value.absent(),
              }) => MailboxesCompanion.insert(
                id: id,
                label: label,
                email: email,
                imapHost: imapHost,
                port: port,
                folder: folder,
                lastUid: lastUid,
                uidValidity: uidValidity,
                lastPullAt: lastPullAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MailboxesTable, Mailboxe>(table),
                  $$MailboxesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({rawEmailsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (rawEmailsRefs) db.rawEmails],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (rawEmailsRefs)
                    await $_getPrefetchedDataByColumns<
                      Mailboxe,
                      $MailboxesTable,
                      RawEmail,
                      $RawEmailsTable
                    >(
                      currentTable: table,
                      referencedTable: $$MailboxesTableReferences
                          ._rawEmailsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$MailboxesTableReferences(
                            db,
                            table,
                            p0,
                          ).rawEmailsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'mailbox_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$MailboxesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MailboxesTable,
      Mailboxe,
      $$MailboxesTableFilterComposer,
      $$MailboxesTableOrderingComposer,
      $$MailboxesTableAnnotationComposer,
      $$MailboxesTableCreateCompanionBuilder,
      $$MailboxesTableUpdateCompanionBuilder,
      (Mailboxe, $$MailboxesTableReferences),
      Mailboxe,
      PrefetchHooks Function({bool rawEmailsRefs})
    >;
typedef $$RawEmailsTableCreateCompanionBuilder = RawEmailsCompanion Function({
  Value<int> id,
  required int mailboxId,
  required int uid,
  required String messageId,
  Value<String?> gmMsgid,
  required String fromAddr,
  required String subject,
  required String receivedAt,
  required String status,
  Value<String?> reason,
  Value<String?> bodyText,
});
typedef $$RawEmailsTableUpdateCompanionBuilder = RawEmailsCompanion Function({
  Value<int> id,
  Value<int> mailboxId,
  Value<int> uid,
  Value<String> messageId,
  Value<String?> gmMsgid,
  Value<String> fromAddr,
  Value<String> subject,
  Value<String> receivedAt,
  Value<String> status,
  Value<String?> reason,
  Value<String?> bodyText,
});

final class $$RawEmailsTableReferences
    extends BaseReferences<_$AppDatabase, $RawEmailsTable, RawEmail> {
  $$RawEmailsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MailboxesTable _mailboxIdTable(_$AppDatabase db) =>
      db.mailboxes.createAlias('raw_emails__mailbox_id__mailboxes__id');

  $$MailboxesTableProcessedTableManager get mailboxId {
    final $_column = $_itemColumn<int>('mailbox_id')!;

    final manager = $$MailboxesTableTableManager(
      $_db,
      $_db.mailboxes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mailboxIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<Transaction>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'raw_emails__id__transactions__raw_email_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.rawEmailId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RawEmailsTableFilterComposer
    extends Composer<_$AppDatabase, $RawEmailsTable> {
  $$RawEmailsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gmMsgid => $composableBuilder(
    column: $table.gmMsgid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromAddr => $composableBuilder(
    column: $table.fromAddr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bodyText => $composableBuilder(
    column: $table.bodyText,
    builder: (column) => ColumnFilters(column),
  );

  $$MailboxesTableFilterComposer get mailboxId {
    final $$MailboxesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mailboxId,
      referencedTable: $db.mailboxes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MailboxesTableFilterComposer(
            $db: $db,
            $table: $db.mailboxes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.rawEmailId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RawEmailsTableOrderingComposer
    extends Composer<_$AppDatabase, $RawEmailsTable> {
  $$RawEmailsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gmMsgid => $composableBuilder(
    column: $table.gmMsgid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromAddr => $composableBuilder(
    column: $table.fromAddr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bodyText => $composableBuilder(
    column: $table.bodyText,
    builder: (column) => ColumnOrderings(column),
  );

  $$MailboxesTableOrderingComposer get mailboxId {
    final $$MailboxesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mailboxId,
      referencedTable: $db.mailboxes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MailboxesTableOrderingComposer(
            $db: $db,
            $table: $db.mailboxes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RawEmailsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RawEmailsTable> {
  $$RawEmailsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get gmMsgid =>
      $composableBuilder(column: $table.gmMsgid, builder: (column) => column);

  GeneratedColumn<String> get fromAddr =>
      $composableBuilder(column: $table.fromAddr, builder: (column) => column);

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get bodyText =>
      $composableBuilder(column: $table.bodyText, builder: (column) => column);

  $$MailboxesTableAnnotationComposer get mailboxId {
    final $$MailboxesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mailboxId,
      referencedTable: $db.mailboxes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MailboxesTableAnnotationComposer(
            $db: $db,
            $table: $db.mailboxes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.rawEmailId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RawEmailsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RawEmailsTable,
          RawEmail,
          $$RawEmailsTableFilterComposer,
          $$RawEmailsTableOrderingComposer,
          $$RawEmailsTableAnnotationComposer,
          $$RawEmailsTableCreateCompanionBuilder,
          $$RawEmailsTableUpdateCompanionBuilder,
          (RawEmail, $$RawEmailsTableReferences),
          RawEmail,
          PrefetchHooks Function({bool mailboxId, bool transactionsRefs})
        > {
  $$RawEmailsTableTableManager(_$AppDatabase db, $RawEmailsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RawEmailsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RawEmailsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawEmailsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> mailboxId = const Value.absent(),
                Value<int> uid = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String?> gmMsgid = const Value.absent(),
                Value<String> fromAddr = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<String> receivedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> bodyText = const Value.absent(),
              }) => RawEmailsCompanion(
                id: id,
                mailboxId: mailboxId,
                uid: uid,
                messageId: messageId,
                gmMsgid: gmMsgid,
                fromAddr: fromAddr,
                subject: subject,
                receivedAt: receivedAt,
                status: status,
                reason: reason,
                bodyText: bodyText,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int mailboxId,
                required int uid,
                required String messageId,
                Value<String?> gmMsgid = const Value.absent(),
                required String fromAddr,
                required String subject,
                required String receivedAt,
                required String status,
                Value<String?> reason = const Value.absent(),
                Value<String?> bodyText = const Value.absent(),
              }) => RawEmailsCompanion.insert(
                id: id,
                mailboxId: mailboxId,
                uid: uid,
                messageId: messageId,
                gmMsgid: gmMsgid,
                fromAddr: fromAddr,
                subject: subject,
                receivedAt: receivedAt,
                status: status,
                reason: reason,
                bodyText: bodyText,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RawEmailsTable, RawEmail>(table),
                  $$RawEmailsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({mailboxId = false, transactionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (mailboxId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.mailboxId,
                            referencedTable: $$RawEmailsTableReferences
                                ._mailboxIdTable(db),
                            referencedColumn: $$RawEmailsTableReferences
                                ._mailboxIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          RawEmail,
                          $RawEmailsTable,
                          Transaction,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$RawEmailsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RawEmailsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'raw_email_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$RawEmailsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RawEmailsTable,
      RawEmail,
      $$RawEmailsTableFilterComposer,
      $$RawEmailsTableOrderingComposer,
      $$RawEmailsTableAnnotationComposer,
      $$RawEmailsTableCreateCompanionBuilder,
      $$RawEmailsTableUpdateCompanionBuilder,
      (RawEmail, $$RawEmailsTableReferences),
      RawEmail,
      PrefetchHooks Function({bool mailboxId, bool transactionsRefs})
    >;
typedef $$CustomersTableCreateCompanionBuilder = CustomersCompanion Function({
  Value<int> id,
  required String name,
  Value<String?> phone,
  Value<int?> defaultFileId,
  Value<bool> isActive,
  required String createdAt,
});
typedef $$CustomersTableUpdateCompanionBuilder = CustomersCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String?> phone,
  Value<int?> defaultFileId,
  Value<bool> isActive,
  Value<String> createdAt,
});

final class $$CustomersTableReferences
    extends BaseReferences<_$AppDatabase, $CustomersTable, Customer> {
  $$CustomersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionsTable, List<Transaction>>
  _transactionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'customers__id__transactions__customer_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LedgerFilesTable, List<LedgerFile>>
  _ledgerFilesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.ledgerFiles,
    aliasName: 'customers__id__ledger_files__customer_id',
  );

  $$LedgerFilesTableProcessedTableManager get ledgerFilesRefs {
    final manager = $$LedgerFilesTableTableManager(
      $_db,
      $_db.ledgerFiles,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_ledgerFilesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CustomersTableFilterComposer
    extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultFileId => $composableBuilder(
    column: $table.defaultFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> ledgerFilesRefs(
    Expression<bool> Function($$LedgerFilesTableFilterComposer f) f,
  ) {
    final $$LedgerFilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerFiles,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerFilesTableFilterComposer(
            $db: $db,
            $table: $db.ledgerFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CustomersTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultFileId => $composableBuilder(
    column: $table.defaultFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<int> get defaultFileId => $composableBuilder(
    column: $table.defaultFileId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> ledgerFilesRefs<T extends Object>(
    Expression<T> Function($$LedgerFilesTableAnnotationComposer a) f,
  ) {
    final $$LedgerFilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerFiles,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerFilesTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CustomersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomersTable,
          Customer,
          $$CustomersTableFilterComposer,
          $$CustomersTableOrderingComposer,
          $$CustomersTableAnnotationComposer,
          $$CustomersTableCreateCompanionBuilder,
          $$CustomersTableUpdateCompanionBuilder,
          (Customer, $$CustomersTableReferences),
          Customer,
          PrefetchHooks Function({bool transactionsRefs, bool ledgerFilesRefs})
        > {
  $$CustomersTableTableManager(_$AppDatabase db, $CustomersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<int?> defaultFileId = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
              }) => CustomersCompanion(
                id: id,
                name: name,
                phone: phone,
                defaultFileId: defaultFileId,
                isActive: isActive,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> phone = const Value.absent(),
                Value<int?> defaultFileId = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required String createdAt,
              }) => CustomersCompanion.insert(
                id: id,
                name: name,
                phone: phone,
                defaultFileId: defaultFileId,
                isActive: isActive,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomersTable, Customer>(table),
                  $$CustomersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({transactionsRefs = false, ledgerFilesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                    if (ledgerFilesRefs) db.ledgerFiles,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Customer,
                          $CustomersTable,
                          Transaction,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CustomersTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CustomersTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'customer_id',
                          typedResults: items,
                        ),
                      if (ledgerFilesRefs)
                        await $_getPrefetchedDataByColumns<
                          Customer,
                          $CustomersTable,
                          LedgerFile,
                          $LedgerFilesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CustomersTableReferences
                              ._ledgerFilesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CustomersTableReferences(
                                db,
                                table,
                                p0,
                              ).ledgerFilesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'customer_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CustomersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomersTable,
      Customer,
      $$CustomersTableFilterComposer,
      $$CustomersTableOrderingComposer,
      $$CustomersTableAnnotationComposer,
      $$CustomersTableCreateCompanionBuilder,
      $$CustomersTableUpdateCompanionBuilder,
      (Customer, $$CustomersTableReferences),
      Customer,
      PrefetchHooks Function({bool transactionsRefs, bool ledgerFilesRefs})
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      required String paypalTxnId,
      required String type,
      required String eventStatus,
      required String senderName,
      Value<String?> senderEmail,
      Value<String?> recipientEmail,
      required String subject,
      Value<String?> messageStatus,
      Value<String?> note,
      required String currency,
      required int grossMinor,
      Value<int?> feeMinor,
      Value<int?> netMinor,
      Value<int?> netUsdMinor,
      required String receivedAt,
      Value<String?> relatedTxnId,
      Value<int?> customerId,
      Value<int?> rawEmailId,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      Value<String> paypalTxnId,
      Value<String> type,
      Value<String> eventStatus,
      Value<String> senderName,
      Value<String?> senderEmail,
      Value<String?> recipientEmail,
      Value<String> subject,
      Value<String?> messageStatus,
      Value<String?> note,
      Value<String> currency,
      Value<int> grossMinor,
      Value<int?> feeMinor,
      Value<int?> netMinor,
      Value<int?> netUsdMinor,
      Value<String> receivedAt,
      Value<String?> relatedTxnId,
      Value<int?> customerId,
      Value<int?> rawEmailId,
    });

final class $$TransactionsTableReferences
    extends BaseReferences<_$AppDatabase, $TransactionsTable, Transaction> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CustomersTable _customerIdTable(_$AppDatabase db) =>
      db.customers.createAlias('transactions__customer_id__customers__id');

  $$CustomersTableProcessedTableManager? get customerId {
    final $_column = $_itemColumn<int>('customer_id');
    if ($_column == null) return null;
    final manager = $$CustomersTableTableManager(
      $_db,
      $_db.customers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $RawEmailsTable _rawEmailIdTable(_$AppDatabase db) =>
      db.rawEmails.createAlias('transactions__raw_email_id__raw_emails__id');

  $$RawEmailsTableProcessedTableManager? get rawEmailId {
    final $_column = $_itemColumn<int>('raw_email_id');
    if ($_column == null) return null;
    final manager = $$RawEmailsTableTableManager(
      $_db,
      $_db.rawEmails,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_rawEmailIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paypalTxnId => $composableBuilder(
    column: $table.paypalTxnId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventStatus => $composableBuilder(
    column: $table.eventStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderEmail => $composableBuilder(
    column: $table.senderEmail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recipientEmail => $composableBuilder(
    column: $table.recipientEmail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageStatus => $composableBuilder(
    column: $table.messageStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get grossMinor => $composableBuilder(
    column: $table.grossMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get feeMinor => $composableBuilder(
    column: $table.feeMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get netMinor => $composableBuilder(
    column: $table.netMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get netUsdMinor => $composableBuilder(
    column: $table.netUsdMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relatedTxnId => $composableBuilder(
    column: $table.relatedTxnId,
    builder: (column) => ColumnFilters(column),
  );

  $$CustomersTableFilterComposer get customerId {
    final $$CustomersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomersTableFilterComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawEmailsTableFilterComposer get rawEmailId {
    final $$RawEmailsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEmailId,
      referencedTable: $db.rawEmails,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEmailsTableFilterComposer(
            $db: $db,
            $table: $db.rawEmails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paypalTxnId => $composableBuilder(
    column: $table.paypalTxnId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventStatus => $composableBuilder(
    column: $table.eventStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderEmail => $composableBuilder(
    column: $table.senderEmail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recipientEmail => $composableBuilder(
    column: $table.recipientEmail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageStatus => $composableBuilder(
    column: $table.messageStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get grossMinor => $composableBuilder(
    column: $table.grossMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get feeMinor => $composableBuilder(
    column: $table.feeMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get netMinor => $composableBuilder(
    column: $table.netMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get netUsdMinor => $composableBuilder(
    column: $table.netUsdMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relatedTxnId => $composableBuilder(
    column: $table.relatedTxnId,
    builder: (column) => ColumnOrderings(column),
  );

  $$CustomersTableOrderingComposer get customerId {
    final $$CustomersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomersTableOrderingComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawEmailsTableOrderingComposer get rawEmailId {
    final $$RawEmailsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEmailId,
      referencedTable: $db.rawEmails,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEmailsTableOrderingComposer(
            $db: $db,
            $table: $db.rawEmails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get paypalTxnId => $composableBuilder(
    column: $table.paypalTxnId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get eventStatus => $composableBuilder(
    column: $table.eventStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get senderEmail => $composableBuilder(
    column: $table.senderEmail,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recipientEmail => $composableBuilder(
    column: $table.recipientEmail,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get messageStatus => $composableBuilder(
    column: $table.messageStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<int> get grossMinor => $composableBuilder(
    column: $table.grossMinor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get feeMinor =>
      $composableBuilder(column: $table.feeMinor, builder: (column) => column);

  GeneratedColumn<int> get netMinor =>
      $composableBuilder(column: $table.netMinor, builder: (column) => column);

  GeneratedColumn<int> get netUsdMinor => $composableBuilder(
    column: $table.netUsdMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get relatedTxnId => $composableBuilder(
    column: $table.relatedTxnId,
    builder: (column) => column,
  );

  $$CustomersTableAnnotationComposer get customerId {
    final $$CustomersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomersTableAnnotationComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawEmailsTableAnnotationComposer get rawEmailId {
    final $$RawEmailsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEmailId,
      referencedTable: $db.rawEmails,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEmailsTableAnnotationComposer(
            $db: $db,
            $table: $db.rawEmails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          Transaction,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (Transaction, $$TransactionsTableReferences),
          Transaction,
          PrefetchHooks Function({bool customerId, bool rawEmailId})
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> paypalTxnId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> eventStatus = const Value.absent(),
                Value<String> senderName = const Value.absent(),
                Value<String?> senderEmail = const Value.absent(),
                Value<String?> recipientEmail = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<String?> messageStatus = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> grossMinor = const Value.absent(),
                Value<int?> feeMinor = const Value.absent(),
                Value<int?> netMinor = const Value.absent(),
                Value<int?> netUsdMinor = const Value.absent(),
                Value<String> receivedAt = const Value.absent(),
                Value<String?> relatedTxnId = const Value.absent(),
                Value<int?> customerId = const Value.absent(),
                Value<int?> rawEmailId = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                paypalTxnId: paypalTxnId,
                type: type,
                eventStatus: eventStatus,
                senderName: senderName,
                senderEmail: senderEmail,
                recipientEmail: recipientEmail,
                subject: subject,
                messageStatus: messageStatus,
                note: note,
                currency: currency,
                grossMinor: grossMinor,
                feeMinor: feeMinor,
                netMinor: netMinor,
                netUsdMinor: netUsdMinor,
                receivedAt: receivedAt,
                relatedTxnId: relatedTxnId,
                customerId: customerId,
                rawEmailId: rawEmailId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String paypalTxnId,
                required String type,
                required String eventStatus,
                required String senderName,
                Value<String?> senderEmail = const Value.absent(),
                Value<String?> recipientEmail = const Value.absent(),
                required String subject,
                Value<String?> messageStatus = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required String currency,
                required int grossMinor,
                Value<int?> feeMinor = const Value.absent(),
                Value<int?> netMinor = const Value.absent(),
                Value<int?> netUsdMinor = const Value.absent(),
                required String receivedAt,
                Value<String?> relatedTxnId = const Value.absent(),
                Value<int?> customerId = const Value.absent(),
                Value<int?> rawEmailId = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                paypalTxnId: paypalTxnId,
                type: type,
                eventStatus: eventStatus,
                senderName: senderName,
                senderEmail: senderEmail,
                recipientEmail: recipientEmail,
                subject: subject,
                messageStatus: messageStatus,
                note: note,
                currency: currency,
                grossMinor: grossMinor,
                feeMinor: feeMinor,
                netMinor: netMinor,
                netUsdMinor: netUsdMinor,
                receivedAt: receivedAt,
                relatedTxnId: relatedTxnId,
                customerId: customerId,
                rawEmailId: rawEmailId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, Transaction>(table),
                  $$TransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({customerId = false, rawEmailId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (customerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.customerId,
                        referencedTable: $$TransactionsTableReferences
                            ._customerIdTable(db),
                        referencedColumn: $$TransactionsTableReferences
                            ._customerIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (rawEmailId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.rawEmailId,
                        referencedTable: $$TransactionsTableReferences
                            ._rawEmailIdTable(db),
                        referencedColumn: $$TransactionsTableReferences
                            ._rawEmailIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      Transaction,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (Transaction, $$TransactionsTableReferences),
      Transaction,
      PrefetchHooks Function({bool customerId, bool rawEmailId})
    >;
typedef $$LedgerFilesTableCreateCompanionBuilder =
    LedgerFilesCompanion Function({
      Value<int> id,
      required String title,
      required String uri,
      required String displayPath,
      Value<int?> customerId,
      Value<bool> isDefault,
      Value<String?> lastWrittenAt,
      Value<String?> lastKnownSummary,
    });
typedef $$LedgerFilesTableUpdateCompanionBuilder =
    LedgerFilesCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<String> uri,
      Value<String> displayPath,
      Value<int?> customerId,
      Value<bool> isDefault,
      Value<String?> lastWrittenAt,
      Value<String?> lastKnownSummary,
    });

final class $$LedgerFilesTableReferences
    extends BaseReferences<_$AppDatabase, $LedgerFilesTable, LedgerFile> {
  $$LedgerFilesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CustomersTable _customerIdTable(_$AppDatabase db) =>
      db.customers.createAlias('ledger_files__customer_id__customers__id');

  $$CustomersTableProcessedTableManager? get customerId {
    final $_column = $_itemColumn<int>('customer_id');
    if ($_column == null) return null;
    final manager = $$CustomersTableTableManager(
      $_db,
      $_db.customers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$FileItemsTable, List<FileItem>>
  _fileItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.fileItems,
    aliasName: 'ledger_files__id__file_items__file_id',
  );

  $$FileItemsTableProcessedTableManager get fileItemsRefs {
    final manager = $$FileItemsTableTableManager(
      $_db,
      $_db.fileItems,
    ).filter((f) => f.fileId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_fileItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PaymentsTable, List<Payment>> _paymentsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.payments,
    aliasName: 'ledger_files__id__payments__file_id',
  );

  $$PaymentsTableProcessedTableManager get paymentsRefs {
    final manager = $$PaymentsTableTableManager(
      $_db,
      $_db.payments,
    ).filter((f) => f.fileId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_paymentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LedgerFilesTableFilterComposer
    extends Composer<_$AppDatabase, $LedgerFilesTable> {
  $$LedgerFilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayPath => $composableBuilder(
    column: $table.displayPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastWrittenAt => $composableBuilder(
    column: $table.lastWrittenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastKnownSummary => $composableBuilder(
    column: $table.lastKnownSummary,
    builder: (column) => ColumnFilters(column),
  );

  $$CustomersTableFilterComposer get customerId {
    final $$CustomersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomersTableFilterComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> fileItemsRefs(
    Expression<bool> Function($$FileItemsTableFilterComposer f) f,
  ) {
    final $$FileItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fileItems,
      getReferencedColumn: (t) => t.fileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FileItemsTableFilterComposer(
            $db: $db,
            $table: $db.fileItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> paymentsRefs(
    Expression<bool> Function($$PaymentsTableFilterComposer f) f,
  ) {
    final $$PaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.fileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaymentsTableFilterComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LedgerFilesTableOrderingComposer
    extends Composer<_$AppDatabase, $LedgerFilesTable> {
  $$LedgerFilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayPath => $composableBuilder(
    column: $table.displayPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastWrittenAt => $composableBuilder(
    column: $table.lastWrittenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastKnownSummary => $composableBuilder(
    column: $table.lastKnownSummary,
    builder: (column) => ColumnOrderings(column),
  );

  $$CustomersTableOrderingComposer get customerId {
    final $$CustomersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomersTableOrderingComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LedgerFilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LedgerFilesTable> {
  $$LedgerFilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get displayPath => $composableBuilder(
    column: $table.displayPath,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<String> get lastWrittenAt => $composableBuilder(
    column: $table.lastWrittenAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastKnownSummary => $composableBuilder(
    column: $table.lastKnownSummary,
    builder: (column) => column,
  );

  $$CustomersTableAnnotationComposer get customerId {
    final $$CustomersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomersTableAnnotationComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> fileItemsRefs<T extends Object>(
    Expression<T> Function($$FileItemsTableAnnotationComposer a) f,
  ) {
    final $$FileItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fileItems,
      getReferencedColumn: (t) => t.fileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FileItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.fileItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> paymentsRefs<T extends Object>(
    Expression<T> Function($$PaymentsTableAnnotationComposer a) f,
  ) {
    final $$PaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.fileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LedgerFilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LedgerFilesTable,
          LedgerFile,
          $$LedgerFilesTableFilterComposer,
          $$LedgerFilesTableOrderingComposer,
          $$LedgerFilesTableAnnotationComposer,
          $$LedgerFilesTableCreateCompanionBuilder,
          $$LedgerFilesTableUpdateCompanionBuilder,
          (LedgerFile, $$LedgerFilesTableReferences),
          LedgerFile,
          PrefetchHooks Function({
            bool customerId,
            bool fileItemsRefs,
            bool paymentsRefs,
          })
        > {
  $$LedgerFilesTableTableManager(_$AppDatabase db, $LedgerFilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LedgerFilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LedgerFilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LedgerFilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> uri = const Value.absent(),
                Value<String> displayPath = const Value.absent(),
                Value<int?> customerId = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<String?> lastWrittenAt = const Value.absent(),
                Value<String?> lastKnownSummary = const Value.absent(),
              }) => LedgerFilesCompanion(
                id: id,
                title: title,
                uri: uri,
                displayPath: displayPath,
                customerId: customerId,
                isDefault: isDefault,
                lastWrittenAt: lastWrittenAt,
                lastKnownSummary: lastKnownSummary,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required String uri,
                required String displayPath,
                Value<int?> customerId = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<String?> lastWrittenAt = const Value.absent(),
                Value<String?> lastKnownSummary = const Value.absent(),
              }) => LedgerFilesCompanion.insert(
                id: id,
                title: title,
                uri: uri,
                displayPath: displayPath,
                customerId: customerId,
                isDefault: isDefault,
                lastWrittenAt: lastWrittenAt,
                lastKnownSummary: lastKnownSummary,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LedgerFilesTable, LedgerFile>(table),
                  $$LedgerFilesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                customerId = false,
                fileItemsRefs = false,
                paymentsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (fileItemsRefs) db.fileItems,
                    if (paymentsRefs) db.payments,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (customerId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.customerId,
                            referencedTable: $$LedgerFilesTableReferences
                                ._customerIdTable(db),
                            referencedColumn: $$LedgerFilesTableReferences
                                ._customerIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (fileItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          LedgerFile,
                          $LedgerFilesTable,
                          FileItem,
                          $FileItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LedgerFilesTableReferences
                              ._fileItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LedgerFilesTableReferences(
                                db,
                                table,
                                p0,
                              ).fileItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'file_id',
                          typedResults: items,
                        ),
                      if (paymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          LedgerFile,
                          $LedgerFilesTable,
                          Payment,
                          $PaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LedgerFilesTableReferences
                              ._paymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LedgerFilesTableReferences(
                                db,
                                table,
                                p0,
                              ).paymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'file_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$LedgerFilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LedgerFilesTable,
      LedgerFile,
      $$LedgerFilesTableFilterComposer,
      $$LedgerFilesTableOrderingComposer,
      $$LedgerFilesTableAnnotationComposer,
      $$LedgerFilesTableCreateCompanionBuilder,
      $$LedgerFilesTableUpdateCompanionBuilder,
      (LedgerFile, $$LedgerFilesTableReferences),
      LedgerFile,
      PrefetchHooks Function({
        bool customerId,
        bool fileItemsRefs,
        bool paymentsRefs,
      })
    >;
typedef $$FileItemsTableCreateCompanionBuilder = FileItemsCompanion Function({
  required int fileId,
  required String sheetName,
  required String itemKind,
  required int itemId,
  required int rowNumber,
  required int seqNumber,
  required String sentAt,
  Value<int> rowid,
});
typedef $$FileItemsTableUpdateCompanionBuilder = FileItemsCompanion Function({
  Value<int> fileId,
  Value<String> sheetName,
  Value<String> itemKind,
  Value<int> itemId,
  Value<int> rowNumber,
  Value<int> seqNumber,
  Value<String> sentAt,
  Value<int> rowid,
});

final class $$FileItemsTableReferences
    extends BaseReferences<_$AppDatabase, $FileItemsTable, FileItem> {
  $$FileItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LedgerFilesTable _fileIdTable(_$AppDatabase db) =>
      db.ledgerFiles.createAlias('file_items__file_id__ledger_files__id');

  $$LedgerFilesTableProcessedTableManager get fileId {
    final $_column = $_itemColumn<int>('file_id')!;

    final manager = $$LedgerFilesTableTableManager(
      $_db,
      $_db.ledgerFiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FileItemsTableFilterComposer
    extends Composer<_$AppDatabase, $FileItemsTable> {
  $$FileItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sheetName => $composableBuilder(
    column: $table.sheetName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemKind => $composableBuilder(
    column: $table.itemKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rowNumber => $composableBuilder(
    column: $table.rowNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seqNumber => $composableBuilder(
    column: $table.seqNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnFilters(column),
  );

  $$LedgerFilesTableFilterComposer get fileId {
    final $$LedgerFilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fileId,
      referencedTable: $db.ledgerFiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerFilesTableFilterComposer(
            $db: $db,
            $table: $db.ledgerFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FileItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $FileItemsTable> {
  $$FileItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sheetName => $composableBuilder(
    column: $table.sheetName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemKind => $composableBuilder(
    column: $table.itemKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowNumber => $composableBuilder(
    column: $table.rowNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seqNumber => $composableBuilder(
    column: $table.seqNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$LedgerFilesTableOrderingComposer get fileId {
    final $$LedgerFilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fileId,
      referencedTable: $db.ledgerFiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerFilesTableOrderingComposer(
            $db: $db,
            $table: $db.ledgerFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FileItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FileItemsTable> {
  $$FileItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sheetName =>
      $composableBuilder(column: $table.sheetName, builder: (column) => column);

  GeneratedColumn<String> get itemKind =>
      $composableBuilder(column: $table.itemKind, builder: (column) => column);

  GeneratedColumn<int> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get rowNumber =>
      $composableBuilder(column: $table.rowNumber, builder: (column) => column);

  GeneratedColumn<int> get seqNumber =>
      $composableBuilder(column: $table.seqNumber, builder: (column) => column);

  GeneratedColumn<String> get sentAt =>
      $composableBuilder(column: $table.sentAt, builder: (column) => column);

  $$LedgerFilesTableAnnotationComposer get fileId {
    final $$LedgerFilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fileId,
      referencedTable: $db.ledgerFiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerFilesTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FileItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FileItemsTable,
          FileItem,
          $$FileItemsTableFilterComposer,
          $$FileItemsTableOrderingComposer,
          $$FileItemsTableAnnotationComposer,
          $$FileItemsTableCreateCompanionBuilder,
          $$FileItemsTableUpdateCompanionBuilder,
          (FileItem, $$FileItemsTableReferences),
          FileItem,
          PrefetchHooks Function({bool fileId})
        > {
  $$FileItemsTableTableManager(_$AppDatabase db, $FileItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FileItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FileItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FileItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> fileId = const Value.absent(),
                Value<String> sheetName = const Value.absent(),
                Value<String> itemKind = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<int> rowNumber = const Value.absent(),
                Value<int> seqNumber = const Value.absent(),
                Value<String> sentAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FileItemsCompanion(
                fileId: fileId,
                sheetName: sheetName,
                itemKind: itemKind,
                itemId: itemId,
                rowNumber: rowNumber,
                seqNumber: seqNumber,
                sentAt: sentAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int fileId,
                required String sheetName,
                required String itemKind,
                required int itemId,
                required int rowNumber,
                required int seqNumber,
                required String sentAt,
                Value<int> rowid = const Value.absent(),
              }) => FileItemsCompanion.insert(
                fileId: fileId,
                sheetName: sheetName,
                itemKind: itemKind,
                itemId: itemId,
                rowNumber: rowNumber,
                seqNumber: seqNumber,
                sentAt: sentAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FileItemsTable, FileItem>(table),
                  $$FileItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({fileId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (fileId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.fileId,
                        referencedTable: $$FileItemsTableReferences
                            ._fileIdTable(db),
                        referencedColumn: $$FileItemsTableReferences
                            ._fileIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FileItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FileItemsTable,
      FileItem,
      $$FileItemsTableFilterComposer,
      $$FileItemsTableOrderingComposer,
      $$FileItemsTableAnnotationComposer,
      $$FileItemsTableCreateCompanionBuilder,
      $$FileItemsTableUpdateCompanionBuilder,
      (FileItem, $$FileItemsTableReferences),
      FileItem,
      PrefetchHooks Function({bool fileId})
    >;
typedef $$PaymentsTableCreateCompanionBuilder = PaymentsCompanion Function({
  Value<int> id,
  required int fileId,
  required String sheetName,
  required int amountMinor,
  required String currency,
  required String paidAt,
  Value<String?> method,
  Value<String?> network,
  Value<String?> txId,
  Value<String?> wallet,
  Value<String?> note,
  required String createdAt,
});
typedef $$PaymentsTableUpdateCompanionBuilder = PaymentsCompanion Function({
  Value<int> id,
  Value<int> fileId,
  Value<String> sheetName,
  Value<int> amountMinor,
  Value<String> currency,
  Value<String> paidAt,
  Value<String?> method,
  Value<String?> network,
  Value<String?> txId,
  Value<String?> wallet,
  Value<String?> note,
  Value<String> createdAt,
});

final class $$PaymentsTableReferences
    extends BaseReferences<_$AppDatabase, $PaymentsTable, Payment> {
  $$PaymentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LedgerFilesTable _fileIdTable(_$AppDatabase db) =>
      db.ledgerFiles.createAlias('payments__file_id__ledger_files__id');

  $$LedgerFilesTableProcessedTableManager get fileId {
    final $_column = $_itemColumn<int>('file_id')!;

    final manager = $$LedgerFilesTableTableManager(
      $_db,
      $_db.ledgerFiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PaymentsTableFilterComposer
    extends Composer<_$AppDatabase, $PaymentsTable> {
  $$PaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sheetName => $composableBuilder(
    column: $table.sheetName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get txId => $composableBuilder(
    column: $table.txId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wallet => $composableBuilder(
    column: $table.wallet,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$LedgerFilesTableFilterComposer get fileId {
    final $$LedgerFilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fileId,
      referencedTable: $db.ledgerFiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerFilesTableFilterComposer(
            $db: $db,
            $table: $db.ledgerFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $PaymentsTable> {
  $$PaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sheetName => $composableBuilder(
    column: $table.sheetName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paidAt => $composableBuilder(
    column: $table.paidAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get txId => $composableBuilder(
    column: $table.txId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wallet => $composableBuilder(
    column: $table.wallet,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$LedgerFilesTableOrderingComposer get fileId {
    final $$LedgerFilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fileId,
      referencedTable: $db.ledgerFiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerFilesTableOrderingComposer(
            $db: $db,
            $table: $db.ledgerFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PaymentsTable> {
  $$PaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sheetName =>
      $composableBuilder(column: $table.sheetName, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get paidAt =>
      $composableBuilder(column: $table.paidAt, builder: (column) => column);

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get network =>
      $composableBuilder(column: $table.network, builder: (column) => column);

  GeneratedColumn<String> get txId =>
      $composableBuilder(column: $table.txId, builder: (column) => column);

  GeneratedColumn<String> get wallet =>
      $composableBuilder(column: $table.wallet, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$LedgerFilesTableAnnotationComposer get fileId {
    final $$LedgerFilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fileId,
      referencedTable: $db.ledgerFiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LedgerFilesTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerFiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PaymentsTable,
          Payment,
          $$PaymentsTableFilterComposer,
          $$PaymentsTableOrderingComposer,
          $$PaymentsTableAnnotationComposer,
          $$PaymentsTableCreateCompanionBuilder,
          $$PaymentsTableUpdateCompanionBuilder,
          (Payment, $$PaymentsTableReferences),
          Payment,
          PrefetchHooks Function({bool fileId})
        > {
  $$PaymentsTableTableManager(_$AppDatabase db, $PaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> fileId = const Value.absent(),
                Value<String> sheetName = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String> paidAt = const Value.absent(),
                Value<String?> method = const Value.absent(),
                Value<String?> network = const Value.absent(),
                Value<String?> txId = const Value.absent(),
                Value<String?> wallet = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
              }) => PaymentsCompanion(
                id: id,
                fileId: fileId,
                sheetName: sheetName,
                amountMinor: amountMinor,
                currency: currency,
                paidAt: paidAt,
                method: method,
                network: network,
                txId: txId,
                wallet: wallet,
                note: note,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int fileId,
                required String sheetName,
                required int amountMinor,
                required String currency,
                required String paidAt,
                Value<String?> method = const Value.absent(),
                Value<String?> network = const Value.absent(),
                Value<String?> txId = const Value.absent(),
                Value<String?> wallet = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required String createdAt,
              }) => PaymentsCompanion.insert(
                id: id,
                fileId: fileId,
                sheetName: sheetName,
                amountMinor: amountMinor,
                currency: currency,
                paidAt: paidAt,
                method: method,
                network: network,
                txId: txId,
                wallet: wallet,
                note: note,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PaymentsTable, Payment>(table),
                  $$PaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({fileId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (fileId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.fileId,
                        referencedTable: $$PaymentsTableReferences._fileIdTable(
                          db,
                        ),
                        referencedColumn: $$PaymentsTableReferences
                            ._fileIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PaymentsTable,
      Payment,
      $$PaymentsTableFilterComposer,
      $$PaymentsTableOrderingComposer,
      $$PaymentsTableAnnotationComposer,
      $$PaymentsTableCreateCompanionBuilder,
      $$PaymentsTableUpdateCompanionBuilder,
      (Payment, $$PaymentsTableReferences),
      Payment,
      PrefetchHooks Function({bool fileId})
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          Setting,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (Setting, BaseReferences<_$AppDatabase, $SettingsTable, Setting>),
          Setting,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, Setting>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, Setting>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      Setting,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (Setting, BaseReferences<_$AppDatabase, $SettingsTable, Setting>),
      Setting,
      PrefetchHooks Function()
    >;
typedef $$AuditLogTableCreateCompanionBuilder = AuditLogCompanion Function({
  Value<int> id,
  required String at,
  required String action,
  required String entity,
  Value<int?> entityId,
  Value<String?> details,
});
typedef $$AuditLogTableUpdateCompanionBuilder = AuditLogCompanion Function({
  Value<int> id,
  Value<String> at,
  Value<String> action,
  Value<String> entity,
  Value<int?> entityId,
  Value<String?> details,
});

class $$AuditLogTableFilterComposer
    extends Composer<_$AppDatabase, $AuditLogTable> {
  $$AuditLogTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AuditLogTableOrderingComposer
    extends Composer<_$AppDatabase, $AuditLogTable> {
  $$AuditLogTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AuditLogTableAnnotationComposer
    extends Composer<_$AppDatabase, $AuditLogTable> {
  $$AuditLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<int> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get details =>
      $composableBuilder(column: $table.details, builder: (column) => column);
}

class $$AuditLogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AuditLogTable,
          AuditLogData,
          $$AuditLogTableFilterComposer,
          $$AuditLogTableOrderingComposer,
          $$AuditLogTableAnnotationComposer,
          $$AuditLogTableCreateCompanionBuilder,
          $$AuditLogTableUpdateCompanionBuilder,
          (
            AuditLogData,
            BaseReferences<_$AppDatabase, $AuditLogTable, AuditLogData>,
          ),
          AuditLogData,
          PrefetchHooks Function()
        > {
  $$AuditLogTableTableManager(_$AppDatabase db, $AuditLogTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AuditLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AuditLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AuditLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> at = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String> entity = const Value.absent(),
                Value<int?> entityId = const Value.absent(),
                Value<String?> details = const Value.absent(),
              }) => AuditLogCompanion(
                id: id,
                at: at,
                action: action,
                entity: entity,
                entityId: entityId,
                details: details,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String at,
                required String action,
                required String entity,
                Value<int?> entityId = const Value.absent(),
                Value<String?> details = const Value.absent(),
              }) => AuditLogCompanion.insert(
                id: id,
                at: at,
                action: action,
                entity: entity,
                entityId: entityId,
                details: details,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AuditLogTable, AuditLogData>(table),
                  BaseReferences<_$AppDatabase, $AuditLogTable, AuditLogData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AuditLogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AuditLogTable,
      AuditLogData,
      $$AuditLogTableFilterComposer,
      $$AuditLogTableOrderingComposer,
      $$AuditLogTableAnnotationComposer,
      $$AuditLogTableCreateCompanionBuilder,
      $$AuditLogTableUpdateCompanionBuilder,
      (
        AuditLogData,
        BaseReferences<_$AppDatabase, $AuditLogTable, AuditLogData>,
      ),
      AuditLogData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$MailboxesTableTableManager get mailboxes =>
      $$MailboxesTableTableManager(_db, _db.mailboxes);
  $$RawEmailsTableTableManager get rawEmails =>
      $$RawEmailsTableTableManager(_db, _db.rawEmails);
  $$CustomersTableTableManager get customers =>
      $$CustomersTableTableManager(_db, _db.customers);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$LedgerFilesTableTableManager get ledgerFiles =>
      $$LedgerFilesTableTableManager(_db, _db.ledgerFiles);
  $$FileItemsTableTableManager get fileItems =>
      $$FileItemsTableTableManager(_db, _db.fileItems);
  $$PaymentsTableTableManager get payments =>
      $$PaymentsTableTableManager(_db, _db.payments);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$AuditLogTableTableManager get auditLog =>
      $$AuditLogTableTableManager(_db, _db.auditLog);
}
