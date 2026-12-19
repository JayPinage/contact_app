import 'package:equatable/equatable.dart';

enum SyncStatus {
  synced,
  pending,
  failed,
}

class Contact extends Equatable {
  final String localId;
  final int? remoteId;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String? image;
  final String? company;
  final String? jobTitle;
  final String? address;
  final SyncStatus syncStatus;
  final bool isDeleted;
  final DateTime updatedAt;

  const Contact({
    required this.localId,
    this.remoteId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.image,
    this.company,
    this.jobTitle,
    this.address,
    this.syncStatus = SyncStatus.synced,
    this.isDeleted = false,
    required this.updatedAt,
  });

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final first = firstName.isNotEmpty ? firstName[0].toUpperCase() : '';
    final last = lastName.isNotEmpty ? lastName[0].toUpperCase() : '';
    final combined = '$first$last';
    return combined.isEmpty ? '?' : combined;
  }

  Contact copyWith({
    String? localId,
    int? remoteId,
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? image,
    String? company,
    String? jobTitle,
    String? address,
    SyncStatus? syncStatus,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return Contact(
      localId: localId ?? this.localId,
      remoteId: remoteId ?? this.remoteId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      image: image ?? this.image,
      company: company ?? this.company,
      jobTitle: jobTitle ?? this.jobTitle,
      address: address ?? this.address,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        localId,
        remoteId,
        firstName,
        lastName,
        email,
        phone,
        image,
        company,
        jobTitle,
        address,
        syncStatus,
        isDeleted,
        updatedAt,
      ];
}
