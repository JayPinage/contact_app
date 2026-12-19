import '../../domain/entities/contact.dart';

class ContactModel extends Contact {
  const ContactModel({
    required super.localId,
    super.remoteId,
    required super.firstName,
    required super.lastName,
    required super.email,
    required super.phone,
    super.image,
    super.company,
    super.jobTitle,
    super.address,
    super.syncStatus,
    super.isDeleted,
    required super.updatedAt,
  });

  factory ContactModel.fromEntity(Contact contact) {
    return ContactModel(
      localId: contact.localId,
      remoteId: contact.remoteId,
      firstName: contact.firstName,
      lastName: contact.lastName,
      email: contact.email,
      phone: contact.phone,
      image: contact.image,
      company: contact.company,
      jobTitle: contact.jobTitle,
      address: contact.address,
      syncStatus: contact.syncStatus,
      isDeleted: contact.isDeleted,
      updatedAt: contact.updatedAt,
    );
  }

  factory ContactModel.fromRemoteJson(Map<String, dynamic> json) {
    final remoteId = json['id'] as int?;
    final companyMap = json['company'] as Map<String, dynamic>?;
    final addressMap = json['address'] as Map<String, dynamic>?;

    String? formattedAddress;
    if (addressMap != null) {
      final parts = [
        addressMap['address']?.toString(),
        addressMap['city']?.toString(),
        addressMap['state']?.toString(),
      ].where((part) => part != null && part.isNotEmpty).toList();
      if (parts.isNotEmpty) {
        formattedAddress = parts.join(', ');
      }
    } else if (json['address'] is String) {
      formattedAddress = json['address'] as String?;
    }

    return ContactModel(
      localId: 'remote_${remoteId ?? DateTime.now().microsecondsSinceEpoch}',
      remoteId: remoteId,
      firstName: (json['firstName'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      image: json['image']?.toString(),
      company: companyMap?['name']?.toString() ??
          (json['company'] is String ? json['company'] as String : null),
      jobTitle: companyMap?['title']?.toString() ?? json['jobTitle']?.toString(),
      address: formattedAddress,
      syncStatus: SyncStatus.synced,
      isDeleted: false,
      updatedAt: DateTime.now(),
    );
  }

  factory ContactModel.fromDbMap(Map<String, dynamic> map) {
    return ContactModel(
      localId: map['local_id'] as String,
      remoteId: map['remote_id'] as int?,
      firstName: map['first_name'] as String,
      lastName: map['last_name'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String,
      image: map['image'] as String?,
      company: map['company'] as String?,
      jobTitle: map['job_title'] as String?,
      address: map['address'] as String?,
      syncStatus: _syncStatusFromString(map['sync_status'] as String?),
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'local_id': localId,
      'remote_id': remoteId,
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'image': image,
      'company': company,
      'job_title': jobTitle,
      'address': address,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted ? 1 : 0,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  Map<String, dynamic> toRemoteJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phone': phone,
      if (company != null && company!.isNotEmpty)
        'company': {
          'name': company,
          if (jobTitle != null && jobTitle!.isNotEmpty) 'title': jobTitle,
        },
      if (address != null && address!.isNotEmpty)
        'address': {
          'address': address,
        },
    };
  }

  static SyncStatus _syncStatusFromString(String? value) {
    return SyncStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => SyncStatus.synced,
    );
  }
}
