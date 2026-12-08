import '../../../models/subscription.dart';

/// Subscriptions that have not ended yet. A cancelled one stays in the list
/// until its last locked delivery has been made, then it disappears.
List<Subscription> liveSubs(List<Subscription> subs, String today) =>
    [for (final s in subs) if (s.active && !s.endedBefore(today)) s];

/// Live subscriptions that were not cancelled (a plan with a set end still
/// counts). Used for the cost per day.
List<Subscription> ongoingSubs(List<Subscription> subs, String today) =>
    [for (final s in liveSubs(subs, today)) if (!s.cancelled) s];
