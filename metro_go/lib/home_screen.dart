import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MetroUser {
  final String id;
  final String fullName;

  const MetroUser({
    required this.id,
    required this.fullName,
  });

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Usuario';
    return trimmed.split(' ').first;
  }
}

class MetroTrip {
  final DateTime tapInTime;
  final String entryStation;
  final String entryLine;
  final String exitStation;
  final String exitLine;
  final double fareDop;

  const MetroTrip({
    required this.tapInTime,
    required this.entryStation,
    required this.entryLine,
    required this.exitStation,
    required this.exitLine,
    required this.fareDop,
  });

  String get day => tapInTime.day.toString().padLeft(2, '0');

  String get month {
    const months = [
      'ENE',
      'FEB',
      'MAR',
      'ABR',
      'MAY',
      'JUN',
      'JUL',
      'AGO',
      'SEP',
      'OCT',
      'NOV',
      'DIC',
    ];
    return months[tapInTime.month - 1];
  }

  String get formattedTime {
    final hour12 = tapInTime.hour % 12 == 0 ? 12 : tapInTime.hour % 12;
    final minute = tapInTime.minute.toString().padLeft(2, '0');
    final period = tapInTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }
}

class MetroCardData {
  final String uid;
  final String label;
  final double balanceDop;
  final List<MetroTrip> trips;
  final bool isFrozen;

  const MetroCardData({
    required this.uid,
    required this.label,
    required this.balanceDop,
    required this.trips,
    this.isFrozen = false,
  });

  int get equivalentTrips => (balanceDop / 20).floor();

  MetroCardData copyWith({
    String? uid,
    String? label,
    double? balanceDop,
    List<MetroTrip>? trips,
    bool? isFrozen,
  }) {
    return MetroCardData(
      uid: uid ?? this.uid,
      label: label ?? this.label,
      balanceDop: balanceDop ?? this.balanceDop,
      trips: trips ?? this.trips,
      isFrozen: isFrozen ?? this.isFrozen,
    );
  }
}

class _TransferResult {
  final String targetUid;
  final double amountDop;

  const _TransferResult({
    required this.targetUid,
    required this.amountDop,
  });
}

class _NearbyPlace {
  final String name;
  final String category;
  final String distance;

  const _NearbyPlace({
    required this.name,
    required this.category,
    required this.distance,
  });
}

class _MetroStationNode {
  final String name;
  final String line;
  final String sector;
  final bool isTransfer;
  final String? transferLabel;
  final List<_NearbyPlace> nearbyPlaces;

  const _MetroStationNode({
    required this.name,
    required this.line,
    required this.sector,
    this.isTransfer = false,
    this.transferLabel,
    this.nearbyPlaces = const [],
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late PageController _cardController;
  int _activeCardIndex = 0;
  int _selectedTabIndex = 0;
  bool _hideBalances = false;

  static const String _cardAsset = 'assets/images/metro_card.jpg';
  static const Color _bg = Color(0xFFF8F9FA);
  static const Color _surface = Color(0xFFFFFFFF);
  static const Color _surfaceMuted = Color(0xFFF3F4F6);
  static const Color _border = Color(0xFFEAECEF);
  static const Color _ink = Color(0xFF09090B);
  static const Color _muted = Color(0xFF71717A);
  static const Color _subtle = Color(0xFFA1A1AA);
  static const Color _metroGreen = Color(0xFF15803D);
  static const Color _metroBlue = Color(0xFF1E3272);
  static const Color _metroRed = Color(0xFFDC2626);
  static const Color _softRed = Color(0xFFFEF2F2);

  final MetroUser _currentUser = const MetroUser(
    id: '402-0000000-0',
    fullName: 'Ian Mármol',
  );

  final List<MetroCardData> _cards = [
    MetroCardData(
      uid: 'A7:49:7D:D2',
      label: 'Tarjeta Principal',
      balanceDop: 100,
      trips: const [],
    ),
    MetroCardData(
      uid: 'B3:12:9F:04',
      label: 'Tarjeta Universidad',
      balanceDop: 40,
      trips: const [],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _cardController = PageController(
      viewportFraction: _cards.length > 1 ? 0.90 : 1.0,
    );
  }

  @override
  void dispose() {
    _cardController.dispose();
    super.dispose();
  }

  void _rebuildPageController({required int targetPage}) {
    _cardController.dispose();
    _cardController = PageController(
      initialPage: targetPage,
      viewportFraction: _cards.length > 1 ? 0.90 : 1.0,
    );
  }

  double get _totalUserBalance =>
      _cards.fold<double>(0, (sum, card) => sum + card.balanceDop);

  void _showFeedback(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? _metroRed : _ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _openNfcPass(MetroCardData card) async {
    final MetroTrip? newTrip = await Navigator.push<MetroTrip>(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) => NfcPassScreen(card: card),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );

    if (newTrip == null) return;

    setState(() {
      final index = _cards.indexWhere((c) => c.uid == card.uid);
      if (index != -1) {
        final target = _cards[index];
        final updatedBalance =
            math.max(0.0, target.balanceDop - newTrip.fareDop);
        _cards[index] = target.copyWith(balanceDop: updatedBalance);
      }
    });
    _showFeedback(
      'Pase registrado · -RD\$${newTrip.fareDop.toStringAsFixed(0)}',
    );
  }

  Future<void> _confirmToggleFreeze() async {
    if (_cards.isEmpty) return;
    final current = _cards[_activeCardIndex];
    final willFreeze = !current.isFrozen;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DecisionDialog(
        icon: willFreeze ? Icons.ac_unit_rounded : Icons.lock_open_rounded,
        iconBg: willFreeze ? _softRed : _surfaceMuted,
        iconColor: willFreeze ? _metroRed : _ink,
        title: willFreeze
            ? '¿Bloquear esta tarjeta?'
            : '¿Reactivar esta tarjeta?',
        message: willFreeze
            ? 'No podrá usarse en el torniquete ni recibir recargas. Podrás transferir su saldo a otra tarjeta cuando quieras.'
            : 'Volverás a poder usar "${current.label}" para pasar por el torniquete y recargar saldo.',
        cancelText: 'Cancelar',
        confirmText: willFreeze ? 'Bloquear' : 'Activar',
        isDestructiveConfirm: willFreeze,
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _cards[_activeCardIndex] = current.copyWith(isFrozen: willFreeze);
    });
    _showFeedback(
      willFreeze ? '${current.label} bloqueada' : '${current.label} activada',
      isError: willFreeze,
    );
  }

  Future<void> _confirmDeleteActiveCard() async {
    if (_cards.isEmpty) return;
    final current = _cards[_activeCardIndex];
    final hasRemainingBalance = current.balanceDop > 0;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DecisionDialog(
        icon: Icons.delete_outline_rounded,
        iconBg: _softRed,
        iconColor: _metroRed,
        title: '¿Eliminar "${current.label}"?',
        message: hasRemainingBalance
            ? 'Aún tienes RD\$${current.balanceDop.toStringAsFixed(2)} en esta tarjeta. Te recomendamos transferir tu saldo antes de eliminarla.'
            : 'Esta tarjeta desaparecerá de MetroSD de forma permanente.',
        cancelText: 'Conservar',
        confirmText: 'Eliminar',
        isDestructiveConfirm: true,
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _cards.removeAt(_activeCardIndex);
      if (_cards.isEmpty) {
        _activeCardIndex = 0;
        _rebuildPageController(targetPage: 0);
      } else {
        final nextIndex = math.min(_activeCardIndex, _cards.length - 1);
        _activeCardIndex = nextIndex;
        _rebuildPageController(targetPage: nextIndex);
      }
    });

    _showFeedback('${current.label} eliminada', isError: true);
  }

  Future<void> _showRechargeSheet() async {
    if (_cards.isEmpty) {
      _openAddCardNfc();
      return;
    }

    final activeCard = _cards[_activeCardIndex];
    if (activeCard.isFrozen) return;

    final double? addedAmount = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RechargeBottomSheet(card: activeCard),
    );

    if (addedAmount == null || addedAmount <= 0) return;

    setState(() {
      final current = _cards[_activeCardIndex];
      _cards[_activeCardIndex] = current.copyWith(
        balanceDop: current.balanceDop + addedAmount,
      );
    });
    _showFeedback(
      'Recarga exitosa · +RD\$${addedAmount.toStringAsFixed(0)}',
    );
  }

  Future<void> _showTransferSheet() async {
    if (_cards.isEmpty) return;

    final sourceCard = _cards[_activeCardIndex];
    final destinationCards = _cards
        .where((card) => card.uid != sourceCard.uid && !card.isFrozen)
        .toList();

    if (sourceCard.balanceDop <= 0) {
      _showFeedback(
        'Sin saldo disponible para transferir',
        isError: true,
      );
      return;
    }

    if (destinationCards.isEmpty) {
      _showFeedback(
        'Necesitas otra tarjeta activa para transferir',
        isError: true,
      );
      return;
    }

    final _TransferResult? result = await showModalBottomSheet<_TransferResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TransferBottomSheet(
        sourceCard: sourceCard,
        destinationCards: destinationCards,
      ),
    );

    if (result == null || result.amountDop <= 0) return;

    setState(() {
      final sourceIndex = _cards.indexWhere((c) => c.uid == sourceCard.uid);
      final targetIndex =
          _cards.indexWhere((c) => c.uid == result.targetUid);

      if (sourceIndex != -1 && targetIndex != -1) {
        final origin = _cards[sourceIndex];
        final target = _cards[targetIndex];
        final transferAmount = math.min(result.amountDop, origin.balanceDop);

        _cards[sourceIndex] = origin.copyWith(
          balanceDop: origin.balanceDop - transferAmount,
        );
        _cards[targetIndex] = target.copyWith(
          balanceDop: target.balanceDop + transferAmount,
        );
      }
    });

    final targetCard = _cards.firstWhere((c) => c.uid == result.targetUid);
    _showFeedback(
      'Transferiste RD\$${result.amountDop.toStringAsFixed(0)} a ${targetCard.label}',
    );
  }

  Future<void> _openAddCardNfc() async {
    final existingUids = _cards.map((c) => c.uid).toSet();
    final MetroCardData? createdCard = await Navigator.push<MetroCardData>(
      context,
      MaterialPageRoute(
        builder: (_) => AddCardNfcScreen(existingUids: existingUids),
      ),
    );

    if (createdCard == null) return;

    final previousLength = _cards.length;
    final newIndex = _cards.length;

    setState(() {
      _cards.add(createdCard);
      if (previousLength <= 1) {
        _activeCardIndex = newIndex;
        _rebuildPageController(targetPage: newIndex);
      }
    });

    if (previousLength > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_cardController.hasClients) {
          _cardController.animateToPage(
            newIndex,
            duration: const Duration(milliseconds: 340),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }

    _showFeedback('${createdCard.label} vinculada por NFC');
  }

  Widget _buildHomeTab() {
    final hasCards = _cards.isNotEmpty;
    final activeCard = hasCards ? _cards[_activeCardIndex] : null;
    final canScrollCards = _cards.length > 1;
    final hasOtherActiveCards = hasCards &&
        _cards.any((c) => c.uid != activeCard!.uid && !c.isFrozen);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 16, 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Bienvenido de vuelta',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: _openAddCardNfc,
                      icon: const Icon(
                        Icons.add_rounded,
                        color: _ink,
                        size: 24,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    IconButton(
                      onPressed: () =>
                          _scaffoldKey.currentState?.openEndDrawer(),
                      icon: const Icon(
                        Icons.menu_rounded,
                        color: _ink,
                        size: 22,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saldo total',
                  style: TextStyle(color: _muted),
                ),
                const SizedBox(height: 6),
                Text(
                  _hideBalances
                      ? 'RD\$ •••••'
                      : 'RD\$${_totalUserBalance.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.4,
                    height: 1.05,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (!hasCards)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _EmptyWalletCard(onAddTap: _openAddCardNfc),
            )
          else ...[
            SizedBox(
              height: 204,
              child: PageView.builder(
                key: ValueKey('cards_pager_${_cards.length}'),
                controller: _cardController,
                physics: canScrollCards
                    ? const BouncingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                itemCount: _cards.length,
                onPageChanged: (index) {
                  setState(() => _activeCardIndex = index);
                },
                itemBuilder: (context, index) {
                  final card = _cards[index];
                  final isSelected = index == _activeCardIndex;
                  return AnimatedScale(
                    scale: isSelected ? 1.0 : 0.94,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: isSelected ? 1.0 : 0.48,
                      duration: const Duration(milliseconds: 240),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: canScrollCards ? 6 : 20,
                          vertical: 4,
                        ),
                        child: GestureDetector(
                          onTap: () => _openNfcPass(card),
                          child: _TransitPassCard(
                            card: card,
                            showTapHint: isSelected,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (canScrollCards) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_cards.length, (index) {
                  final isActive = index == _activeCardIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 4,
                    width: isActive ? 18 : 5,
                    decoration: BoxDecoration(
                      color: isActive ? _ink : const Color(0xFFD4D4D8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ],
            if (activeCard!.isFrozen) ...[
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _softRed,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _metroRed.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.ac_unit_rounded,
                            color: _metroRed,
                            size: 17,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Tarjeta bloqueada',
                            style: TextStyle(
                              color: _ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activeCard.balanceDop > 0
                            ? 'Transfiere los RD\$${activeCard.balanceDop.toStringAsFixed(0)} a otra tarjeta antes de eliminarla.'
                            : 'Si la perdiste definitivamente, puedes eliminarla.',
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (activeCard.balanceDop > 0 &&
                              hasOtherActiveCards) ...[
                            Expanded(
                              child: SizedBox(
                                height: 38,
                                child: ElevatedButton(
                                  onPressed: _showTransferSheet,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _ink,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text(
                                    'Transferir',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: SizedBox(
                              height: 38,
                              child: ElevatedButton(
                                onPressed: _confirmDeleteActiveCard,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _metroRed,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'Eliminar',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Disponible · ${activeCard.label}',
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _hideBalances
                              ? 'RD\$ ••••'
                              : 'RD\$${activeCard.balanceDop.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${activeCard.equivalentTrips} ${activeCard.equivalentTrips == 1 ? 'viaje' : 'viajes'}',
                          style: const TextStyle(
                            color: _subtle,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 42,
                      child: ElevatedButton(
                        onPressed:
                            activeCard.isFrozen ? null : _showRechargeSheet,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _ink,
                          disabledBackgroundColor: _surfaceMuted,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: _subtle,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Recargar',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _MinimalActionItem(
                        icon: Icons.nfc_rounded,
                        label: 'Pasar',
                        onTap: () => _openNfcPass(activeCard),
                      ),
                    ),
                    Expanded(
                      child: _MinimalActionItem(
                        icon: Icons.swap_horiz_rounded,
                        label: 'Transferir',
                        enabled:
                            activeCard.balanceDop > 0 && hasOtherActiveCards,
                        onTap: _showTransferSheet,
                      ),
                    ),
                    Expanded(
                      child: _MinimalActionItem(
                        icon: Icons.add_card_rounded,
                        label: 'Agregar',
                        onTap: _openAddCardNfc,
                      ),
                    ),
                    Expanded(
                      child: _MinimalActionItem(
                        icon: activeCard.isFrozen
                            ? Icons.lock_open_rounded
                            : Icons.ac_unit_rounded,
                        label: activeCard.isFrozen ? 'Activar' : 'Bloquear',
                        isDanger: activeCard.isFrozen,
                        onTap: _confirmToggleFreeze,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: _bg,
        endDrawer: _buildDrawer(),
        body: SafeArea(
          child: IndexedStack(
            index: _selectedTabIndex,
            children: [
              _buildHomeTab(),
              _StationMapTab(
                onSelectAsTrip: (stationName) {
                  setState(() => _selectedTabIndex = 0);
                  _showFeedback('Estación seleccionada: $stationName');
                },
              ),
              _StatsView(
                cards: _cards,
                hideBalances: _hideBalances,
              ),
            ],
          ),
        ),
        bottomNavigationBar: _MinimalBottomNavBar(
          selectedIndex: _selectedTabIndex,
          onTap: (index) => setState(() => _selectedTabIndex = index),
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _currentUser.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'ID · ${_currentUser.id}',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: _border, height: 1),
            const SizedBox(height: 8),
            ListTile(
              leading:
                  const Icon(Icons.add_card_rounded, color: _ink, size: 20),
              title: const Text(
                'Agregar tarjeta NFC',
                style: TextStyle(
                  color: _ink,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _openAddCardNfc();
              },
            ),
            if (_cards.isNotEmpty) ...[
              ListTile(
                leading: const Icon(Icons.nfc_rounded, color: _ink, size: 20),
                title: const Text(
                  'Pasar tarjeta NFC',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _openNfcPass(_cards[_activeCardIndex]);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.swap_horiz_rounded, color: _ink, size: 20),
                title: const Text(
                  'Transferir saldo',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showTransferSheet();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: _metroRed,
                  size: 20,
                ),
                title: const Text(
                  'Eliminar tarjeta actual',
                  style: TextStyle(
                    color: _metroRed,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteActiveCard();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StationMapTab extends StatefulWidget {
  final ValueChanged<String> onSelectAsTrip;

  const _StationMapTab({required this.onSelectAsTrip});

  @override
  State<_StationMapTab> createState() => _StationMapTabState();
}

class _StationMapTabState extends State<_StationMapTab> {
  String _selectedLine = 'L1';
  late _MetroStationNode _selectedStation;

  static const List<_MetroStationNode> _line1Stations = [
    _MetroStationNode(
      name: 'Mamá Tingó',
      line: 'L1',
      sector: 'Villa Mella',
      nearbyPlaces: [
        _NearbyPlace(name: 'Plaza Villa Mella', category: 'Comercio', distance: '120 m'),
        _NearbyPlace(name: 'Farmacia Central', category: 'Salud', distance: '180 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Gregorio Urbano Gilbert',
      line: 'L1',
      sector: 'Villa Mella',
      nearbyPlaces: [
        _NearbyPlace(name: 'Colmado El Camino', category: 'Bodega', distance: '90 m'),
        _NearbyPlace(name: 'Banca y Servicios', category: 'Servicios', distance: '150 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Gregorio Luperón',
      line: 'L1',
      sector: 'Buena Vista',
      nearbyPlaces: [
        _NearbyPlace(name: 'Panadería Buena Vista', category: 'Comida', distance: '110 m'),
      ],
    ),
    _MetroStationNode(
      name: 'José Francisco Peña Gómez',
      line: 'L1',
      sector: 'Los Guaricanos',
      nearbyPlaces: [
        _NearbyPlace(name: 'Mercado Local', category: 'Compras', distance: '200 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Hermanas Mirabal',
      line: 'L1',
      sector: 'Parque Mirador Norte',
      nearbyPlaces: [
        _NearbyPlace(name: 'Parque Mirador Norte', category: 'Recreación', distance: '140 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Máximo Gómez',
      line: 'L1',
      sector: 'La Isabela',
      nearbyPlaces: [
        _NearbyPlace(name: 'Cafetería Express', category: 'Café', distance: '85 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Los Taínos',
      line: 'L1',
      sector: 'Villas Agrícolas',
      nearbyPlaces: [
        _NearbyPlace(name: 'Ferretería del Norte', category: 'Hogar', distance: '160 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Pedro Livio Cedeño',
      line: 'L1',
      sector: 'Ensanche Luperón',
      nearbyPlaces: [
        _NearbyPlace(name: 'Comedor Doña Rosa', category: 'Comida', distance: '130 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Manuel Arturo Peña Batlle',
      line: 'L1',
      sector: 'Villa Juana',
      nearbyPlaces: [
        _NearbyPlace(name: 'Centro Médico Barrial', category: 'Salud', distance: '190 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Juan Pablo Duarte',
      line: 'L1',
      sector: 'Av. Máximo Gómez / Kennedy',
      isTransfer: true,
      transferLabel: 'Conexión L2',
      nearbyPlaces: [
        _NearbyPlace(name: 'Plaza Duarte', category: 'Comercio', distance: '70 m'),
        _NearbyPlace(name: 'Café del Andén', category: 'Café', distance: '110 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Prof. Juan Bosch',
      line: 'L1',
      sector: 'Av. 27 de Febrero',
      nearbyPlaces: [
        _NearbyPlace(name: 'Librería Nacional', category: 'Libros', distance: '150 m'),
        _NearbyPlace(name: 'Pizzería Central', category: 'Comida', distance: '120 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Casandra Damirón',
      line: 'L1',
      sector: 'Plaza de la Cultura',
      nearbyPlaces: [
        _NearbyPlace(name: 'Teatro Nacional', category: 'Cultura', distance: '180 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Joaquín Balaguer',
      line: 'L1',
      sector: 'Gazcue',
      nearbyPlaces: [
        _NearbyPlace(name: 'Cafetería Gazcue', category: 'Café', distance: '130 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Amín Abel Hasbún',
      line: 'L1',
      sector: 'UASD',
      nearbyPlaces: [
        _NearbyPlace(name: 'Copiadora Universitaria', category: 'Servicios', distance: '95 m'),
        _NearbyPlace(name: 'Snack Estudiantil', category: 'Comida', distance: '140 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Francisco Alberto Caamaño Deñó',
      line: 'L1',
      sector: 'Av. Abraham Lincoln',
      nearbyPlaces: [
        _NearbyPlace(name: 'Centro Comercial Lincoln', category: 'Compras', distance: '160 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Centro de los Héroes',
      line: 'L1',
      sector: 'La Feria',
      nearbyPlaces: [
        _NearbyPlace(name: 'Malecón Oeste', category: 'Paseo', distance: '240 m'),
      ],
    ),
  ];

  static const List<_MetroStationNode> _line2Stations = [
    _MetroStationNode(
      name: 'María Montez',
      line: 'L2',
      sector: 'Km 9 Autopista Duarte',
      nearbyPlaces: [
        _NearbyPlace(name: 'Parada Km 9', category: 'Servicios', distance: '100 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Pedro Francisco Bonó',
      line: 'L2',
      sector: 'Av. Núñez de Cáceres',
      nearbyPlaces: [
        _NearbyPlace(name: 'Panadería Núñez', category: 'Comida', distance: '140 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Francisco Gregorio Billini',
      line: 'L2',
      sector: 'Av. Dr. Defilló',
      nearbyPlaces: [
        _NearbyPlace(name: 'Farmacia Defilló', category: 'Salud', distance: '120 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Ulises Francisco Espaillat',
      line: 'L2',
      sector: 'Av. Winston Churchill',
      nearbyPlaces: [
        _NearbyPlace(name: 'Plaza Churchill', category: 'Compras', distance: '170 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Freddy Beras Goico',
      line: 'L2',
      sector: 'Av. Lope de Vega',
      nearbyPlaces: [
        _NearbyPlace(name: 'Café Lope', category: 'Café', distance: '110 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Juan Ulises García Saleta',
      line: 'L2',
      sector: 'Centro Olímpico',
      nearbyPlaces: [
        _NearbyPlace(name: 'Centro Olímpico', category: 'Deportes', distance: '150 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Juan Pablo Duarte',
      line: 'L2',
      sector: 'Av. Máximo Gómez / Kennedy',
      isTransfer: true,
      transferLabel: 'Conexión L1',
      nearbyPlaces: [
        _NearbyPlace(name: 'Plaza Duarte', category: 'Comercio', distance: '70 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Coronel Rafael Tomás Fernández',
      line: 'L2',
      sector: 'Av. San Martín',
      nearbyPlaces: [
        _NearbyPlace(name: 'Taller y Repuestos', category: 'Servicios', distance: '130 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Mauricio Báez',
      line: 'L2',
      sector: 'Villa Juana',
      nearbyPlaces: [
        _NearbyPlace(name: 'Club Mauricio Báez', category: 'Deportes', distance: '120 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Ramón Cáceres',
      line: 'L2',
      sector: 'Av. Duarte',
      nearbyPlaces: [
        _NearbyPlace(name: 'Duarte Comercial', category: 'Compras', distance: '80 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Horacio Vásquez',
      line: 'L2',
      sector: 'Av. Josefa Brea',
      nearbyPlaces: [
        _NearbyPlace(name: 'Comedor Josefa', category: 'Comida', distance: '160 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Manuel de Jesús Galván',
      line: 'L2',
      sector: 'Av. Duarte / Sánchez',
      nearbyPlaces: [
        _NearbyPlace(name: 'Banca Express', category: 'Servicios', distance: '110 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Eduardo Brito',
      line: 'L2',
      sector: 'Puente Duarte',
      isTransfer: true,
      transferLabel: 'Teleférico',
      nearbyPlaces: [
        _NearbyPlace(name: 'Estación Teleférico', category: 'Transporte', distance: '60 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Ercilia Pepín',
      line: 'L2B',
      sector: 'Av. Venezuela · Los Mina',
      nearbyPlaces: [
        _NearbyPlace(name: 'Plaza Venezuela', category: 'Comida', distance: '130 m'),
        _NearbyPlace(name: 'Farmacia Los Mina', category: 'Salud', distance: '175 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Rosa Duarte',
      line: 'L2B',
      sector: 'Av. Fernández de Navarrete',
      nearbyPlaces: [
        _NearbyPlace(name: 'Colmado Central', category: 'Bodega', distance: '100 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Trina de Moya de Vásquez',
      line: 'L2B',
      sector: 'Av. San Vicente de Paúl',
      nearbyPlaces: [
        _NearbyPlace(name: 'Supermercado Local', category: 'Compras', distance: '145 m'),
      ],
    ),
    _MetroStationNode(
      name: 'Concepción Bona',
      line: 'L2B',
      sector: 'Carretera Mella · Megacentro',
      nearbyPlaces: [
        _NearbyPlace(name: 'Megacentro', category: 'Compras', distance: '190 m'),
        _NearbyPlace(name: 'Food Court Oriental', category: 'Comida', distance: '210 m'),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedStation = _line1Stations[9];
  }

  List<_MetroStationNode> get _currentStations =>
      _selectedLine == 'L1' ? _line1Stations : _line2Stations;

  Color get _lineColor =>
      _selectedLine == 'L1' ? _HomeScreenState._metroBlue : _HomeScreenState._metroRed;

  @override
  Widget build(BuildContext context) {
    final stations = _currentStations;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Mapa',
                style: TextStyle(
                  color: _HomeScreenState._ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: _HomeScreenState._surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _HomeScreenState._border),
                ),
                child: Row(
                  children: [
                    _LineChip(
                      label: 'Línea 1',
                      selected: _selectedLine == 'L1',
                      activeColor: _HomeScreenState._metroBlue,
                      onTap: () {
                        setState(() {
                          _selectedLine = 'L1';
                          _selectedStation = _line1Stations.first;
                        });
                      },
                    ),
                    _LineChip(
                      label: 'Línea 2',
                      selected: _selectedLine == 'L2',
                      activeColor: _HomeScreenState._metroRed,
                      onTap: () {
                        setState(() {
                          _selectedLine = 'L2';
                          _selectedStation = _line2Stations.first;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 126,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: _HomeScreenState._surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _HomeScreenState._border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Toca un círculo para inspeccionar · ${stations.length} estaciones',
                  style: const TextStyle(
                    color: _HomeScreenState._muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  height: 76,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: stations.length,
                    itemBuilder: (context, index) {
                      final station = stations[index];
                      final isSelected = station.name == _selectedStation.name;
                      final isFirst = index == 0;
                      final isLast = index == stations.length - 1;

                      return GestureDetector(
                        onTap: () => setState(() => _selectedStation = station),
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(
                          width: 92,
                          child: Column(
                            children: [
                              SizedBox(
                                height: 32,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 3.5,
                                        color: isFirst
                                            ? Colors.transparent
                                            : _lineColor,
                                      ),
                                    ),
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      width: isSelected ? 22 : 15,
                                      height: isSelected ? 22 : 15,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? _lineColor
                                            : _HomeScreenState._surface,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _lineColor,
                                          width: station.isTransfer ? 3.5 : 2.5,
                                        ),
                                      ),
                                      child: isSelected
                                          ? const Icon(
                                              Icons.check_rounded,
                                              size: 12,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                    Expanded(
                                      child: Container(
                                        height: 3.5,
                                        color: isLast
                                            ? Colors.transparent
                                            : _lineColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                station.name,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isSelected
                                      ? _HomeScreenState._ink
                                      : _HomeScreenState._muted,
                                  fontSize: 10.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _HomeScreenState._surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _HomeScreenState._border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _lineColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _selectedStation.line,
                                    style: TextStyle(
                                      color: _lineColor,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (_selectedStation.transferLabel != null) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _HomeScreenState._metroGreen
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      _selectedStation.transferLabel!,
                                      style: const TextStyle(
                                        color: _HomeScreenState._metroGreen,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _selectedStation.name,
                              style: const TextStyle(
                                color: _HomeScreenState._ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              _selectedStation.sector,
                              style: const TextStyle(
                                color: _HomeScreenState._muted,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                     
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: _HomeScreenState._border),
                  ),
                  const Text(
                    'Negocios cercanos (referencia)',
                    style: TextStyle(
                      color: _HomeScreenState._muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: _selectedStation.nearbyPlaces.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final place = _selectedStation.nearbyPlaces[index];
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: _HomeScreenState._bg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.storefront_outlined,
                                size: 19,
                                color: _HomeScreenState._ink,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      place.name,
                                      style: const TextStyle(
                                        color: _HomeScreenState._ink,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      place.category,
                                      style: const TextStyle(
                                        color: _HomeScreenState._muted,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                place.distance,
                                style: const TextStyle(
                                  color: _HomeScreenState._muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _LineChip({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : _HomeScreenState._muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MinimalBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _MinimalBottomNavBar({
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _HomeScreenState._surface,
        border: Border(
          top: BorderSide(color: _HomeScreenState._border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: _NavBarItem(
                  icon: selectedIndex == 0
                      ? Icons.home_rounded
                      : Icons.home_outlined,
                  label: 'Inicio',
                  isSelected: selectedIndex == 0,
                  onTap: () => onTap(0),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: selectedIndex == 1
                      ? Icons.route_rounded
                      : Icons.route_outlined,
                  label: 'Mapa',
                  isSelected: selectedIndex == 1,
                  onTap: () => onTap(1),
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  icon: selectedIndex == 2
                      ? Icons.bar_chart_rounded
                      : Icons.bar_chart_outlined,
                  label: 'Estadísticas',
                  isSelected: selectedIndex == 2,
                  onTap: () => onTap(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected
              ? _HomeScreenState._surfaceMuted
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 19,
              color:
                  isSelected ? _HomeScreenState._ink : _HomeScreenState._subtle,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected
                    ? _HomeScreenState._ink
                    : _HomeScreenState._muted,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsView extends StatelessWidget {
  final List<MetroCardData> cards;
  final bool hideBalances;

  const _StatsView({
    required this.cards,
    required this.hideBalances,
  });

  @override
  Widget build(BuildContext context) {
    final allTrips = cards.expand((c) => c.trips).toList();
    final totalSpent =
        allTrips.fold<double>(0, (sum, trip) => sum + trip.fareDop);
    final totalTrips = allTrips.length;

    final Map<String, int> stationCounts = {};
    final List<int> weekdayCounts = List.filled(7, 0);
    int line1Count = 0;
    int line2Count = 0;

    for (final trip in allTrips) {
      stationCounts[trip.entryStation] =
          (stationCounts[trip.entryStation] ?? 0) + 1;
      weekdayCounts[trip.tapInTime.weekday - 1] += 1;
      if (trip.entryLine.startsWith('L1')) {
        line1Count++;
      } else {
        line2Count++;
      }
    }

    String topStation = 'Sin viajes aún';
    int topStationTrips = 0;
    stationCounts.forEach((station, count) {
      if (count > topStationTrips) {
        topStation = station;
        topStationTrips = count;
      }
    });

    final maxDayCount = weekdayCounts.fold<int>(0, math.max);
    const dayLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    final l1Ratio = totalTrips == 0 ? 0.0 : line1Count / totalTrips;
    final l2Ratio = totalTrips == 0 ? 0.0 : line2Count / totalTrips;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Estadísticas',
            style: TextStyle(
              color: _HomeScreenState._ink,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Resumen de tu movilidad en el Metro',
            style: TextStyle(
              color: _HomeScreenState._muted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _StatKpiCard(
                  label: 'Gasto total',
                  value: hideBalances
                      ? 'RD\$ ••••'
                      : 'RD\$${totalSpent.toStringAsFixed(0)}',
                  subtext: 'Tarifa RD\$20',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatKpiCard(
                  label: 'Viajes realizados',
                  value: '$totalTrips',
                  subtext: '${cards.length} tarjetas',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _HomeScreenState._surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _HomeScreenState._border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Actividad semanal',
                      style: TextStyle(
                        color: _HomeScreenState._ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'Viajes por día',
                      style: TextStyle(
                        color: _HomeScreenState._muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 112,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(7, (index) {
                      final count = weekdayCounts[index];
                      final ratio =
                          maxDayCount == 0 ? 0.0 : count / maxDayCount;
                      final isPeak = count > 0 && count == maxDayCount;
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              count > 0 ? '$count' : '',
                              style: TextStyle(
                                color: isPeak
                                    ? _HomeScreenState._ink
                                    : _HomeScreenState._subtle,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 20,
                              height: math.max(8, 64 * ratio),
                              decoration: BoxDecoration(
                                color: isPeak
                                    ? _HomeScreenState._ink
                                    : count > 0
                                        ? const Color(0xFFD4D4D8)
                                        : _HomeScreenState._surfaceMuted,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              dayLabels[index],
                              style: TextStyle(
                                color: isPeak
                                    ? _HomeScreenState._ink
                                    : _HomeScreenState._muted,
                                fontSize: 11.5,
                                fontWeight:
                                    isPeak ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _HomeScreenState._surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _HomeScreenState._border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: _HomeScreenState._surfaceMuted,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.place_outlined,
                        color: _HomeScreenState._ink,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Estación más frecuente',
                            style: TextStyle(
                              color: _HomeScreenState._muted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            topStation,
                            style: const TextStyle(
                              color: _HomeScreenState._ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (topStationTrips > 0)
                      Text(
                        '$topStationTrips ${topStationTrips == 1 ? 'vez' : 'veces'}',
                        style: const TextStyle(
                          color: _HomeScreenState._metroGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(height: 1, color: _HomeScreenState._border),
                ),
                _LineProgressRow(
                  label: 'Línea 1',
                  count: line1Count,
                  ratio: l1Ratio,
                  barColor: _HomeScreenState._metroBlue,
                ),
                const SizedBox(height: 12),
                _LineProgressRow(
                  label: 'Línea 2 / 2B',
                  count: line2Count,
                  ratio: l2Ratio,
                  barColor: _HomeScreenState._metroRed,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtext;

  const _StatKpiCard({
    required this.label,
    required this.value,
    required this.subtext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _HomeScreenState._surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _HomeScreenState._border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: _HomeScreenState._muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: _HomeScreenState._ink,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtext,
            style: const TextStyle(
              color: _HomeScreenState._subtle,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _LineProgressRow extends StatelessWidget {
  final String label;
  final int count;
  final double ratio;
  final Color barColor;

  const _LineProgressRow({
    required this.label,
    required this.count,
    required this.ratio,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: _HomeScreenState._ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '$count ${count == 1 ? 'viaje' : 'viajes'} (${(ratio * 100).round()}%)',
              style: const TextStyle(
                color: _HomeScreenState._muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: _HomeScreenState._surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}

class _MinimalActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool isDanger;

  const _MinimalActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.isDanger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? _HomeScreenState._subtle
        : isDanger
            ? _HomeScreenState._metroRed
            : _HomeScreenState._ink;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: enabled
                    ? _HomeScreenState._muted
                    : _HomeScreenState._subtle,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyWalletCard extends StatelessWidget {
  final VoidCallback onAddTap;

  const _EmptyWalletCard({required this.onAddTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: _HomeScreenState._surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _HomeScreenState._border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: _HomeScreenState._surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.nfc_rounded,
              color: _HomeScreenState._ink,
              size: 26,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sin tarjetas vinculadas',
            style: TextStyle(
              color: _HomeScreenState._ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Acerca tu tarjeta física del Metro a la parte trasera del teléfono.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _HomeScreenState._muted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: onAddTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: _HomeScreenState._ink,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Agregar tarjeta por NFC',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DecisionDialog extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String message;
  final String cancelText;
  final String confirmText;
  final bool isDestructiveConfirm;

  const _DecisionDialog({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.cancelText,
    required this.confirmText,
    this.isDestructiveConfirm = false,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _HomeScreenState._surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _HomeScreenState._ink,
                fontSize: 17.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _HomeScreenState._muted,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _HomeScreenState._ink,
                        side: const BorderSide(color: _HomeScreenState._border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        cancelText,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDestructiveConfirm
                            ? _HomeScreenState._metroRed
                            : _HomeScreenState._ink,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        confirmText,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TransferBottomSheet extends StatefulWidget {
  final MetroCardData sourceCard;
  final List<MetroCardData> destinationCards;

  const _TransferBottomSheet({
    required this.sourceCard,
    required this.destinationCards,
  });

  @override
  State<_TransferBottomSheet> createState() => _TransferBottomSheetState();
}

class _TransferBottomSheetState extends State<_TransferBottomSheet> {
  late String _selectedTargetUid;
  late double _amount;
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    _selectedTargetUid = widget.destinationCards.first.uid;
    _amount = widget.sourceCard.balanceDop;
    _amountController = TextEditingController(
      text: _amount.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _setAmount(double value) {
    final clamped = math.min(value, widget.sourceCard.balanceDop);
    setState(() {
      _amount = clamped;
      _amountController.text = clamped.toStringAsFixed(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxAmount = widget.sourceCard.balanceDop;
    final isValid = _amount >= 20 && _amount <= maxAmount;
    final targetCard = widget.destinationCards
        .firstWhere((c) => c.uid == _selectedTargetUid);

    return Container(
      padding: EdgeInsets.fromLTRB(22, 12, 22, 24 + bottomInset),
      decoration: const BoxDecoration(
        color: _HomeScreenState._surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD4D4D8),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Transferir saldo',
            style: TextStyle(
              color: _HomeScreenState._ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Desde ${widget.sourceCard.label} · Disponible RD\$${maxAmount.toStringAsFixed(0)}',
            style: const TextStyle(
              color: _HomeScreenState._muted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          ...widget.destinationCards.map((card) {
            final isSelected = card.uid == _selectedTargetUid;
            return GestureDetector(
              onTap: () => setState(() => _selectedTargetUid = card.uid),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _HomeScreenState._bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? _HomeScreenState._ink
                        : _HomeScreenState._border,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.asset(
                        _HomeScreenState._cardAsset,
                        width: 42,
                        height: 26,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            card.label,
                            style: const TextStyle(
                              color: _HomeScreenState._ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Saldo: RD\$${card.balanceDop.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: _HomeScreenState._muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: isSelected
                          ? _HomeScreenState._ink
                          : _HomeScreenState._subtle,
                      size: 20,
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final preset in [20.0, 40.0, 100.0])
                if (preset < maxAmount)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _PresetChip(
                        label: 'RD\$${preset.toStringAsFixed(0)}',
                        isSelected: _amount == preset,
                        onTap: () => _setAmount(preset),
                      ),
                    ),
                  ),
              Expanded(
                child: _PresetChip(
                  label: 'Todo (RD\$${maxAmount.toStringAsFixed(0)})',
                  isSelected: _amount == maxAmount,
                  onTap: () => _setAmount(maxAmount),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              color: _HomeScreenState._ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              labelText: 'Monto a transferir',
              labelStyle: const TextStyle(color: _HomeScreenState._muted),
              prefixText: 'RD\$ ',
              helperText: isValid
                  ? '${targetCard.label} quedará con RD\$${(targetCard.balanceDop + _amount).toStringAsFixed(0)}'
                  : 'Ingresa entre RD\$20 y RD\$${maxAmount.toStringAsFixed(0)}',
              helperStyle: TextStyle(
                color: isValid
                    ? _HomeScreenState._metroGreen
                    : _HomeScreenState._metroRed,
                fontWeight: FontWeight.w600,
              ),
              filled: true,
              fillColor: _HomeScreenState._bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _HomeScreenState._border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _HomeScreenState._border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: _HomeScreenState._ink,
                  width: 1.5,
                ),
              ),
            ),
            onChanged: (value) {
              setState(() {
                _amount = double.tryParse(value) ?? 0;
              });
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: isValid
                  ? () => Navigator.pop(
                        context,
                        _TransferResult(
                          targetUid: _selectedTargetUid,
                          amountDop: _amount,
                        ),
                      )
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _HomeScreenState._ink,
                disabledBackgroundColor: _HomeScreenState._surfaceMuted,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Confirmar transferencia',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PresetChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? _HomeScreenState._ink : _HomeScreenState._bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color:
                isSelected ? _HomeScreenState._ink : _HomeScreenState._border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isSelected ? Colors.white : _HomeScreenState._ink,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class NfcPassScreen extends StatefulWidget {
  final MetroCardData card;

  const NfcPassScreen({super.key, required this.card});

  @override
  State<NfcPassScreen> createState() => _NfcPassScreenState();
}

class _NfcPassScreenState extends State<NfcPassScreen>
    with TickerProviderStateMixin {
  late final AnimationController _rotateController;
  late final Animation<double> _rotateAnimation;
  late final Animation<double> _nfcRevealAnimation;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );

    _rotateAnimation = Tween<double>(begin: 0, end: math.pi / 2).animate(
      CurvedAnimation(
        parent: _rotateController,
        curve: const Interval(0.0, 0.72, curve: Curves.easeOutBack),
      ),
    );

    _nfcRevealAnimation = CurvedAnimation(
      parent: _rotateController,
      curve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat();

    _rotateController.forward();
  }

  @override
  void dispose() {
    _rotateController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _simulateTap() {
    if (widget.card.isFrozen || widget.card.balanceDop < 20) return;

    final simulatedTrip = MetroTrip(
      tapInTime: DateTime.now(),
      entryStation: 'Ercilia Pepín',
      entryLine: 'L2B',
      exitStation: 'Juan Bosch',
      exitLine: 'L1',
      fareDop: 20,
    );
    Navigator.pop(context, simulatedTrip);
  }

  @override
  Widget build(BuildContext context) {
    final canTap = !widget.card.isFrozen && widget.card.balanceDop >= 20;
    final remainingTrips = math.max(0, widget.card.equivalentTrips - 1);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _HomeScreenState._bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: _HomeScreenState._ink,
                      ),
                    ),
                    const Text(
                      'Pase NFC',
                      style: TextStyle(
                        color: _HomeScreenState._ink,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 266,
                  width: double.infinity,
                  child: Center(
                    child: AnimatedBuilder(
                      animation: _rotateAnimation,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _rotateAnimation.value,
                          child: child,
                        );
                      },
                      child: SizedBox(
                        width: 248,
                        height: 156,
                        child: _TransitPassCard(
                          card: widget.card,
                          showTapHint: false,
                          compact: true,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FadeTransition(
                  opacity: _nfcRevealAnimation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.85, end: 1.0)
                        .animate(_nfcRevealAnimation),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 104,
                          height: 104,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (canTap)
                                AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (context, _) {
                                    final value = _pulseController.value;
                                    return Container(
                                      width: 56 + (48 * value),
                                      height: 56 + (48 * value),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _HomeScreenState._ink
                                              .withValues(
                                            alpha: (1 - value) * 0.25,
                                          ),
                                          width: 1.5,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: canTap
                                      ? _HomeScreenState._surface
                                      : _HomeScreenState._softRed,
                                  border: Border.all(
                                    color: canTap
                                        ? _HomeScreenState._border
                                        : _HomeScreenState._metroRed
                                            .withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Icon(
                                  canTap
                                      ? Icons.nfc_rounded
                                      : Icons.lock_outline_rounded,
                                  size: 26,
                                  color: canTap
                                      ? _HomeScreenState._ink
                                      : _HomeScreenState._metroRed,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.card.isFrozen
                              ? 'Tarjeta bloqueada'
                              : widget.card.balanceDop < 20
                                  ? 'Saldo insuficiente'
                                  : 'Acerca tu celular al lector',
                          style: const TextStyle(
                            color: _HomeScreenState._ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.card.isFrozen
                              ? 'Reactiva tu tarjeta para volver a pasar.'
                              : widget.card.balanceDop < 20
                                  ? 'Recarga al menos RD\$20 para continuar.'
                                  : 'Listo para validar tu entrada o salida',
                          style: const TextStyle(
                            color: _HomeScreenState._muted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: _HomeScreenState._surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _HomeScreenState._border),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Saldo actual',
                                style: TextStyle(
                                  color: _HomeScreenState._muted,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'RD\$${widget.card.balanceDop.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: _HomeScreenState._ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                canTap
                                    ? 'Quedarán $remainingTrips ${remainingTrips == 1 ? 'viaje' : 'viajes'}'
                                    : '${widget.card.equivalentTrips} viajes',
                                style: const TextStyle(
                                  color: _HomeScreenState._subtle,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          color: _HomeScreenState._border,
                        ),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tarifa',
                                style: TextStyle(
                                  color: _HomeScreenState._muted,
                                  fontSize: 12,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                '-RD\$20.00',
                                style: TextStyle(
                                  color: _HomeScreenState._ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Pasaje estándar',
                                style: TextStyle(
                                  color: _HomeScreenState._subtle,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed:
                        canTap ? _simulateTap : () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canTap
                          ? _HomeScreenState._ink
                          : _HomeScreenState._metroRed,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      canTap ? 'Simular pase (-RD\$20)' : 'Volver al inicio',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AddCardNfcScreen extends StatefulWidget {
  final Set<String> existingUids;

  const AddCardNfcScreen({
    super.key,
    required this.existingUids,
  });

  @override
  State<AddCardNfcScreen> createState() => _AddCardNfcScreenState();
}

class _AddCardNfcScreenState extends State<AddCardNfcScreen>
    with SingleTickerProviderStateMixin {
  static const MethodChannel _nfcChannel = MethodChannel('metro_go/nfc');

  late final AnimationController _pulseController;
  final TextEditingController _aliasController = TextEditingController();
  bool _cardDetected = false;
  bool _isNfcAvailable = false;
  bool _isListening = false;
  String? _detectedUid;
  String? _nfcError;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _nfcChannel.setMethodCallHandler(_handleNfcCallback);
    _startNfcScan();
  }

  @override
  void dispose() {
    _nfcChannel.setMethodCallHandler(null);
    _stopNfcScan();
    _pulseController.dispose();
    _aliasController.dispose();
    super.dispose();
  }

  Future<void> _handleNfcCallback(MethodCall call) async {
    if (call.method != 'onTagDiscovered' || !mounted) return;

    final uid = call.arguments as String?;
    if (uid == null || uid.isEmpty) {
      setState(() {
        _nfcError =
            'No se pudo leer la tarjeta. Acércala nuevamente por el lado del QR.';
      });
      return;
    }

    if (widget.existingUids.contains(uid)) {
      setState(() {
        _nfcError = 'Esta tarjeta ya está vinculada en tu cuenta.';
      });
      return;
    }

    await _stopNfcScan();
    if (!mounted) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _detectedUid = uid;
      _cardDetected = true;
      _isListening = false;
      _nfcError = null;
    });
  }

  Future<void> _stopNfcScan() async {
    try {
      await _nfcChannel.invokeMethod('stopScan');
    } catch (_) {}
  }

  Future<void> _startNfcScan() async {
    setState(() {
      _nfcError = null;
    });

    try {
      final available =
          await _nfcChannel.invokeMethod<bool>('isAvailable') ?? false;
      if (!mounted) return;

      if (!available) {
        setState(() {
          _isNfcAvailable = false;
          _isListening = false;
          _nfcError =
              'Activa el NFC en los ajustes de tu celular para leer tu tarjeta.';
        });
        return;
      }

      final started =
          await _nfcChannel.invokeMethod<bool>('startScan') ?? false;
      if (!mounted) return;

      setState(() {
        _isNfcAvailable = true;
        _isListening = started;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _nfcError = 'No se pudo iniciar el lector NFC en este momento.';
      });
    }
  }

  void _simulateDetection() {
    _stopNfcScan();
    final generatedUid =
        'M${DateTime.now().millisecondsSinceEpoch.remainder(100000)}';
    setState(() {
      _detectedUid = generatedUid;
      _cardDetected = true;
      _isListening = false;
      _nfcError = null;
    });
  }

  void _resetScan() {
    setState(() {
      _cardDetected = false;
      _detectedUid = null;
    });
    _startNfcScan();
  }

  void _confirmSave() {
    final alias = _aliasController.text.trim().isEmpty
        ? 'Tarjeta Metro'
        : _aliasController.text.trim();
    final uid = _detectedUid ??
        'M${DateTime.now().millisecondsSinceEpoch.remainder(100000)}';

    Navigator.pop(
      context,
      MetroCardData(
        uid: uid,
        label: alias,
        balanceDop: 0,
        trips: const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _HomeScreenState._bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: _HomeScreenState._ink,
                      ),
                    ),
                    const Text(
                      'Agregar tarjeta',
                      style: TextStyle(
                        color: _HomeScreenState._ink,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                if (!_cardDetected) ...[
                  const Spacer(),
                  SizedBox(
                    width: 240,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (_isListening)
                          AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, _) {
                              final value = _pulseController.value;
                              return Container(
                                width: 110 + (115 * value),
                                height: 110 + (115 * value),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _HomeScreenState._ink.withValues(
                                      alpha: (1 - value) * 0.25,
                                    ),
                                    width: 1.5,
                                  ),
                                ),
                              );
                            },
                          ),
                        Transform.translate(
                          offset: const Offset(-26, 6),
                          child: Container(
                            width: 96,
                            height: 164,
                            decoration: BoxDecoration(
                              color: _HomeScreenState._ink,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 18,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                const SizedBox(height: 14),
                                Container(
                                  width: 26,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  Icons.nfc_rounded,
                                  color: _isListening
                                      ? Colors.white
                                      : Colors.white38,
                                  size: 28,
                                ),
                                const Spacer(),
                              ],
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(34, -8),
                          child: Container(
                            width: 122,
                            height: 82,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: _HomeScreenState._surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _HomeScreenState._ink,
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 16,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: _HomeScreenState._surfaceMuted,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.qr_code_2_rounded,
                                    color: _HomeScreenState._ink,
                                    size: 30,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'LADO QR',
                                        style: TextStyle(
                                          color: _HomeScreenState._ink,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Pegar detrás',
                                        style: TextStyle(
                                          color: _HomeScreenState._muted,
                                          fontSize: 9,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Coloca tu tarjeta detrás del celular',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _HomeScreenState._ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'Apoya tu tarjeta del Metro en la parte trasera del teléfono por el lado del código QR.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _HomeScreenState._muted,
                        fontSize: 13.5,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_nfcError != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: _HomeScreenState._softRed,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: _HomeScreenState._metroRed,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _nfcError!,
                              style: const TextStyle(
                                color: _HomeScreenState._metroRed,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _HomeScreenState._surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _HomeScreenState._border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: _isListening
                                  ? _HomeScreenState._metroGreen
                                  : _HomeScreenState._subtle,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isListening
                                ? 'Lector NFC activo · Esperando tarjeta'
                                : 'Iniciando lector NFC...',
                            style: const TextStyle(
                              color: _HomeScreenState._ink,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isNfcAvailable
                          ? _simulateDetection
                          : _startNfcScan,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _HomeScreenState._ink,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _isNfcAvailable
                            ? 'Simular lectura NFC'
                            : 'Reintentar NFC',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _HomeScreenState._surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _HomeScreenState._border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _HomeScreenState._metroGreen
                                    .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: _HomeScreenState._metroGreen,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tarjeta detectada',
                                    style: TextStyle(
                                      color: _HomeScreenState._ink,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Asigna un nombre para identificarla',
                                    style: TextStyle(
                                      color: _HomeScreenState._muted,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: AspectRatio(
                            aspectRatio: 1.586,
                            child: Image.asset(
                              _HomeScreenState._cardAsset,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _aliasController,
                          textCapitalization: TextCapitalization.words,
                          style: const TextStyle(
                            color: _HomeScreenState._ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Nombre de la tarjeta',
                            hintText: 'Ej. Tarjeta Trabajo',
                            filled: true,
                            fillColor: _HomeScreenState._bg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: _HomeScreenState._border,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: _HomeScreenState._border,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: _HomeScreenState._ink,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: _resetScan,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _HomeScreenState._ink,
                              side: const BorderSide(
                                color: _HomeScreenState._border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Volver',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _confirmSave,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _HomeScreenState._ink,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Guardar tarjeta',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RechargeBottomSheet extends StatefulWidget {
  final MetroCardData card;

  const _RechargeBottomSheet({required this.card});

  @override
  State<_RechargeBottomSheet> createState() => _RechargeBottomSheetState();
}

class _RechargeBottomSheetState extends State<_RechargeBottomSheet> {
  final TextEditingController _amountController =
      TextEditingController(text: '100');
  double _selectedAmount = 100;
  final List<double> _presets = const [40, 100, 200, 500];

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _selectPreset(double amount) {
    setState(() {
      _selectedAmount = amount;
      _amountController.text = amount.toStringAsFixed(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final addedTrips = (_selectedAmount / 20).floor();
    final projectedBalance = widget.card.balanceDop + _selectedAmount;

    return Container(
      padding: EdgeInsets.fromLTRB(22, 12, 22, 24 + bottomInset),
      decoration: const BoxDecoration(
        color: _HomeScreenState._surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD4D4D8),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recargar saldo',
                    style: TextStyle(
                      color: _HomeScreenState._ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.card.label,
                    style: const TextStyle(
                      color: _HomeScreenState._muted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              Text(
                'Actual: RD\$${widget.card.balanceDop.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: _HomeScreenState._muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: _HomeScreenState._ink,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monto a recargar',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'RD\$${_selectedAmount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        addedTrips > 0
                            ? '+$addedTrips ${addedTrips == 1 ? 'viaje' : 'viajes'}'
                            : 'Mín. RD\$20',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Nuevo: RD\$${projectedBalance.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _presets.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.7,
            ),
            itemBuilder: (context, index) {
              final amount = _presets[index];
              final trips = (amount / 20).floor();
              final isSelected = _selectedAmount == amount;
              return GestureDetector(
                onTap: () => _selectPreset(amount),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _HomeScreenState._bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? _HomeScreenState._ink
                          : _HomeScreenState._border,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'RD\$${amount.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: _HomeScreenState._ink,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$trips viajes',
                        style: const TextStyle(
                          color: _HomeScreenState._muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              color: _HomeScreenState._ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              labelText: 'Otro monto',
              labelStyle: const TextStyle(color: _HomeScreenState._muted),
              prefixText: 'RD\$ ',
              filled: true,
              fillColor: _HomeScreenState._bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _HomeScreenState._border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _HomeScreenState._border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: _HomeScreenState._ink,
                  width: 1.5,
                ),
              ),
            ),
            onChanged: (value) {
              setState(() {
                _selectedAmount = double.tryParse(value) ?? 0;
              });
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _selectedAmount >= 20
                  ? () => Navigator.pop(context, _selectedAmount)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _HomeScreenState._ink,
                disabledBackgroundColor: _HomeScreenState._surfaceMuted,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Confirmar recarga',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransitPassCard extends StatelessWidget {
  final MetroCardData card;
  final bool showTapHint;
  final bool compact;

  const _TransitPassCard({
    required this.card,
    this.showTapHint = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              _HomeScreenState._cardAsset,
              fit: BoxFit.cover,
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.08),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.22),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            if (card.isFrozen)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.54),
                ),
              ),
            Positioned(
              left: compact ? 10 : 14,
              bottom: compact ? 10 : 12,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: card.isFrozen
                                ? _HomeScreenState._metroRed
                                : const Color(0xFF4ADE80),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          card.isFrozen ? 'BLOQUEADA' : 'ACTIVA',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}