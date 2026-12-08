import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';

/// Offers that can be used today, scrolling sideways. Tap one to use it.
class OffersStrip extends StatelessWidget {
  final List<Offer> offers;
  final ValueChanged<Offer> onTap;
  const OffersStrip({super.key, required this.offers, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 176,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: offers.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) => _OfferCard(offer: offers[i], onTap: () => onTap(offers[i])),
      ),
    );
  }
}

/// One offer: name, a short description that can use up to 3 lines, the end date.
class _OfferCard extends StatelessWidget {
  final Offer offer;
  final VoidCallback onTap;
  const _OfferCard({required this.offer, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isTrial = offer.type == OfferType.trialPrice;
    return SizedBox(
      width: 270,
      child: Material(
        color: AppColors.green,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.local_offer, color: AppColors.gold, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(offer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Text(offer.description,
                      maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, height: 1.3)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text('Until ${prettyDay(offer.endDay)}',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.gold, fontSize: 12)),
                    ),
                    Text(isTrial ? 'Start now' : 'Use now',
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                    const Icon(Icons.chevron_right, color: Colors.white, size: 18),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
