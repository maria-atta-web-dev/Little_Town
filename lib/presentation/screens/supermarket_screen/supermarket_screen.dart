import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';

/// Supermarket shelf categories.
enum SupermarketAisle { feedAndSupplies, seeds, ingredients, toolsAndLand }

/// Functional Supermarket screen with product aisles, a shopping basket,
/// farm expansion & tool upgrades, and safe checkout validation.
class SupermarketScreen extends StatefulWidget {
  const SupermarketScreen({
    super.key,
    required this.inventory,
    required this.itemRegistry,
    required this.economy,
    required this.unlockedPlotTier,
    required this.hoeTier,
    required this.wateringTier,
    required this.onExpandFarmLand,
    required this.onUpgradeHoe,
    required this.onUpgradeWateringCan,
    required this.onPurchased,
    required this.onClose,
    this.canClaimSeedRelief = false,
    this.onClaimSeedRelief,
    this.initialAisle = SupermarketAisle.feedAndSupplies,
  });

  final InventoryFeature inventory;
  final ItemRegistry itemRegistry;
  final EconomyFeature economy;
  final int unlockedPlotTier;
  final int hoeTier;
  final int wateringTier;
  final ({bool success, String message}) Function() onExpandFarmLand;
  final ({bool success, String message}) Function() onUpgradeHoe;
  final ({bool success, String message}) Function() onUpgradeWateringCan;
  final void Function(String itemId, int quantity) onPurchased;
  final VoidCallback onClose;
  final bool canClaimSeedRelief;
  final ({bool success, String message}) Function()? onClaimSeedRelief;
  final SupermarketAisle initialAisle;

  @override
  State<SupermarketScreen> createState() => _SupermarketScreenState();
}

class _SupermarketScreenState extends State<SupermarketScreen> {
  late SupermarketAisle _aisle;
  final Map<String, int> _basket = <String, int>{};
  bool _checkingOut = false;
  bool _reliefClaimedLocally = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _aisle = widget.initialAisle;
  }

  static const List<String> _purchasableToolIds = <String>[
    'tool_hoe',
    'tool_watering_can',
    'tool_hoe_upgraded',
    'tool_watering_can_upgraded',
    'fishing_lure',
    'craft_seed_bag',
  ];

  static const Map<SupermarketAisle, List<String>> _aisleItems = {
    SupermarketAisle.feedAndSupplies: [
      'animal_feed',
      'feed_poultry',
      'feed_cattle',
      'feed_hay',
      'feed_goat',
      'feed_duck',
      'feed_rabbit',
      'fishing_bait',
      'fishing_lure',
      'craft_seed_bag',
      'household_soap',
      'household_candle',
    ],
    SupermarketAisle.seeds: [
      'seed_turnip',
      'seed_carrot',
      'seed_tomato',
      'seed_potato',
      'seed_strawberry',
      'sapling_apple',
      'sapling_cherry',
      'sapling_orange',
      'sapling_peach',
      'sapling_mango',
    ],
    SupermarketAisle.ingredients: [
      'wheat',
      'cooking_flour',
      'cooking_sugar',
      'cooking_butter',
      'clay',
    ],
  };

  int get _basketCount => _basket.values.fold<int>(0, (s, q) => s + q);

  int get _basketTotal {
    var total = 0;
    for (final entry in _basket.entries) {
      final item = widget.itemRegistry.itemById(entry.key);
      total += (item?.buyValue ?? 0) * entry.value;
    }
    return total;
  }

  void _addToBasket(String itemId) {
    setState(() {
      _basket[itemId] = (_basket[itemId] ?? 0) + 1;
      _feedback = null;
    });
  }

  void _updateBasketQty(String itemId, int delta) {
    setState(() {
      final next = (_basket[itemId] ?? 0) + delta;
      if (next <= 0) {
        _basket.remove(itemId);
      } else {
        _basket[itemId] = next;
      }
      _feedback = null;
    });
  }

  void _checkout() {
    if (_checkingOut || _basket.isEmpty) return;
    _checkingOut = true;
    try {
      final total = _basketTotal;
      if (!widget.economy.canAfford(total)) {
        setState(() {
          _feedback = 'Not enough coins! Need $total coins.';
        });
        return;
      }

      var newSlotsNeeded = 0;
      for (final entry in _basket.entries) {
        if (entry.value <= 0) {
          setState(() => _feedback = 'Select a valid positive quantity.');
          return;
        }
        final item = widget.itemRegistry.itemById(entry.key);
        if (item == null || !item.isBuyable) {
          setState(() => _feedback = 'Item unavailable.');
          return;
        }
        final owned = widget.inventory.quantityOf(entry.key);
        if (owned == 0) {
          newSlotsNeeded++;
        }
        if (owned + entry.value > item.stackLimit) {
          setState(() => _feedback = '${item.name} exceeds bag stack limit.');
          return;
        }
      }
      if (newSlotsNeeded > widget.inventory.freeSlotCount) {
        setState(() => _feedback = 'Not enough space in your Bag!');
        return;
      }

      final pay = widget.economy.removeCoins(total);
      if (pay.result != EconomyResult.success) {
        setState(() => _feedback = 'Payment failed.');
        return;
      }

      final purchased = Map<String, int>.from(_basket);
      for (final entry in purchased.entries) {
        final def = widget.itemRegistry.itemById(entry.key);
        widget.inventory.add(entry.key, entry.value, def);
        widget.onPurchased(entry.key, entry.value);
      }
      setState(() {
        _basket.clear();
        _feedback = 'Checked out! Items added to your Bag.';
      });
    } finally {
      _checkingOut = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Town Supermarket'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: AppTheme.cozyCard(radius: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on,
                  color: CozyPalette.honeyGold,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  '${widget.economy.coins}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: CozyPalette.inkDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                children: [
                  _aisleChip(SupermarketAisle.feedAndSupplies, 'Feed & Gear'),
                  _aisleChip(SupermarketAisle.seeds, 'Seeds & Trees'),
                  _aisleChip(SupermarketAisle.ingredients, 'Kitchen'),
                  _aisleChip(SupermarketAisle.toolsAndLand, 'Tools & Land'),
                ],
              ),
            ),
            if (_feedback != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: AppTheme.cozyCard(radius: 10),
                  child: Text(
                    _feedback!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _aisle == SupermarketAisle.toolsAndLand
                  ? _buildUpgradesList()
                  : _buildShelfList(),
            ),
            if (_basket.isNotEmpty) _buildBasketFooter(),
          ],
        ),
      ),
    );
  }

  Widget _aisleChip(SupermarketAisle aisle, String label) {
    final selected = _aisle == aisle;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _aisle = aisle),
      ),
    );
  }

  bool get _hasAnySeedsInInventory {
    for (final id in const [
      'seed_turnip',
      'seed_carrot',
      'seed_tomato',
      'seed_potato',
      'seed_strawberry',
    ]) {
      if (widget.inventory.quantityOf(id) > 0) return true;
    }
    return false;
  }

  Widget _buildShelfList() {
    final ids = _aisleItems[_aisle] ?? const <String>[];
    final showSeedHelp =
        _aisle == SupermarketAisle.seeds && !_hasAnySeedsInInventory;
    final showReliefButton =
        showSeedHelp &&
        widget.canClaimSeedRelief &&
        !_reliefClaimedLocally &&
        widget.onClaimSeedRelief != null;
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: ids.length + (showSeedHelp ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (showSeedHelp && index == 0) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: AppTheme.cozyCard(selected: true, radius: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Need Seeds to Plant?',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.forestGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  showReliefButton
                      ? 'Out of seeds and low on coins? Claim a one-time Town Farm Relief pack (3 Turnip Seeds) to restart your farm.'
                      : 'You currently have no crop seeds in your Bag. Buy Turnip Seeds (5c) or other seeds below to keep farming!',
                  style: const TextStyle(
                    fontSize: 12,
                    color: CozyPalette.inkMuted,
                  ),
                ),
                if (showReliefButton) ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      final res = widget.onClaimSeedRelief!();
                      setState(() {
                        if (res.success) {
                          _reliefClaimedLocally = true;
                        }
                        _feedback = res.message;
                      });
                    },
                    icon: const Icon(Icons.spa_outlined, size: 18),
                    label: const Text('Claim Starter Relief (3 Turnip Seeds)'),
                  ),
                ],
              ],
            ),
          );
        }
        final itemIndex = showSeedHelp ? index - 1 : index;
        final item = widget.itemRegistry.itemById(ids[itemIndex]);
        if (item == null) return const SizedBox.shrink();
        return _buildShelfItemCard(item);
      },
    );
  }

  Widget _buildShelfItemCard(Item item) {
    final inBasket = _basket[item.id] ?? 0;
    final owned = widget.inventory.quantityOf(item.id);
    final price = item.buyValue ?? 0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.cozyCard(radius: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: item.iconColor,
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.inkDark,
                  ),
                ),
                Text(
                  '${item.description} (Owned: $owned)',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: CozyPalette.inkMuted,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$price coins',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.honeyGold,
                  ),
                ),
              ],
            ),
          ),
          if (inBasket == 0)
            ElevatedButton(
              onPressed: () => _addToBasket(item.id),
              child: const Text('Add'),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  onPressed: () => _updateBasketQty(item.id, -1),
                ),
                Text(
                  '$inBasket',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                  onPressed: () => _updateBasketQty(item.id, 1),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildUpgradesList() {
    final landCost = widget.unlockedPlotTier == 1 ? 150 : 300;
    final hoeCost = widget.hoeTier == 1 ? 100 : 220;
    final waterCost = widget.wateringTier == 1 ? 100 : 220;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Farm Upgrades & Expansion',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: CozyPalette.inkDark,
            ),
          ),
        ),
        _upgradeCard(
          title: 'Expand Farmland (Tier ${widget.unlockedPlotTier}/3)',
          subtitle: widget.unlockedPlotTier >= 3
              ? 'All 36 farm plots are unlocked!'
              : 'Unlock 6 additional fertile plots on the South Meadow.',
          cost: widget.unlockedPlotTier >= 3 ? null : landCost,
          onPressed: () {
            final res = widget.onExpandFarmLand();
            setState(() => _feedback = res.message);
          },
        ),
        const SizedBox(height: 10),
        _upgradeCard(
          title: 'Upgrade Hoe (Tier ${widget.hoeTier}/3)',
          subtitle: widget.hoeTier >= 3
              ? 'Maximum tier! Tills up to 5 plots at once.'
              : 'Till multiple adjacent soil plots in a single swing.',
          cost: widget.hoeTier >= 3 ? null : hoeCost,
          onPressed: () {
            final res = widget.onUpgradeHoe();
            setState(() => _feedback = res.message);
          },
        ),
        const SizedBox(height: 10),
        _upgradeCard(
          title: 'Upgrade Watering Can (Tier ${widget.wateringTier}/3)',
          subtitle: widget.wateringTier >= 3
              ? 'Maximum tier! Waters wide crop clusters.'
              : 'Water adjacent planted crops in one pour.',
          cost: widget.wateringTier >= 3 ? null : waterCost,
          onPressed: () {
            final res = widget.onUpgradeWateringCan();
            setState(() => _feedback = res.message);
          },
        ),
        const SizedBox(height: 16),
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Tools & Farming Supplies',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: CozyPalette.inkDark,
            ),
          ),
        ),
        for (final toolId in _purchasableToolIds)
          if (widget.itemRegistry.itemById(toolId) case final toolItem?) ...[
            _buildShelfItemCard(toolItem),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Widget _upgradeCard({
    required String title,
    required String subtitle,
    required int? cost,
    required VoidCallback onPressed,
  }) {
    final canAfford = cost != null && widget.economy.canAfford(cost);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.cozyCard(radius: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.inkDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: CozyPalette.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (cost == null)
            const Chip(label: Text('Max'))
          else
            ElevatedButton(
              onPressed: canAfford ? onPressed : null,
              child: Text('$cost c'),
            ),
        ],
      ),
    );
  }

  Widget _buildBasketFooter() {
    final total = _basketTotal;
    final affordable = widget.economy.canAfford(total);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        color: CozyPalette.cardCream,
        border: Border(top: BorderSide(color: CozyPalette.sandBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Basket: $_basketCount item(s)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.inkDark,
                  ),
                ),
                Text(
                  'Total: $total coins',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: affordable
                        ? CozyPalette.forestGreen
                        : CozyPalette.terracotta,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _basket.clear()),
            child: const Text('Clear'),
          ),
          const SizedBox(width: 6),
          ElevatedButton.icon(
            onPressed: affordable ? _checkout : null,
            icon: const Icon(Icons.shopping_cart_checkout, size: 18),
            label: const Text('Checkout'),
          ),
        ],
      ),
    );
  }
}
