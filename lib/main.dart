// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        Provider(create: (_) => PrinterConfig()),
      ],
      child: const FurnitureShopApp(),
    ),
  );
}

class FurnitureShopApp extends StatelessWidget {
  const FurnitureShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Deepthi Furniture Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey.shade700),
        scaffoldBackgroundColor: Colors.grey[50],
        appBarTheme: const AppBarTheme(elevation: 0),
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const HomeShell(),
    );
  }
}

/// ---------- App Shell with Bottom Navigation ----------
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  static final _screens = [
    const InventoryScreen(),
    const BillingScreen(),
    const ReportsScreen(),
    const SettingsScreen(),
  ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Deepthi Furniture Manager'),
        backgroundColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: 72,
        titleTextStyle: TextStyle(
          color: Colors.blueGrey[900],
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _screens[_index],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2),
            label: 'Inventory',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale),
            label: 'Billing',
          ),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

/// ---------- Models ----------
class FurnitureItem {
  String id;
  String name;
  String category;
  String description;
  double price;
  int stock;
  int initialStock; // Track initial stock to calculate sold items
  String? imagePath;

  FurnitureItem({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.price,
    required this.stock,
    this.imagePath,
  }) : initialStock = stock;

  FurnitureItem copyWith({
    String? id,
    String? name,
    String? category,
    String? description,
    double? price,
    int? stock,
    String? imagePath,
  }) {
    return FurnitureItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  // Calculate sold items
  int get sold => initialStock - stock;
}

class CartLine {
  final FurnitureItem item;
  int quantity;
  CartLine({required this.item, this.quantity = 1});
}

/// ---------- Providers ----------
class InventoryProvider with ChangeNotifier {
  final List<FurnitureItem> _items = [];

  List<FurnitureItem> get all => List.unmodifiable(_items);

  List<String> get categories {
    final set = <String>{};
    for (final i in _items) {
      set.add(i.category);
    }
    return ['All', ...set];
  }

  void add(FurnitureItem f) {
    _items.add(f);
    notifyListeners();
  }

  void update(FurnitureItem f) {
    final idx = _items.indexWhere((e) => e.id == f.id);
    if (idx != -1) {
      _items[idx] = f;
      notifyListeners();
    }
  }

  void delete(String id) {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  // Update stock when items are sold
  void updateStock(String id, int quantitySold) {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(
        stock: _items[idx].stock - quantitySold,
      );
      notifyListeners();
    }
  }
}

class CartProvider with ChangeNotifier {
  final List<CartLine> _lines = [];
  double discount = 0.0;

  List<CartLine> get lines => List.unmodifiable(_lines);

  // Getter to access items for printing
  List<CartLine> get items => List.unmodifiable(_lines);

  void addToCart(FurnitureItem item) {
    final idx = _lines.indexWhere((l) => l.item.id == item.id);
    if (idx == -1) {
      _lines.add(CartLine(item: item, quantity: 1));
    } else {
      _lines[idx].quantity += 1;
    }
    notifyListeners();
  }

  void removeOne(FurnitureItem item) {
    final idx = _lines.indexWhere((l) => l.item.id == item.id);
    if (idx == -1) return;
    if (_lines[idx].quantity > 1) {
      _lines[idx].quantity -= 1;
    } else {
      _lines.removeAt(idx);
    }
    notifyListeners();
  }

  void setQty(FurnitureItem item, int qty) {
    final idx = _lines.indexWhere((l) => l.item.id == item.id);
    if (idx == -1) return;
    if (qty <= 0) {
      _lines.removeAt(idx);
    } else {
      _lines[idx].quantity = qty;
    }
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    discount = 0;
    notifyListeners();
  }

  double get subtotal =>
      _lines.fold(0.0, (s, l) => s + l.item.price * l.quantity);
  double get total => (subtotal - discount).clamp(0.0, double.infinity);
  int get itemCount => _lines.fold(0, (s, l) => s + l.quantity);
}

/// Simple Printer config provider (expandable)
class PrinterConfig {
  String ip = '192.168.0.100';
  int port = 9100;
}

/// ---------- Inventory Screen ----------
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String query = '';
  String category = 'All';

  @override
  Widget build(BuildContext context) {
    final inv = context.watch<InventoryProvider>();

    final items = inv.all.where((it) {
      final matchCat = category == 'All' ? true : it.category == category;
      final matchQuery = query.isEmpty
          ? true
          : it.name.toLowerCase().contains(query.toLowerCase()) ||
                it.category.toLowerCase().contains(query.toLowerCase()) ||
                it.id.toLowerCase().contains(query.toLowerCase()) ||
                it.description.toLowerCase().contains(query.toLowerCase());
      return matchCat && matchQuery;
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => query = v),
                    decoration: InputDecoration(
                      hintText: 'Search inventory...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _showAddItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: inv.categories.map((c) {
                final selected = c == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: selected,
                    onSelected: (_) => setState(() => category = c),
                    selectedColor: Colors.blueGrey.shade700,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.blueGrey[900],
                    ),
                    backgroundColor: Colors.white,
                    elevation: 1,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 56,
                          color: Colors.blueGrey[200],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No items found',
                          style: TextStyle(
                            color: Colors.blueGrey[700],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Add products with the + button',
                          style: TextStyle(color: Colors.blueGrey[400]),
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 3 / 3.1,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: items.length,
                      itemBuilder: (context, idx) {
                        final item = items[idx];
                        return _InventoryCard(
                          item: item,
                          onEdit: _showEditItem,
                          onDelete: _deleteItem,
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _showAddItem() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ProductFormSheet(
        onSave: (f) {
          context.read<InventoryProvider>().add(f);
          Navigator.pop(context);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Item added')));
        },
      ),
    );
  }

  void _showEditItem(FurnitureItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ProductFormSheet(
        existing: item,
        onSave: (f) {
          context.read<InventoryProvider>().update(f);
          Navigator.pop(context);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Item updated')));
        },
      ),
    );
  }

  void _deleteItem(FurnitureItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete item?'),
        content: Text(
          'Delete "${item.name}" from inventory? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      context.read<InventoryProvider>().delete(item.id);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Item deleted')));
    }
  }
}

class _InventoryCard extends StatelessWidget {
  final FurnitureItem item;
  final void Function(FurnitureItem) onEdit;
  final void Function(FurnitureItem) onDelete;

  const _InventoryCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final lowStock = item.stock <= 3;
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.blueGrey.shade50,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(
                    Icons.inventory_2,
                    color: Colors.blueGrey.shade700,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'edit') onEdit(item);
                    if (v == 'delete') onDelete(item);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.category.toUpperCase(),
              style: TextStyle(
                color: Colors.blueGrey[400],
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.description,
              style: TextStyle(color: Colors.blueGrey[600], fontSize: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '\$${item.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Stock: ${item.stock}',
                      style: TextStyle(
                        color: lowStock ? Colors.red : Colors.blueGrey[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Sold: ${item.sold}',
                      style: TextStyle(
                        color: Colors.blueGrey[600],
                        fontSize: 12,
                      ),
                    ),
                    if (lowStock)
                      const Text(
                        'Low stock',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------- Product Form Sheet ----------
class ProductFormSheet extends StatefulWidget {
  final FurnitureItem? existing;
  final void Function(FurnitureItem) onSave;
  const ProductFormSheet({required this.onSave, this.existing, super.key});

  @override
  State<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController();
  late final TextEditingController _category = TextEditingController();
  late final TextEditingController _description = TextEditingController();
  late final TextEditingController _price = TextEditingController();
  late final TextEditingController _stock = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _name.text = widget.existing!.name;
      _category.text = widget.existing!.category;
      _description.text = widget.existing!.description;
      _price.text = widget.existing!.price.toStringAsFixed(2);
      _stock.text = widget.existing!.stock.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: FractionallySizedBox(
        heightFactor: 0.8,
        child: Scaffold(
          appBar: AppBar(
            title: Text(isEdit ? 'Edit Product' : 'New Product'),
            leading: const CloseButton(),
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Item Name',
                        filled: true,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _category,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        filled: true,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _description,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        filled: true,
                      ),
                      maxLines: 3,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _price,
                      decoration: const InputDecoration(
                        labelText: 'Price (USD)',
                        filled: true,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) =>
                          (v == null || double.tryParse(v) == null)
                          ? 'Invalid price'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _stock,
                      decoration: const InputDecoration(
                        labelText: 'Stock Qty',
                        filled: true,
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => (v == null || int.tryParse(v) == null)
                          ? 'Invalid qty'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                            label: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _save,
                            icon: const Icon(Icons.save),
                            label: const Text('Save'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final id =
        widget.existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    final item = FurnitureItem(
      id: id,
      name: _name.text.trim(),
      category: _category.text.trim(),
      description: _description.text.trim(),
      price: double.parse(_price.text.trim()),
      stock: int.parse(_stock.text.trim()),
    );
    widget.onSave(item);
  }
}

/// ---------- Billing Screen ----------
class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});
  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final inv = context.watch<InventoryProvider>();
    final cart = context.watch<CartProvider>();
    final items = inv.all.where((i) {
      if (search.isEmpty) return true;
      return i.name.toLowerCase().contains(search.toLowerCase()) ||
          i.category.toLowerCase().contains(search.toLowerCase()) ||
          i.description.toLowerCase().contains(search.toLowerCase());
    }).toList();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: InputDecoration(
                hintText: 'Search items to add to bill...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: items.isEmpty
                ? Center(
                    child: Text(
                      'No items',
                      style: TextStyle(color: Colors.blueGrey[400]),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, idx) {
                      final it = items[idx];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.blueGrey.shade50,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Icon(
                              Icons.inventory_2,
                              color: Colors.blueGrey.shade700,
                            ),
                          ),
                          title: Text(
                            it.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${it.category} • \$${it.price.toStringAsFixed(2)} • Stock: ${it.stock}',
                          ),
                          trailing: ElevatedButton.icon(
                            onPressed: () {
                              if (it.stock > 0) {
                                context.read<CartProvider>().addToCart(it);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Added to cart'),
                                    duration: Duration(milliseconds: 700),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Out of stock'),
                                    duration: Duration(milliseconds: 700),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.add_shopping_cart_rounded),
                            label: const Text('Add'),
                            style: ElevatedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Items: ${cart.itemCount}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Subtotal: \$${cart.subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          context.read<CartProvider>().clear();
                        },
                        icon: const Icon(Icons.clear),
                        label: const Text('Clear Cart'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.receipt_long),
                        label: const Text('Checkout & Print'),
                        onPressed: cart.lines.isEmpty
                            ? null
                            : () => _confirmCheckout(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmCheckout(BuildContext context) {
    final cart = context.read<CartProvider>();
    final inventory = context.read<InventoryProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: FractionallySizedBox(
            heightFactor: 0.7,
            child: Column(
              children: [
                AppBar(
                  title: const Text('Checkout'),
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  leading: const CloseButton(),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemBuilder: (ctx, i) {
                      final line = cart.lines[i];
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              line.item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () => context
                                    .read<CartProvider>()
                                    .removeOne(line.item),
                              ),
                              Text(
                                '${line.quantity}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () {
                                  if (line.item.stock > line.quantity) {
                                    context.read<CartProvider>().addToCart(
                                      line.item,
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Not enough stock'),
                                        duration: Duration(milliseconds: 700),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '\$${(line.item.price * line.quantity).toStringAsFixed(2)}',
                          ),
                        ],
                      );
                    },
                    separatorBuilder: (_, __) => const Divider(),
                    itemCount: cart.lines.length,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Subtotal',
                            style: TextStyle(fontSize: 16),
                          ),
                          Text(
                            '\$${cart.subtotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Discount',
                            style: TextStyle(fontSize: 16),
                          ),
                          Text(
                            '\$${cart.discount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'TOTAL',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '\$${cart.total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                context.read<CartProvider>().discount = 0;
                                context.read<CartProvider>().notifyListeners();
                              },
                              child: const Text('Remove Discount'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                // Update stock levels before printing
                                for (final line in cart.lines) {
                                  inventory.updateStock(
                                    line.item.id,
                                    line.quantity,
                                  );
                                }

                                await _printReceipt(context);
                                // clear cart after printing
                                context.read<CartProvider>().clear();
                                if (context.mounted) {
                                  Navigator.pop(
                                    context,
                                  ); // close checkout sheet
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Printed and cleared cart'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Print & Pay'),
                            ),
                          ),
                        ],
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

  Future<void> _printReceipt(BuildContext context) async {
    final cart = context.read<CartProvider>();
    final now = DateTime.now();
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  'DEEPTHI FURNITURE',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Bill No: ${DateTime.now().millisecondsSinceEpoch}'),
              pw.Text('Date: ${now.toString().split(' ')[0]}'),
              pw.Text('Time: ${now.toString().split(' ')[1].substring(0, 8)}'),
              pw.Divider(),
              pw.Text(
                'ITEMS:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              ...cart.items.map(
                (line) => pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('${line.item.name} (x${line.quantity})'),
                    pw.Text(
                      '\$${(line.item.price * line.quantity).toStringAsFixed(2)}',
                    ),
                  ],
                ),
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Subtotal:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text('\$${cart.subtotal.toStringAsFixed(2)}'),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Discount:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text('-\$${cart.discount.toStringAsFixed(2)}'),
                ],
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'TOTAL:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    '\$${cart.total.toStringAsFixed(2)}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Center(
                child: pw.Text(
                  'Thank you for your business!',
                  style: pw.TextStyle(fontStyle: pw.FontStyle.italic),
                ),
              ),
            ],
          );
        },
      ),
    );

    // Print the document using the printing package
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
    );
  }
}

/// ---------- Reports Screen ----------
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final inventory = context.watch<InventoryProvider>();

    // Calculate real data for reports
    final totalItems = inventory.all.length;
    final totalStock = inventory.all.fold(0, (sum, item) => sum + item.stock);
    final totalValue = inventory.all.fold(
      0.0,
      (sum, item) => sum + (item.price * item.stock),
    );
    final totalSold = inventory.all.fold(0, (sum, item) => sum + item.sold);
    final totalRevenue = inventory.all.fold(
      0.0,
      (sum, item) => sum + (item.price * item.sold),
    );
    final lowStockItems = inventory.all.where((item) => item.stock <= 3).length;

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Text(
                  'Sales Reports & Analytics',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Business Overview',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatCard(
                              'Total Products',
                              totalItems.toString(),
                              Icons.inventory,
                            ),
                            _buildStatCard(
                              'Total Stock',
                              totalStock.toString(),
                              Icons.warehouse,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatCard(
                              'Inventory Value',
                              '\$${totalValue.toStringAsFixed(2)}',
                              Icons.attach_money,
                            ),
                            _buildStatCard(
                              'Items Sold',
                              totalSold.toString(),
                              Icons.shopping_cart,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatCard(
                              'Total Revenue',
                              '\$${totalRevenue.toStringAsFixed(2)}',
                              Icons.payments,
                              color: Colors.green,
                            ),
                            _buildStatCard(
                              'Low Stock Items',
                              lowStockItems.toString(),
                              Icons.warning,
                              color: Colors.orange,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Top Selling Products',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon, {
    Color color = Colors.blueGrey,
  }) {
    return Expanded(
      child: Card(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: const TextStyle(fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ---------- Settings ----------
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final inv = context.watch<InventoryProvider>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.print),
            title: const Text('Printer Settings'),
            subtitle: const Text('Configure PDF / Wi-Fi printer'),
            onTap: () {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Printer settings'),
                  content: const Text(
                    'This demo uses the system print dialog. For direct Wi-Fi (ESC/POS) printing, implement a specific printer driver or package.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.category),
            title: const Text('Manage Categories'),
            subtitle: Text(
              'Current: ${inv.categories.where((c) => c != 'All').length} categories',
            ),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Categories manager is a planned feature.'),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.backup),
            title: const Text('Backup & Restore'),
            subtitle: const Text('Export or import data (future)'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Backup & Restore coming soon.')),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            subtitle: const Text('Deepthi Furniture Manager • v1.0'),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Deepthi Furniture Manager',
              applicationVersion: '1.0',
              children: [const Text('Made with ❤️ for Deepthi Furniture')],
            ),
          ),
        ),
      ],
    );
  }
}
