class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://dummyjson.com';
  static const String usersEndpoint = '/users';
  static const String searchUsersEndpoint = '/users/search';
  static const String addUserEndpoint = '/users/add';

  static const int defaultPageSize = 20;
  static const Duration searchDebounceDuration = Duration(milliseconds: 350);
  static const int maxSyncRetries = 5;

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
