import 'package:dio/dio.dart';

import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/contact_model.dart';

class RemoteContactsPage {
  final List<ContactModel> contacts;
  final int total;
  final int skip;
  final int limit;

  const RemoteContactsPage({
    required this.contacts,
    required this.total,
    required this.skip,
    required this.limit,
  });
}

abstract class ContactRemoteDataSource {
  Future<RemoteContactsPage> fetchContacts({
    required int limit,
    required int skip,
  });

  Future<ContactModel> createContact(Map<String, dynamic> payload);

  Future<ContactModel> updateContact(int remoteId, Map<String, dynamic> payload);

  Future<void> deleteContact(int remoteId);
}

class ContactRemoteDataSourceImpl implements ContactRemoteDataSource {
  final DioClient _dioClient;

  ContactRemoteDataSourceImpl(this._dioClient);

  @override
  Future<RemoteContactsPage> fetchContacts({
    required int limit,
    required int skip,
  }) async {
    final response = await _dioClient.get<Map<String, dynamic>>(
      ApiConstants.usersEndpoint,
      queryParameters: {
        'limit': limit,
        'skip': skip,
      },
    );
    final data = response.data ?? <String, dynamic>{};
    final usersJson = (data['users'] as List<dynamic>? ?? []);
    final contacts = usersJson
        .map((e) => ContactModel.fromRemoteJson(e as Map<String, dynamic>))
        .toList();

    return RemoteContactsPage(
      contacts: contacts,
      total: data['total'] as int? ?? contacts.length,
      skip: data['skip'] as int? ?? skip,
      limit: data['limit'] as int? ?? limit,
    );
  }

  @override
  Future<ContactModel> createContact(Map<String, dynamic> payload) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.addUserEndpoint,
      data: payload,
    );
    final data = response.data ?? <String, dynamic>{};
    return ContactModel.fromRemoteJson(data);
  }

  @override
  Future<ContactModel> updateContact(
    int remoteId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _dioClient.put<Map<String, dynamic>>(
        '${ApiConstants.usersEndpoint}/$remoteId',
        data: payload,
      );
      final data = response.data ?? <String, dynamic>{};
      return ContactModel.fromRemoteJson(data);
    } on DioException catch (e) {
      // DummyJSON does not persist created users (e.g. id > 208), so PUT returns 404.
      // Treat 404 on simulated IDs as a successful simulated update.
      if (e.response?.statusCode == 404 && remoteId > 208) {
        return ContactModel.fromRemoteJson({...payload, 'id': remoteId});
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteContact(int remoteId) async {
    try {
      await _dioClient.delete<Map<String, dynamic>>(
        '${ApiConstants.usersEndpoint}/$remoteId',
      );
    } on DioException catch (e) {
      // DummyJSON does not persist created users (e.g. id > 208), so DELETE returns 404.
      if (e.response?.statusCode == 404 && remoteId > 208) {
        return;
      }
      rethrow;
    }
  }
}
