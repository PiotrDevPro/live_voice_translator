/// Available subscription plans
enum SubscriptionPlan {
  weekly(days: 7, price: '\$4.99'),
  monthly(days: 30, price: '\$9.99'),
  yearly(days: 365, price: '\$49.99');

  final int days;
  final String price;

  const SubscriptionPlan({required this.days, required this.price});

  String get title {
    switch (this) {
      case SubscriptionPlan.weekly:
        return 'Weekly';
      case SubscriptionPlan.monthly:
        return 'Monthly';
      case SubscriptionPlan.yearly:
        return 'Yearly';
    }
  }

  String get subtitle {
    switch (this) {
      case SubscriptionPlan.weekly:
        return 'Try for a week';
      case SubscriptionPlan.monthly:
        return 'Best for regular use';
      case SubscriptionPlan.yearly:
        return 'Best value';
    }
  }

  double get pricePerDay {
    switch (this) {
      case SubscriptionPlan.weekly:
        return 4.99 / 7;
      case SubscriptionPlan.monthly:
        return 9.99 / 30;
      case SubscriptionPlan.yearly:
        return 49.99 / 365;
    }
  }

  String get priceFormatted {
    switch (this) {
      case SubscriptionPlan.weekly:
        return '\$4.99';
      case SubscriptionPlan.monthly:
        return '\$9.99';
      case SubscriptionPlan.yearly:
        return '\$49.99';
    }
  }
}