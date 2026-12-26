abstract final class AppRoutes {
  static const login = '/login';
  static const signUp = '/sign-up';
  static const home = '/';
  static const settings = '/settings';
  static const subscriptions = '/subscriptions';
  static const newSubscription = '/subscriptions/new';
  static const archivedSubscriptions = '/subscriptions/archived';
  static const calendar = '/calendar';

  static String subscription(String id) => '/subscriptions/$id';
  static String editSubscription(String id) => '/subscriptions/$id/edit';
}
