import 'package:equatable/equatable.dart';

enum SyncOperationType {
  create,
  update,
  delete,
}

enum SyncQueueStatus {
  pending,
  failed,
}

class SyncOperation extends Equatable {
  final int? id;
  final String contactLocalId;
  final int? contactRemoteId;
  final SyncOperationType operationType;
  final Map<String, dynamic>? payload;
  final SyncQueueStatus status;
  final int retryCount;
  final int nextRetryAt;
  final String? lastError;
  final int createdAt;

  const SyncOperation({
    this.id,
    required this.contactLocalId,
    this.contactRemoteId,
    required this.operationType,
    this.payload,
    this.status = SyncQueueStatus.pending,
    this.retryCount = 0,
    this.nextRetryAt = 0,
    this.lastError,
    required this.createdAt,
  });

  SyncOperation copyWith({
    int? id,
    String? contactLocalId,
    int? contactRemoteId,
    SyncOperationType? operationType,
    Map<String, dynamic>? payload,
    SyncQueueStatus? status,
    int? retryCount,
    int? nextRetryAt,
    String? lastError,
    int? createdAt,
  }) {
    return SyncOperation(
      id: id ?? this.id,
      contactLocalId: contactLocalId ?? this.contactLocalId,
      contactRemoteId: contactRemoteId ?? this.contactRemoteId,
      operationType: operationType ?? this.operationType,
      payload: payload ?? this.payload,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        contactLocalId,
        contactRemoteId,
        operationType,
        payload,
        status,
        retryCount,
        nextRetryAt,
        lastError,
        createdAt,
      ];
}
