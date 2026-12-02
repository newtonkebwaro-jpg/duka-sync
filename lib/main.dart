import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const DukaSyncApp());
}

class DukaSyncApp extends StatelessWidget {
  const DukaSyncApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Duka Sync',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class Product {
  String name;
  double price;
  double costPrice;
  int stock;
  DateTime? expiry;
  Product({required this.name, required this.price, required this.costPrice, required this.stock, this.expiry});
  double get profitPerItem => price - costPrice;
  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'costPrice': costPrice,
        'stock': stock,
        'expiry': expiry?.toIso8601String(),
      };
  factory Product.fromJson(Map<String, dynamic> json) => Product(
        name: json['name'],
        price: (json['price'] as num).toDouble(),
        costPrice: json['costPrice'] != null ? (json['costPrice'] as num).toDouble() : (json['price'] as num).toDouble() * 0.8,
        stock: json['stock'],
        expiry: json['expiry'] != null ? DateTime.parse(json['expiry']) : null,
      );
}

class Sale {
  String productName;
  int qty;
  double total;
  double profit;
  DateTime date;
  Sale({required this.productName, required this.qty, required this.total, required this.profit, required this.date});
  Map<String, dynamic> toJson() => {
        'productName': productName,
        'qty': qty,
        'total': total,
        'profit': profit,
        'date': date.toIso8601String(),
      };
  factory Sale.fromJson(Map<String, dynamic> json) => Sale(
        productName: json['productName'],
        qty: json['qty'],
        total: (json['total'] as num).toDouble(),
        profit: json['profit'] != null ? (json['profit'] as num).toDouble() : (json['total'] as num).toDouble() * 0.2,
        date: DateTime.parse(json['date']),
      );
  String get display => '$productName x$qty - KSh ${total.toStringAsFixed(0)}';
  bool get isToday {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }
}

class Debt {
  String customerName;
  String productName;
  int qty;
  double total;
  double profit;
  DateTime date;
  Debt({required this.customerName, required this.productName, required this.qty, required this.total, required this.profit, required this.date});
  Map<String, dynamic> toJson() => {
        'customerName': customerName,
        'productName': productName,
        'qty': qty,
        'total': total,
        'profit': profit,
        'date': date.toIso8601String(),
      };
  factory Debt.fromJson(Map<String, dynamic> json) => Debt(
        customerName: json['customerName'],
        productName: json['productName'],
        qty: json['qty'],
        total: (json['total'] as num).toDouble(),
        profit: json['profit'] != null ? (json['profit'] as num).toDouble() : (json['total'] as num).toDouble() * 0.2,
        date: DateTime.parse(json['date']),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Product> products = [];
  double totalSales = 0;
  double totalProfit = 0;
  int totalSalesCount = 0;
  List<Sale> salesList = [];
  List<Debt> debtsList = [];
  bool isLoading = true;
  String shopName = '';
  bool showSetup = false;
  String setupNameText = '';

  double get totalOwed {
    double sum = 0;
    for (var d in debtsList) {
      sum += d.total;
    }
    return sum;
  }

  double get profitMargin {
    if (totalSales == 0) return 0;
    return (totalProfit / totalSales) * 100;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    shopName = prefs.getString('shopName') ?? '';
    if (shopName.isEmpty) {
      showSetup = true;
    }
    final productsString = prefs.getString('products');
    if (productsString != null) {
      final List decoded = jsonDecode(productsString);
      products = decoded.map((e) => Product.fromJson(e)).toList();
      totalSales = prefs.getDouble('totalSales') ?? 0;
      totalProfit = prefs.getDouble('totalProfit') ?? 0;
      // If old app had no profit saved, calculate it from sales
      if (totalProfit == 0 && prefs.getString('sales') != null) {
        // will be calculated after sales loaded
      }
      totalSalesCount = prefs.getInt('totalSalesCount') ?? 0;
      final salesString = prefs.getString('sales');
      if (salesString != null) {
        final List sDecoded = jsonDecode(salesString);
        salesList = sDecoded.map((e) => Sale.fromJson(e)).toList();
        if (totalProfit == 0 && salesList.isNotEmpty) {
          double sum = 0;
          for (var s in salesList) {
            sum += s.profit;
          }
          totalProfit = sum;
        }
      }
      final debtsString = prefs.getString('debts');
      if (debtsString != null) {
        final List dDecoded = jsonDecode(debtsString);
        debtsList = dDecoded.map((e) => Debt.fromJson(e)).toList();
      }
    } else {
      products = [
        Product(name: 'Milk', price: 60, costPrice: 50, stock: 20, expiry: DateTime.now().add(const Duration(days: 3))),
        Product(name: 'Bread', price: 70, costPrice: 55, stock: 15, expiry: DateTime.now().add(const Duration(days: 2))),
        Product(name: 'Sugar 1kg', price: 180, costPrice: 150, stock: 10, expiry: DateTime.now().add(const Duration(days: 365))),
        Product(name: 'Eggs', price: 30, costPrice: 22, stock: 30, expiry: DateTime.now().add(const Duration(days: 14))),
      ];
      totalSales = 12500;
      totalProfit = 2500;
      totalSalesCount = 18;
    }
    setState(() => isLoading = false);
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('shopName', shopName);
    await prefs.setString('products', jsonEncode(products.map((p) => p.toJson()).toList()));
    await prefs.setDouble('totalSales', totalSales);
    await prefs.setDouble('totalProfit', totalProfit);
    await prefs.setInt('totalSalesCount', totalSalesCount);
    await prefs.setString('sales', jsonEncode(salesList.map((s) => s.toJson()).toList()));
    await prefs.setString('debts', jsonEncode(debtsList.map((d) => d.toJson()).toList()));
  }

  Map<String, dynamic>? _getBestseller(List<Sale> sales) {
    if (sales.isEmpty) return null;
    final Map<String, int> qtyMap = {};
    final Map<String, double> revMap = {};
    for (var s in sales) {
      qtyMap[s.productName] = (qtyMap[s.productName] ?? 0) + s.qty;
      revMap[s.productName] = (revMap[s.productName] ?? 0) + s.total;
    }
    String bestName = '';
    int bestQty = 0;
    qtyMap.forEach((name, qty) {
      if (qty > bestQty) {
        bestQty = qty;
        bestName = name;
      }
    });
    return {'name': bestName, 'qty': bestQty, 'revenue': revMap[bestName] ?? 0};
  }

  List<Map<String, dynamic>> _getTop3(List<Sale> sales) {
    final Map<String, int> qtyMap = {};
    final Map<String, double> revMap = {};
    for (var s in sales) {
      qtyMap[s.productName] = (qtyMap[s.productName] ?? 0) + s.qty;
      revMap[s.productName] = (revMap[s.productName] ?? 0) + s.total;
    }
    final list = qtyMap.entries.map((e) => {'name': e.key, 'qty': e.value, 'revenue': revMap[e.key] ?? 0}).toList();
    list.sort((a, b) => (b['qty'] as int).compareTo(a['qty'] as int));
    return list.take(3).toList();
  }

  void _addDebt() {
    String customerName = '';
    Product? selected = products.isNotEmpty ? products.first : null;
    int selectedQty = 1;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            double total = selected == null ? 0 : selected!.price * selectedQty;
            double profit = selected == null ? 0 : selected!.profitPerItem * selectedQty;
            return AlertDialog(
              title: const Text('Add Debt - Watu Wanadai'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(labelText: 'Customer name', hintText: 'e.g. Mama Njeri', prefixIcon: Icon(Icons.person)),
                      onChanged: (v) => customerName = v,
                    ),
                    const SizedBox(height: 12),
                    DropdownButton<Product>(
                      isExpanded: true,
                      value: selected,
                      items: products.map((p) => DropdownMenuItem(value: p, child: Text('${p.name} - KSh ${p.price.toStringAsFixed(0)} (Stock: ${p.stock})'))).toList(),
                      onChanged: (v) => setDialogState(() {
                        selected = v;
                        selectedQty = 1;
                      }),
                    ),
                    const SizedBox(height: 12),
                    const Text('Quantity', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [1, 2, 3, 4, 5, 6].map((q) {
                        final isSel = selectedQty == q;
                        return ChoiceChip(
                          label: Text('$q'),
                          selected: isSel,
                          selectedColor: Colors.orange,
                          labelStyle: TextStyle(color: isSel ? Colors.white : Colors.black, fontWeight: FontWeight.bold),
                          onSelected: (_) => setDialogState(() => selectedQty = q),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            if (selectedQty > 1) setDialogState(() => selectedQty--);
                          },
                          icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                        ),
                        Text('$selectedQty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        IconButton(
                          onPressed: () => setDialogState(() => selectedQty++),
                          icon: const Icon(Icons.add_circle_outline, color: Colors.green),
                        ),
                        const Text('More than 6?', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(10)),
                      child: Text(
                        customerName.isEmpty ? 'Total Owed: KSh ${total.toStringAsFixed(0)} - Profit when paid: KSh ${profit.toStringAsFixed(0)}' : '$customerName owes: KSh ${total.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Stock will go down now. Sales + Profit will increase only when they PAY.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    if (selected == null) return;
                    if (customerName.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter customer name'), backgroundColor: Colors.red));
                      return;
                    }
                    if (selected!.stock < selectedQty) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Not enough stock! Only ${selected!.stock} left'), backgroundColor: Colors.red));
                      return;
                    }
                    Navigator.pop(context);
                    setState(() {
                      selected!.stock -= selectedQty;
                      debtsList.insert(0, Debt(customerName: customerName.trim(), productName: selected!.name, qty: selectedQty, total: total, profit: profit, date: DateTime.now()));
                    });
                    _saveData();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${customerName.trim()} now owes KSh ${total.toStringAsFixed(0)}'), backgroundColor: Colors.orange));
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
                  child: const Text('Save Debt'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _markDebtPaid(Debt debt) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Has Paid?'),
        content: Text('${debt.customerName} has paid KSh ${debt.total.toStringAsFixed(0)} for ${debt.productName} x${debt.qty}?\n\nThis will add KSh ${debt.total.toStringAsFixed(0)} to Sales and KSh ${debt.profit.toStringAsFixed(0)} to Profit.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Not Yet')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                debtsList.remove(debt);
                totalSales += debt.total;
                totalProfit += debt.profit;
                totalSalesCount += debt.qty;
                salesList.insert(0, Sale(productName: debt.productName, qty: debt.qty, total: debt.total, profit: debt.profit, date: DateTime.now()));
              });
              _saveData();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${debt.customerName} paid! Profit +KSh ${debt.profit.toStringAsFixed(0)}'), backgroundColor: Colors.green));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text('Yes, Paid!'),
          ),
        ],
      ),
    );
  }

  void _deleteDebt(Debt debt) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete This Debt?'),
        content: Text('Delete "${debt.customerName} owes KSh ${debt.total.toStringAsFixed(0)}"?\n\nStock will be returned.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('No')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                debtsList.remove(debt);
                for (var p in products) {
                  if (p.name == debt.productName) {
                    p.stock += debt.qty;
                    break;
                  }
                }
              });
              _saveData();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Debt deleted - stock returned')));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Yes, Delete'),
          ),
        ],
      ),
    );
  }

  void _openAllDebts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AllDebtsPage(
          debts: debtsList,
          totalOwed: totalOwed,
          shopName: shopName,
          onPaid: (d) => _markDebtPaid(d),
          onDelete: (d) => _deleteDebt(d),
          formatDate: _formatSaleDate,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  void _showEndOfDayReport() {
    final todaySales = salesList.where((s) => s.isToday).toList();
    final todayTotal = todaySales.fold<double>(0, (sum, s) => sum + s.total);
    final todayProfit = todaySales.fold<double>(0, (sum, s) => sum + s.profit);
    final todayCount = todaySales.fold<int>(0, (sum, s) => sum + s.qty);
    final bestToday = _getBestseller(todaySales);
    final bestEver = _getBestseller(salesList);
    final top3Today = _getTop3(todaySales);
    final lowStock = products.where((p) => p.stock <= 5).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.nightlight_round, color: Colors.orange, size: 28),
                    const SizedBox(width: 8),
                    Expanded(child: Text('End of Day - $shopName', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                  ],
                ),
                Text('Today: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('SALES TODAY', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12)),
                      Text('KSh ${todayTotal.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                      Text('$todayCount items sold - ${todaySales.length} sales', style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                        child: Text('PROFIT TODAY: KSh ${todayProfit.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.orange.shade200)),
                  child: Row(
                    children: [
                      const Icon(Icons.people, color: Colors.orange, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('STILL OWED TO YOU', style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
                            Text('KSh ${totalOwed.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.orange)),
                            Text('${debtsList.length} people owing', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _openAllDebts();
                        },
                        child: const Text('Collect'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (bestToday != null) ...[
                  const Text('Bestseller Today', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.amber.shade200)),
                    child: Row(
                      children: [
                        const CircleAvatar(backgroundColor: Colors.amber, child: Text('🏆', style: TextStyle(fontSize: 18))),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(bestToday['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              Text('${bestToday['qty']} sold today', style: const TextStyle(color: Colors.grey)),
                            ],
                          ),
                        ),
                        Text('KSh ${(bestToday['revenue'] as double).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Top 3 Today', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  ...top3Today.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    final medals = ['🥇', '🥈', '🥉'];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Text(medals[idx], style: const TextStyle(fontSize: 18)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold))),
                          Text('${item['qty']} sold - KSh ${(item['revenue'] as double).toStringAsFixed(0)}', style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                    );
                  }),
                ] else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                    child: const Text('No sales today yet. Sell something and come back!'),
                  ),
                const SizedBox(height: 16),
                if (bestEver != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        const Icon(Icons.star, color: Colors.purple),
                        const SizedBox(width: 8),
                        Expanded(child: Text('All-Time Bestseller: ${bestEver['name']} (${bestEver['qty']} sold ever)', style: const TextStyle(fontWeight: FontWeight.bold))),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                if (lowStock.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Low Stock - Restock Tomorrow!', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        ...lowStock.map((p) => Text('• ${p.name} - Only ${p.stock} left', style: const TextStyle(color: Colors.red))),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
                    child: const Text('All products have good stock!', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                  ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.all(14)),
                    child: const Text('Close Report', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _saveShopName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      shopName = trimmed;
      showSetup = false;
    });
    await _saveData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Karibu, $shopName!')));
    }
  }

  void _editShopName() {
    String tempName = shopName;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Shop Name'),
        content: TextField(
          autofocus: true,
          controller: TextEditingController(text: shopName),
          decoration: const InputDecoration(labelText: 'Shop name', hintText: 'e.g. Mama Njeri Shop'),
          onChanged: (v) => tempName = v,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _saveShopName(tempName);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text('Save Name'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? d) {
    if (d == null) return 'No expiry';
    return '${d.day}/${d.month}/${d.year}';
  }

  String _formatSaleDate(DateTime d) {
    return '${d.day}/${d.month}/${d.year}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  Color _expiryColor(DateTime? d) {
    if (d == null) return Colors.grey;
    final now = DateTime.now();
    if (d.isBefore(now)) return Colors.red;
    if (d.difference(now).inDays <= 7) return Colors.orange;
    return Colors.grey;
  }

  String _expiryLabel(DateTime? d) {
    if (d == null) return 'No expiry';
    final now = DateTime.now();
    if (d.isBefore(now)) return 'EXPIRED!';
    int days = d.difference(now).inDays;
    if (days <= 7) return 'Expires in $days days!';
    return 'Exp: ${_formatDate(d)}';
  }

  Future<DateTime?> _pickDate() async {
    return showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
  }

  void _doSale(Product product, int qty) {
    if (qty <= 0) return;
    if (product.stock < qty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Not enough stock! Only ${product.stock} ${product.name} left'), backgroundColor: Colors.red),
      );
      return;
    }
    double total = product.price * qty;
    double profit = product.profitPerItem * qty;
    setState(() {
      totalSales += total;
      totalProfit += profit;
      totalSalesCount += qty;
      product.stock -= qty;
      salesList.insert(0, Sale(productName: product.name, qty: qty, total: total, profit: profit, date: DateTime.now()));
    });
    _saveData();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sold ${product.name} x$qty = KSh ${total.toStringAsFixed(0)} - Profit KSh ${profit.toStringAsFixed(0)}'), backgroundColor: Colors.green, duration: const Duration(seconds: 2)),
    );
  }

  void _quickSell(Product product) {
    int selectedQty = 1;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            double total = product.price * selectedQty;
            double profit = product.profitPerItem * selectedQty;
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.green.shade50,
                        child: Text(product.name.isNotEmpty ? product.name[0].toUpperCase() : '?', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 22)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(product.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                            Text('Sell KSh ${product.price.toStringAsFixed(0)} - Buy KSh ${product.costPrice.toStringAsFixed(0)} - Stock: ${product.stock}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            Text('Profit per item: KSh ${product.profitPerItem.toStringAsFixed(0)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Align(alignment: Alignment.centerLeft, child: Text('How many?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [1, 2, 3, 4, 5, 6].map((q) {
                      final isSelected = selectedQty == q;
                      return GestureDetector(
                        onTap: () => setSheetState(() => selectedQty = q),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.green : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: isSelected ? Colors.green : Colors.grey.shade300),
                          ),
                          child: Center(
                            child: Text('$q', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () {
                          if (selectedQty > 1) setSheetState(() => selectedQty--);
                        },
                        icon: const Icon(Icons.remove_circle, color: Colors.red, size: 32),
                      ),
                      Text('$selectedQty', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      IconButton(
                        onPressed: () => setSheetState(() => selectedQty++),
                        icon: const Icon(Icons.add_circle, color: Colors.green, size: 32),
                      ),
                      const SizedBox(width: 8),
                      const Text('Need more than 6? Use + / -', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${product.name} x$selectedQty', style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('KSh ${total.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Your Profit:', style: TextStyle(color: Colors.grey)),
                            Text('KSh ${profit.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _doSale(product, selectedQty);
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.all(16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text('Sell - KSh ${total.toStringAsFixed(0)} - Profit ${profit.toStringAsFixed(0)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _addDebtForProduct(product, selectedQty);
                      },
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(14), side: const BorderSide(color: Colors.orange), foregroundColor: Colors.orange),
                      child: const Text('Give On Credit - Watu Wanadai', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _addDebtForProduct(Product product, int qty) {
    String customerName = '';
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Give ${product.name} On Credit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(autofocus: true, decoration: const InputDecoration(labelText: 'Customer name', hintText: 'e.g. Mama Njeri'), onChanged: (v) => customerName = v),
            const SizedBox(height: 12),
            Text('${product.name} x$qty = KSh ${(product.price * qty).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text('Profit when paid: KSh ${(product.profitPerItem * qty).toStringAsFixed(0)}', style: const TextStyle(color: Colors.green)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (customerName.trim().isEmpty) return;
              if (product.stock < qty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Not enough stock'), backgroundColor: Colors.red));
                return;
              }
              Navigator.pop(context);
              setState(() {
                product.stock -= qty;
                debtsList.insert(0, Debt(customerName: customerName.trim(), productName: product.name, qty: qty, total: product.price * qty, profit: product.profitPerItem * qty, date: DateTime.now()));
              });
              _saveData();
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${customerName.trim()} now owes KSh ${(product.price * qty).toStringAsFixed(0)}'), backgroundColor: Colors.orange));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
            child: const Text('Save Debt'),
          ),
        ],
      ),
    );
  }

  void _addSale() {
    Product? selected = products.isNotEmpty ? products.first : null;
    int selectedQty = 1;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            double total = selected == null ? 0 : selected!.price * selectedQty;
            double profit = selected == null ? 0 : selected!.profitPerItem * selectedQty;
            return AlertDialog(
              title: const Text('Add Sale'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButton<Product>(
                      isExpanded: true,
                      value: selected,
                      items: products.map((p) => DropdownMenuItem(value: p, child: Text('${p.name} - KSh ${p.price.toStringAsFixed(0)} (Stock: ${p.stock})'))).toList(),
                      onChanged: (v) => setDialogState(() {
                        selected = v;
                        selectedQty = 1;
                      }),
                    ),
                    const SizedBox(height: 16),
                    const Text('Quantity', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [1, 2, 3, 4, 5, 6].map((q) {
                        final isSel = selectedQty == q;
                        return ChoiceChip(
                          label: Text('$q'),
                          selected: isSel,
                          selectedColor: Colors.green,
                          labelStyle: TextStyle(color: isSel ? Colors.white : Colors.black, fontWeight: FontWeight.bold),
                          onSelected: (_) => setDialogState(() => selectedQty = q),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            if (selectedQty > 1) setDialogState(() => selectedQty--);
                          },
                          icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                        ),
                        Text('$selectedQty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        IconButton(
                          onPressed: () => setDialogState(() => selectedQty++),
                          icon: const Icon(Icons.add_circle_outline, color: Colors.green),
                        ),
                        const Text('More than 6?', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Total: KSh ${total.toStringAsFixed(0)} - Profit: KSh ${profit.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    if (selected == null) return;
                    Navigator.pop(context);
                    _doSale(selected!, selectedQty);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  child: const Text('Save Sale'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addProduct() {
    String name = '';
    String priceText = '';
    String costText = '';
    String stockText = '';
    DateTime? expiry;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            double price = double.tryParse(priceText) ?? 0;
            double cost = double.tryParse(costText) ?? 0;
            double profitPreview = price - cost;
            return AlertDialog(
              title: const Text('Add Product'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(decoration: const InputDecoration(labelText: 'Product name e.g. Soap'), onChanged: (v) => name = v),
                    TextField(decoration: const InputDecoration(labelText: 'Buying Price (Cost) e.g. 90 - What YOU paid'), keyboardType: TextInputType.number, onChanged: (v) => setDialogState(() => costText = v)),
                    TextField(decoration: const InputDecoration(labelText: 'Selling Price e.g. 120 - What CUSTOMER pays'), keyboardType: TextInputType.number, onChanged: (v) => setDialogState(() => priceText = v)),
                    TextField(decoration: const InputDecoration(labelText: 'Stock e.g. 20'), keyboardType: TextInputType.number, onChanged: (v) => stockText = v),
                    const SizedBox(height: 12),
                    if (price > 0 && cost > 0)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: profitPreview >= 0 ? Colors.green.shade50 : Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          profitPreview >= 0 ? 'Profit per item: KSh ${profitPreview.toStringAsFixed(0)} - Good!' : 'WARNING: You will LOSE KSh ${(-profitPreview).toStringAsFixed(0)} per item! Selling price is less than cost!',
                          style: TextStyle(color: profitPreview >= 0 ? Colors.green : Colors.red, fontWeight: FontWeight.bold),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: Text(expiry == null ? 'No expiry date' : 'Expiry: ${_formatDate(expiry)}')),
                        TextButton(
                          onPressed: () async {
                            final picked = await _pickDate();
                            if (picked != null) setDialogState(() => expiry = picked);
                          },
                          child: const Text('Pick Date'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    double p = double.tryParse(priceText) ?? 0;
                    double c = double.tryParse(costText) ?? 0;
                    int stock = int.tryParse(stockText) ?? 0;
                    if (name.isNotEmpty && p > 0) {
                      setState(() => products.add(Product(name: name, price: p, costPrice: c, stock: stock, expiry: expiry)));
                      _saveData();
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Save Product'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editProduct(Product product) {
    String name = product.name;
    String priceText = product.price.toStringAsFixed(0);
    String costText = product.costPrice.toStringAsFixed(0);
    String stockText = product.stock.toString();
    DateTime? expiry = product.expiry;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            double price = double.tryParse(priceText) ?? product.price;
            double cost = double.tryParse(costText) ?? product.costPrice;
            double profitPreview = price - cost;
            return AlertDialog(
              title: Text('Edit - ${product.name}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(decoration: const InputDecoration(labelText: 'Product name'), controller: TextEditingController(text: name), onChanged: (v) => name = v),
                    TextField(decoration: const InputDecoration(labelText: 'Buying Price (Cost) - What YOU paid'), keyboardType: TextInputType.number, controller: TextEditingController(text: costText), onChanged: (v) => setDialogState(() => costText = v)),
                    TextField(decoration: const InputDecoration(labelText: 'Selling Price - What CUSTOMER pays'), keyboardType: TextInputType.number, controller: TextEditingController(text: priceText), onChanged: (v) => setDialogState(() => priceText = v)),
                    TextField(decoration: const InputDecoration(labelText: 'Stock'), keyboardType: TextInputType.number, controller: TextEditingController(text: stockText), onChanged: (v) => stockText = v),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: profitPreview >= 0 ? Colors.green.shade50 : Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
                      child: Text('Profit per item: KSh ${profitPreview.toStringAsFixed(0)}', style: TextStyle(color: profitPreview >= 0 ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: Text(expiry == null ? 'No expiry date' : 'Expiry: ${_formatDate(expiry)}')),
                        TextButton(
                          onPressed: () async {
                            final picked = await _pickDate();
                            if (picked != null) setDialogState(() => expiry = picked);
                          },
                          child: const Text('Pick Date'),
                        ),
                        if (expiry != null)
                          TextButton(onPressed: () => setDialogState(() => expiry = null), child: const Text('Clear', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _confirmDeleteProduct(product);
                  },
                  child: const Text('Delete Product', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ),
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    double p = double.tryParse(priceText) ?? product.price;
                    double c = double.tryParse(costText) ?? product.costPrice;
                    int stock = int.tryParse(stockText) ?? product.stock;
                    if (name.isNotEmpty && p > 0) {
                      setState(() {
                        product.name = name;
                        product.price = p;
                        product.costPrice = c;
                        product.stock = stock;
                        product.expiry = expiry;
                      });
                      _saveData();
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product updated!')));
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteProduct(Product product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product?'),
        content: Text('Are you sure you want to delete "${product.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('No, Keep It')),
          ElevatedButton(
            onPressed: () {
              setState(() => products.remove(product));
              _saveData();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${product.name} deleted')));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Yes, Delete'),
          ),
        ],
      ),
    );
  }

  void _addStock(Product product) {
    String qtyText = '';
    DateTime? newExpiry = product.expiry;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Add Stock - ${product.name}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Current stock: ${product.stock}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('Current expiry: ${_formatDate(product.expiry)}'),
                    const SizedBox(height: 12),
                    TextField(decoration: const InputDecoration(labelText: 'How many did you add? e.g. 10'), keyboardType: TextInputType.number, autofocus: true, onChanged: (v) => qtyText = v),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: Text(newExpiry == null ? 'New expiry: None' : 'New expiry: ${_formatDate(newExpiry)}')),
                        TextButton(
                          onPressed: () async {
                            final picked = await _pickDate();
                            if (picked != null) setDialogState(() => newExpiry = picked);
                          },
                          child: const Text('Pick Date'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    int qty = int.tryParse(qtyText) ?? 0;
                    if (qty > 0) {
                      setState(() {
                        product.stock += qty;
                        product.expiry = newExpiry;
                      });
                      _saveData();
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Added $qty ${product.name}. New stock: ${product.stock}')));
                    }
                  },
                  child: const Text('Add Stock'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteSale(Sale sale) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete This Sale?'),
        content: Text('Delete "${sale.display}"?\n\nThis will remove KSh ${sale.total.toStringAsFixed(0)} Sales and KSh ${sale.profit.toStringAsFixed(0)} Profit, and give back ${sale.qty} ${sale.productName} to stock'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('No, Keep It')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                salesList.remove(sale);
                totalSales -= sale.total;
                if (totalSales < 0) totalSales = 0;
                totalProfit -= sale.profit;
                if (totalProfit < 0) totalProfit = 0;
                totalSalesCount -= sale.qty;
                if (totalSalesCount < 0) totalSalesCount = 0;
                for (var p in products) {
                  if (p.name == sale.productName) {
                    p.stock += sale.qty;
                    break;
                  }
                }
              });
              _saveData();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sale deleted - stock + profit fixed!')));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Yes, Delete Sale'),
          ),
        ],
      ),
    );
  }

  void _openAllSales() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AllSalesPage(
          sales: salesList,
          totalSales: totalSales,
          totalProfit: totalProfit,
          totalCount: totalSalesCount,
          shopName: shopName,
          onDelete: (sale) => _confirmDeleteSale(sale),
          formatDate: _formatSaleDate,
        ),
      ),
    );
    setState(() {});
  }

  Widget _buildSetupScreen() {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1B8A3D), Color(0xFF0F5C26)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.store, size: 70, color: Colors.green),
                ),
                const SizedBox(height: 20),
                const Text('Karibu to', style: TextStyle(color: Colors.white70, fontSize: 18)),
                const Text('Duka Sync', style: TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text(
                  'Your shop, in your pocket.\nTrack sales, stock & expiry - easily.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Let’s personalise your shop', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Text('What is the name of your shop?', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 16),
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'e.g. Mama Njeri Shop',
                          prefixIcon: const Icon(Icons.storefront, color: Colors.green),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                        onChanged: (v) => setupNameText = v,
                        onSubmitted: (v) => _saveShopName(v),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => _saveShopName(setupNameText),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Open My Duka', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Center(
                        child: Text('You can change this anytime from your dashboard.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (showSetup) {
      return _buildSetupScreen();
    }
    final recent = salesList.take(5).toList();
    final todaySales = salesList.where((s) => s.isToday).toList();
    final bestToday = _getBestseller(todaySales);
    final bestEver = _getBestseller(salesList);

    return Scaffold(
      appBar: AppBar(
        title: Text(shopName.isEmpty ? 'Duka Sync' : shopName),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _editShopName, icon: const Icon(Icons.edit)),
          IconButton(onPressed: _openAllSales, icon: const Icon(Icons.receipt_long)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Karibu, $shopName!', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('Tap SELL on any product to sell fast', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.green.shade100)),
            child: Row(
              children: [
                Container(padding: const EdgeInsets.all(12), decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle), child: const Icon(Icons.attach_money, color: Colors.white, size: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Sales', style: TextStyle(color: Colors.grey)),
                      Text('KSh ${totalSales.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      Text('$totalSalesCount items sold - ${salesList.length} sales', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                TextButton(onPressed: _openAllSales, child: const Text('View All')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // PROFIT CARD - NEW
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.teal.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.teal.shade200)),
            child: Row(
              children: [
                Container(padding: const EdgeInsets.all(12), decoration: const BoxDecoration(color: Colors.teal, shape: BoxShape.circle), child: const Icon(Icons.trending_up, color: Colors.white, size: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('YOUR PROFIT - MONEY YOU KEEP', style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
                      Text('KSh ${totalProfit.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
                      Text('Margin: ${profitMargin.toStringAsFixed(1)}% of sales is profit', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: totalOwed > 0 ? Colors.orange.shade50 : Colors.grey.shade100, borderRadius: BorderRadius.circular(16), border: Border.all(color: totalOwed > 0 ? Colors.orange.shade200 : Colors.grey.shade300)),
            child: Row(
              children: [
                Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: totalOwed > 0 ? Colors.orange : Colors.grey, shape: BoxShape.circle), child: const Icon(Icons.people, color: Colors.white, size: 26)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('PEOPLE OWING YOU', style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
                      Text('KSh ${totalOwed.toStringAsFixed(0)}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: totalOwed > 0 ? Colors.orange.shade800 : Colors.grey)),
                      Text(debtsList.isEmpty ? 'No one owes you - Good!' : '${debtsList.length} people owe you - Go collect!', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                TextButton(onPressed: _openAllDebts, child: const Text('View Debts')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.amber.shade200)),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(padding: const EdgeInsets.all(10), decoration: const BoxDecoration(color: Colors.amber, shape: BoxShape.circle), child: const Text('🏆', style: TextStyle(fontSize: 20))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('BESTSELLER TODAY', style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text(bestToday == null ? 'No sales today yet' : '${bestToday['name']} - ${bestToday['qty']} sold', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                          Text(bestToday == null ? 'Sell something to see your star product!' : 'Made KSh ${(bestToday['revenue'] as double).toStringAsFixed(0)} today', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ),
                    TextButton(onPressed: _showEndOfDayReport, child: const Text('Report')),
                  ],
                ),
                if (bestEver != null) ...[
                  const Divider(),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.purple, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: Text('All-Time: ${bestEver['name']} - ${bestEver['qty']} sold ever', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: ElevatedButton.icon(onPressed: _addSale, icon: const Icon(Icons.add_shopping_cart), label: const Text('Add Sale'), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)))),
              const SizedBox(width: 10),
              Expanded(child: ElevatedButton.icon(onPressed: _addProduct, icon: const Icon(Icons.inventory), label: const Text('Add Product'), style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.green, padding: const EdgeInsets.all(16)))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _addDebt,
                  icon: const Icon(Icons.people),
                  label: const Text('Add Debt'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, padding: const EdgeInsets.all(14)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openAllDebts,
                  icon: const Icon(Icons.list),
                  label: Text('Debts (${debtsList.length})'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(14), foregroundColor: Colors.orange, side: const BorderSide(color: Colors.orange)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openAllSales,
              icon: const Icon(Icons.receipt_long),
              label: Text('View All Sales History (${salesList.length})'),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(14), foregroundColor: Colors.green, side: const BorderSide(color: Colors.green)),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _showEndOfDayReport,
              icon: const Icon(Icons.nightlight_round),
              label: const Text('End of Day Report', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white, padding: const EdgeInsets.all(14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Text('My Products', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('${products.length} products', style: const TextStyle(color: Colors.grey)),
            ],
          ),
          const Text('Tap SELL to sell fast - Edit to edit - + to add stock', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          ...products.map(
            (p) => Card(
              color: p.expiry != null && p.expiry!.isBefore(DateTime.now()) ? Colors.red.shade50 : null,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.shopping_bag, color: Colors.green),
                      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Stock: ${p.stock} - Sell KSh ${p.price.toStringAsFixed(0)} - Buy KSh ${p.costPrice.toStringAsFixed(0)}'),
                          Text(
                            p.profitPerItem >= 0 ? 'Profit: KSh ${p.profitPerItem.toStringAsFixed(0)} per item' : 'LOSS: KSh ${p.profitPerItem.toStringAsFixed(0)} per item!',
                            style: TextStyle(color: p.profitPerItem >= 0 ? Colors.teal : Colors.red, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          Text(_expiryLabel(p.expiry), style: TextStyle(color: _expiryColor(p.expiry), fontWeight: FontWeight.bold, fontSize: 12)),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(onPressed: () => _editProduct(p), icon: const Icon(Icons.edit, color: Colors.blue, size: 22)),
                          IconButton(onPressed: () => _addStock(p), icon: const Icon(Icons.add_circle, color: Colors.green, size: 28)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _quickSell(p),
                              icon: const Icon(Icons.flash_on, size: 18),
                              label: const Text('SELL', style: TextStyle(fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => _doSale(p, 1),
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), side: const BorderSide(color: Colors.green)),
                            child: const Text('Sell x1', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (debtsList.isNotEmpty) ...[
            Row(
              children: [
                const Text('People Owing You', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange)),
                const Spacer(),
                TextButton(onPressed: _openAllDebts, child: const Text('See All Debts')),
              ],
            ),
            ...debtsList.take(3).map(
              (d) => Card(
                color: Colors.orange.shade50,
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: Colors.orange, child: Text(d.customerName.isNotEmpty ? d.customerName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                  title: Text(d.customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${d.productName} x${d.qty} - ${_formatSaleDate(d.date)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('KSh ${d.total.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                      const SizedBox(width: 4),
                      ElevatedButton(onPressed: () => _markDebtPaid(d), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)), child: const Text('PAID')),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (recent.isNotEmpty)
            Row(
              children: [
                const Text('Recent Sales', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton(onPressed: _openAllSales, child: const Text('See All')),
              ],
            ),
          ...recent.map(
            (s) => Card(
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.shopping_bag, color: Colors.white, size: 18)),
                title: Text(s.display),
                subtitle: Text('${_formatSaleDate(s.date)} - Profit KSh ${s.profit.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                trailing: IconButton(onPressed: () => _confirmDeleteSale(s), icon: const Icon(Icons.delete_outline, color: Colors.red)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AllSalesPage extends StatefulWidget {
  final List<Sale> sales;
  final double totalSales;
  final double totalProfit;
  final int totalCount;
  final String shopName;
  final Function(Sale) onDelete;
  final String Function(DateTime) formatDate;
  const AllSalesPage({super.key, required this.sales, required this.totalSales, required this.totalProfit, required this.totalCount, required this.shopName, required this.onDelete, required this.formatDate});
  @override
  State<AllSalesPage> createState() => _AllSalesPageState();
}

class _AllSalesPageState extends State<AllSalesPage> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final filtered = widget.sales.where((s) => s.productName.toLowerCase().contains(search.toLowerCase())).toList();
    final filteredTotal = filtered.fold<double>(0, (sum, s) => sum + s.total);
    final filteredProfit = filtered.fold<double>(0, (sum, s) => sum + s.profit);
    return Scaffold(
      appBar: AppBar(title: Text(widget.shopName.isEmpty ? 'All Sales History' : '${widget.shopName} - Sales'), backgroundColor: Colors.green, foregroundColor: Colors.white),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: Colors.green,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TOTAL SALES - ${widget.shopName.toUpperCase()}', style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('KSh ${widget.totalSales.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('PROFIT: KSh ${widget.totalProfit.toStringAsFixed(0)} - ${widget.totalCount} items sold - ${widget.sales.length} sales', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(hintText: 'Search e.g. Milk...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
              onChanged: (v) => setState(() => search = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(search.isEmpty ? 'Showing ${filtered.length} sales' : 'Found ${filtered.length} - Sales KSh ${filteredTotal.toStringAsFixed(0)} - Profit KSh ${filteredProfit.toStringAsFixed(0)}', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long, size: 70, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text(search.isEmpty ? 'No sales yet' : 'No sales found for "$search"', style: const TextStyle(fontSize: 16, color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final s = filtered[index];
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                        child: ListTile(
                          leading: CircleAvatar(backgroundColor: Colors.green.shade50, child: Text(s.productName.isNotEmpty ? s.productName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                          title: Text('${s.productName} x${s.qty}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${widget.formatDate(s.date)} - Profit KSh ${s.profit.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('KSh ${s.total.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              IconButton(onPressed: () => widget.onDelete(s), icon: const Icon(Icons.delete_outline, color: Colors.red)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class AllDebtsPage extends StatefulWidget {
  final List<Debt> debts;
  final double totalOwed;
  final String shopName;
  final Function(Debt) onPaid;
  final Function(Debt) onDelete;
  final String Function(DateTime) formatDate;
  const AllDebtsPage({super.key, required this.debts, required this.totalOwed, required this.shopName, required this.onPaid, required this.onDelete, required this.formatDate});
  @override
  State<AllDebtsPage> createState() => _AllDebtsPageState();
}

class _AllDebtsPageState extends State<AllDebtsPage> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final filtered = widget.debts.where((d) => d.customerName.toLowerCase().contains(search.toLowerCase()) || d.productName.toLowerCase().contains(search.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.shopName.isEmpty ? 'People Owing You' : '${widget.shopName} - Debts'), backgroundColor: Colors.orange, foregroundColor: Colors.white),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: Colors.orange,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TOTAL OWED TO YOU', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('KSh ${widget.totalOwed.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('${widget.debts.length} people owe you', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(hintText: 'Search customer e.g. Mama Njeri...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
              onChanged: (v) => setState(() => search = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('Showing ${filtered.length} debts', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                const Spacer(),
                const Text('Tap PAID when they pay', style: TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people, size: 70, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text(search.isEmpty ? 'No one owes you! Great!' : 'No debt found for "$search"', style: const TextStyle(fontSize: 16, color: Colors.grey)),
                        const SizedBox(height: 4),
                        const Text('Add a debt when you give on credit', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final d = filtered[index];
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.orange.shade200)),
                        color: Colors.orange.shade50,
                        child: ListTile(
                          leading: CircleAvatar(backgroundColor: Colors.orange, child: Text(d.customerName.isNotEmpty ? d.customerName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                          title: Text(d.customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${d.productName} x${d.qty} - ${widget.formatDate(d.date)} - Profit when paid KSh ${d.profit.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('KSh ${d.total.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                                  const Text('Owes', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                ],
                              ),
                              const SizedBox(width: 6),
                              ElevatedButton(onPressed: () => widget.onPaid(d), style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)), child: const Text('PAID')),
                              IconButton(onPressed: () => widget.onDelete(d), icon: const Icon(Icons.delete_outline, color: Colors.red, size: 22)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}