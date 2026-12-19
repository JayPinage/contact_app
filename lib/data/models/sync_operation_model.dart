import 'dart:convert';

import '../../domain/entities/sync_operation.dart';

class SyncOperationModel extends SyncOperation {
  const SyncOperationModel({
    super.id,
    required super.contactLocalId,
    super.contactRemoteId,
    required super.operationType,
    super.payload,
    super.status,
    super.retryCount,
    super.nextRetryAt,
    super.lastError,
    required super.createdAt,
  });

  factory SyncOperationModel.fromEntity(SyncOperation op) {
    return SyncOperationModel(
      id: op.id,
      contactLocalId: op.contactLocalId,
      contactRemoteId: op.contactRemoteId,
      operationType: op.operationType,
      payload: op.payload,
      status: op.status,
      retryCount: op.retryCount,
      nextRetryAt: op.nextRetryAt,
      lastError: op.lastError,
      createdAt: op.createdAt,
    );
  }

  factory SyncOperationModel.fromDbMap(Map<String, dynamic> map) {
    final payloadStr = map['payload'] as String?;
    return SyncOperationModel(
      id: map['id'] as int?,
      contactLocalId: map['contact_local_id'] as String,
      contactRemoteId: map['contact_remote_id'] as int?,
      operationType: SyncOperationType.values.firstWhere(
        (e) => e.name == map['operation_type'],
        orElse: () => SyncOperationType.update,
      ),
      payload: payloadStr != null && payloadStr.isNotEmpty
          ? jsonDecode(payloadStr) as Map<String, dynamic>
          : null,
      status: SyncQueueStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => SyncQueueStatus.pending,
      ),
      retryCount: map['retry_count'] as int? ?? 0,
      nextRetryAt: map['next_retry_at'] as int? ?? 0,
      lastError: map['last_error'] as String?,
      createdAt: map['created_at'] as int,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      if (id != null) 'id': id,
      'contact_local_id': contactLocalId,
      'contact_remote_id': contactRemoteId,
      'operation_type': operationType.name,
      'payload': payload != null ? jsonEncode(payload) : null,
      'status': status.name,
      'retry_count': retryCount,
      'next_retry_at': nextRetryAt,
      'last_error': lastError,
      'created_at': createdAt,
    };
  }
}
