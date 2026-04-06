import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/menu_drawer.dart';
import '../services/bluetooth_service.dart';

class LockerControlScreen extends StatefulWidget {
  const LockerControlScreen({super.key});

  @override
  State<LockerControlScreen> createState() => _LockerControlScreenState();
}

class _LockerControlScreenState extends State<LockerControlScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final BluetoothService _bluetoothService = BluetoothService.instance;
  
  bool _isConnected = false;
  List<LockerStatus> _lockers = [];
  String _lastRFID = '';

  @override
  void initState() {
    super.initState();
    _checkConnectionStatus();
    _loadLockerStatus();
    _listenForData();
  }

  void _checkConnectionStatus() {
    _bluetoothService.connectionStatus.listen((isConnected) {
      if (mounted) {
        setState(() => _isConnected = isConnected);
      }
    });
  }

  void _loadLockerStatus() {
    // TODO: Load actual locker status from Firestore
    // Mock data for now
    setState(() {
      _lockers = [
        LockerStatus(id: '1', name: 'Locker A', isOpen: false, isOccupied: false),
        LockerStatus(id: '2', name: 'Locker B', isOpen: false, isOccupied: true),
        LockerStatus(id: '3', name: 'Locker C', isOpen: true, isOccupied: false),
        LockerStatus(id: '4', name: 'Locker D', isOpen: false, isOccupied: false),
      ];
    });
  }

  void _listenForData() {
    _bluetoothService.dataStream.listen((data) {
      if (mounted) {
        _parseArduinoData(data);
      }
    });
  }

  void _parseArduinoData(String data) {
    // Parse incoming data from Arduino
    if (data.startsWith(ArduinoCommands.LOCKER_STATUS)) {
      _updateLockerStatus(data);
    } else if (data.startsWith(ArduinoCommands.RFID_READ)) {
      _handleRFIDRead(data);
    } else if (data.startsWith(ArduinoCommands.ERROR)) {
      _handleError(data);
    }
  }

  void _updateLockerStatus(String data) {
    // TODO: Parse and update locker status
    debugPrint('Locker status update: $data');
  }

  void _handleRFIDRead(String data) {
    final rfid = data.substring(ArduinoCommands.RFID_READ.length);
    setState(() => _lastRFID = rfid);
    debugPrint('RFID read: $rfid');
  }

  void _handleError(String data) {
    final error = data.substring(ArduinoCommands.ERROR.length);
    debugPrint('Arduino error: $error');
    // TODO: Show error dialog or snackbar
  }

  Future<void> _toggleLocker(String lockerId) async {
    if (!_isConnected) {
      _showConnectionError();
      return;
    }

    final locker = _lockers.firstWhere((l) => l.id == lockerId);
    final command = locker.isOpen 
        ? '${ArduinoCommands.CLOSE_LOCKER}$lockerId'
        : '${ArduinoCommands.OPEN_LOCKER}$lockerId';

    final success = await _bluetoothService.sendCommand(command);
    if (success) {
      setState(() {
        final index = _lockers.indexWhere((l) => l.id == lockerId);
        _lockers[index] = locker.copyWith(isOpen: !locker.isOpen);
      });
    }
  }

  void _showConnectionError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please connect to hardware first'),
        backgroundColor: AppColors.lockerOccupied,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.bodyDark,
      endDrawer: const MenuDrawer(),
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildConnectionStatus(),
                  const SizedBox(height: 24),
                  _buildLockersGrid(),
                  const SizedBox(height: 24),
                  _buildRFIDSection(),
                ],
              ),
            ),
          ),
          _buildBottomNav(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 20, 16),
      decoration: const BoxDecoration(color: AppColors.headerBlue),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: AppColors.bodyDark, size: 22),
            ),
            const SizedBox(width: 16),
            Text(
              'Locker Control',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.bodyDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionStatus() {
    return GlassCard(
      child: Row(
        children: [
          Icon(
            _isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
            color: _isConnected ? AppColors.lockerAvailable : AppColors.lockerOccupied,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isConnected ? 'Connected to Hardware' : 'Hardware Disconnected',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                if (_isConnected)
                  Text(
                    'Arduino Uno Ready',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockersGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Locker Control',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.85,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: _lockers.length,
          itemBuilder: (context, index) {
            final locker = _lockers[index];
            return _buildLockerCard(locker);
          },
        ),
      ],
    );
  }

  Widget _buildLockerCard(LockerStatus locker) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                locker.name,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: locker.isOpen 
                      ? AppColors.lockerAvailable 
                      : locker.isOccupied 
                          ? AppColors.lockerOccupied 
                          : AppColors.lockerReserved,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  locker.isOpen 
                      ? 'OPEN' 
                      : locker.isOccupied 
                          ? 'OCCUPIED' 
                          : 'AVAILABLE',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _isConnected ? () => _toggleLocker(locker.id) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: locker.isOpen ? AppColors.lockerOccupied : AppColors.lockerAvailable,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    locker.isOpen ? 'Close Locker' : 'Open Locker',
                    style: GoogleFonts.poppins(fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (locker.isOccupied && !locker.isOpen)
                ElevatedButton(
                  onPressed: _isConnected ? () => _toggleLocker(locker.id) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    'Force Open',
                    style: GoogleFonts.poppins(fontSize: 14),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRFIDSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RFID Scanner',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.glassBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.nfc,
                  size: 48,
                  color: _lastRFID.isNotEmpty ? AppColors.lockerAvailable : Colors.white54,
                ),
                const SizedBox(height: 12),
                Text(
                  _lastRFID.isNotEmpty 
                      ? 'Last RFID: $_lastRFID'
                      : 'Waiting for RFID scan...',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _isConnected ? _scanRFID : null,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(
                    'Scan RFID',
                    style: GoogleFonts.poppins(fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondaryBlue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _scanRFID() async {
    if (!_isConnected) {
      _showConnectionError();
      return;
    }

    final success = await _bluetoothService.sendCommand(ArduinoCommands.READ_RFID);
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to scan RFID'),
          backgroundColor: AppColors.lockerOccupied,
        ),
      );
    }
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      height: 70,
      decoration: const BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildNavItem(Icons.home_outlined, 'Home', false),
          _buildNavItem(Icons.lock_outline, 'Lockers', false),
          _buildNavItem(Icons.settings_remote, 'Control', true),
          _buildNavItem(Icons.person_outline, 'Profile', false),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool isActive) {
    return GestureDetector(
      onTap: () {
        // TODO: Navigate to respective screens
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isActive ? AppColors.bodyDark : AppColors.bodyDark.withValues(alpha: 0.6),
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: isActive ? AppColors.bodyDark : AppColors.bodyDark.withValues(alpha: 0.6),
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class LockerStatus {
  final String id;
  final String name;
  final bool isOpen;
  final bool isOccupied;

  LockerStatus({
    required this.id,
    required this.name,
    required this.isOpen,
    required this.isOccupied,
  });

  LockerStatus copyWith({
    bool? isOpen,
    bool? isOccupied,
  }) {
    return LockerStatus(
      id: id,
      name: name,
      isOpen: isOpen ?? this.isOpen,
      isOccupied: isOccupied ?? this.isOccupied,
    );
  }
}
