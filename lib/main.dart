import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('stock_box');
  runApp(const APTStockApp());
}

class APTStockApp extends StatelessWidget {
  const APTStockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'APT Stock 2025',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const StockHomeScreen(),
    );
  }
}

class StockHomeScreen extends StatefulWidget {
  const StockHomeScreen({super.key});

  @override
  State<StockHomeScreen> createState() => _StockHomeScreenState();
}

class _StockHomeScreenState extends State<StockHomeScreen> {
  final _stockBox = Hive.box('stock_box');
  String _searchQuery = "";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: TextField(
          onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'ابحث (اسم، رف، ملاحظة)...',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
            prefixIcon: Icon(Icons.search, color: Colors.white),
          ),
        ),
      ),
      body: ValueListenableBuilder(
        valueListenable: _stockBox.listenable(),
        builder: (context, Box box, _) {
          final q = _searchQuery.trim();
          final filteredKeys = box.keys.where((key) {
            final item = box.get(key);
            final String data =
                "${item['name']} ${item['shelf']} ${item['note']}"
                    .toLowerCase();
            return data.contains(q);
          }).toList();

          if (filteredKeys.isEmpty) {
            return const Center(child: Text('لا توجد أصناف حالياً'));
          }

          return ListView.builder(
            itemCount: filteredKeys.length,
            padding: const EdgeInsets.all(10),
            itemBuilder: (context, index) {
              final key = filteredKeys[index];
              final item = box.get(key);
              return Card(
                child: ListTile(
                  title: Text(item['name'],
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      'الرف: ${item['shelf']} | الكمية: ${item['quantity']}'),
                  // الضغط هنا يفتح صفحة التعديل
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (c) =>
                              ActionPage(itemKey: key, itemData: item))),
                  trailing: const Icon(Icons.edit, color: Colors.blue),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (c) => const ActionPage())),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ActionPage extends StatefulWidget {
  final dynamic itemKey;
  final dynamic itemData;
  const ActionPage({super.key, this.itemKey, this.itemData});

  @override
  State<ActionPage> createState() => _ActionPageState();
}

class _ActionPageState extends State<ActionPage> {
  final nameCtrl = TextEditingController();
  final shelfCtrl = TextEditingController();
  final qtyCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.itemKey != null) {
      nameCtrl.text = widget.itemData['name'].toString();
      shelfCtrl.text = widget.itemData['shelf'].toString();
      qtyCtrl.text = widget.itemData['quantity'].toString();
      noteCtrl.text = widget.itemData['note'].toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEdit = widget.itemKey != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? "تعديل صنف" : "إضافة صنف")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: "الاسم")),
            TextField(
                controller: shelfCtrl,
                decoration: const InputDecoration(labelText: "الرف")),
            TextField(
                controller: qtyCtrl,
                decoration: const InputDecoration(labelText: "الكمية"),
                keyboardType: TextInputType.number),
            TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: "ملاحظات")),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                final data = {
                  'name': nameCtrl.text,
                  'shelf': shelfCtrl.text,
                  'quantity': int.tryParse(qtyCtrl.text) ?? 0,
                  'note': noteCtrl.text,
                };
                final box = Hive.box('stock_box');
                isEdit ? box.put(widget.itemKey, data) : box.add(data);
                Navigator.pop(context);
              },
              child: const Text("حفظ"),
            ),
            if (isEdit)
              TextButton(
                onPressed: () {
                  Hive.box('stock_box').delete(widget.itemKey);
                  Navigator.pop(context);
                },
                child: const Text("حذف الصنف",
                    style: TextStyle(color: Colors.red)),
              )
          ],
        ),
      ),
    );
  }
}
