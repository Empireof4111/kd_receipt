import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final expired = await ExpiryManager.isExpired();
  runApp(MyApp(expired: expired));
}

class MyApp extends StatelessWidget {
  final bool expired;
  const MyApp({super.key, required this.expired});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Receipt Generator',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: expired ? const ExpiredPage() : const ReceiptPage(),
    );
  }
}

class ExpiryManager {
  static const _installDateKey = 'install_date';
  static const _deviceIdKey = 'device_id';
  static const _expiryDays = 1;

  static Future<bool> isExpired() async {
    final prefs = await SharedPreferences.getInstance();
    final deviceInfo = DeviceInfoPlugin();
    final androidInfo = await deviceInfo.androidInfo;
    final deviceId = androidInfo.id ?? "unknown";

    // Check if device ID matches
    final storedDeviceId = prefs.getString(_deviceIdKey);
    if (storedDeviceId != null && storedDeviceId != deviceId) {
      // App was copied to another device
      return true;
    }

    // Store device ID if not already stored
    if (storedDeviceId == null) {
      await prefs.setString(_deviceIdKey, deviceId);
    }

    // Get or set install date
    String? installDateStr = prefs.getString(_installDateKey);
    DateTime installDate;
    if (installDateStr == null) {
      installDate = DateTime.now();
      await prefs.setString(_installDateKey, installDate.toIso8601String());
    } else {
      installDate = DateTime.parse(installDateStr);
    }

    // Check expiry
    final now = DateTime.now();
    final expired = now.difference(installDate).inDays >= _expiryDays;
    return expired;
  }
}

class ExpiredPage extends StatelessWidget {
  const ExpiredPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          'This app has expired.',
          style: TextStyle(fontSize: 24, color: Colors.red),
        ),
      ),
    );
  }
}

class ReceiptPage extends StatefulWidget {
  const ReceiptPage({super.key});
  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  final _formKey = GlobalKey<FormState>();
  final _agentController = TextEditingController();
  final _descController = TextEditingController();
  final _amountController = TextEditingController();

  String? agent, desc, amount;
  String? referenceNumber, formattedTime;
  bool showReceipt = false;

  BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;

  void _generateReceipt() {
    setState(() {
      agent = _agentController.text;
      desc = _descController.text;
      amount = _amountController.text;
      referenceNumber = DateTime.now().millisecondsSinceEpoch.toString().padRight(18, '0').substring(0, 18);
      formattedTime = DateFormat('HH:mm:ss').format(DateTime.now());
      showReceipt = true;
    });
  }

  void _printReceipt() async {
    List<BluetoothDevice> devices = await bluetooth.getBondedDevices();
    if (devices.isNotEmpty) {
      await bluetooth.connect(devices.first);
      bluetooth.printNewLine();
      bluetooth.printCustom("*******************************", 0, 1);
      bluetooth.printCustom("OSOFT INTEGRATED RESOURCES LTD", 0, 1);
      bluetooth.printCustom("--------------------------------", 0, 1);
      bluetooth.printCustom("KADUNA STATE INTERNAL REVENUE SERVICE(KADIRS) KADUNA MINNERS", 1, 1);
      bluetooth.printCustom("--------------------------------", 0, 1);
      bluetooth.printCustom("REFERENCE:$referenceNumber", 0, 1);
      bluetooth.printCustom("DATE:${DateFormat('dd/MM/yyyy').format(DateTime.now())} $formattedTime", 0, 1);
      bluetooth.printCustom("AGENT NAME: $agent", 0, 1);
      bluetooth.printCustom("--------------------------------", 0, 1);
      bluetooth.printCustom("PAYMENT RECEIPT FOR TAX PAYER", 1, 1);
      bluetooth.printCustom("--------------------------------", 0, 1);
      bluetooth.printCustom("PAYER ID", 0, 1);
      bluetooth.printCustom("PAYMENT: $desc", 0, 1);
      bluetooth.printCustom("--------------------------------", 0, 1);
      bluetooth.printCustom("AMOUNT: N$amount", 1, 1);
      bluetooth.printNewLine();
      bluetooth.printCustom("--------------------------------", 0, 1);
      bluetooth.printCustom("Thank you for making payment!", 0, 1);
      bluetooth.printCustom("*******************************!", 0, 1);
      bluetooth.printCustom("POWERED BY OSOFTPAY", 0, 1);
      bluetooth.printNewLine();
      bluetooth.printNewLine();
      bluetooth.printNewLine();
      bluetooth.printNewLine();
      bluetooth.printNewLine();
      bluetooth.disconnect();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Receipt Generator')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: showReceipt
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Text("************************")),
                  Center(child: Text("OSOFT INTEGRATED RESOURCES LTD")),
                  Divider(),
                  Center(child: Text("KADUNA STATE INTERNAL REVENUE SERVICE(KADIRS) KADUNA MINNERS")),
                  Divider(),
                  Text("REFERENCE: $referenceNumber"),
                  Text("DATE: ${DateFormat('dd/MM/yyyy').format(DateTime.now())} $formattedTime"),
                  Text("AGENT NAME: $agent"),
                  Divider(),
                  Center(child: Text("PAYMENT RECEIPT FOR TAX PAYER")),
                  Divider(),
                  Text("PAYER ID"),
                  Text("PAYMENT: $desc"),
                  Divider(),
                  Text("AMOUNT: N$amount"),
                  Divider(),
                  Center(child: Text("Thank you for making payment!")),
                  Center(child: Text("************************")),
                  Center(child: Text("POWERED BY OSOFTPAY")),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _printReceipt,
                    child: const Text('Print Receipt'),
                  ),
                  ElevatedButton(
                    onPressed: () => setState(() => showReceipt = false),
                    child: const Text('Back'),
                  ),
                ],
              )
            : Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _agentController,
                      decoration: const InputDecoration(labelText: 'AGENT NAME'),
                      validator: (v) => v == null || v.isEmpty ? 'Enter agent name' : null,
                    ),
                    TextFormField(
                      controller: _descController,
                      decoration: const InputDecoration(labelText: 'PAYMENT DESCRIPTION'),
                      validator: (v) => v == null || v.isEmpty ? 'Enter payment description' : null,
                    ),
                    TextFormField(
                      controller: _amountController,
                      decoration: const InputDecoration(labelText: 'AMOUNT'),
                      keyboardType: TextInputType.number,
                      validator: (v) => v == null || v.isEmpty ? 'Enter amount' : null,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          _generateReceipt();
                        }
                      },
                      child: const Text('Generate Receipt'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
