import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

void main() => runApp(const InvoiceApp());

class InvoiceApp extends StatelessWidget {
  const InvoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MLILIA Billing',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E40AF),
          primary: const Color(0xFF1E40AF),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      ),
      home: const MainNavigation(), // Point d'entrée modifié pour la gestion
    );
  }
}

// --- STRUCTURE DE NAVIGATION ---
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  final List<Widget> _pages = [
    const InvoiceEditor(),
    const InvoiceHistoryPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.edit_document), label: 'Facturation'),
          NavigationDestination(icon: Icon(Icons.folder_shared), label: 'Archives'),
        ],
      ),
    );
  }
}

// --- SURFACE 1 : ÉDITEUR (TON CODE ORIGINAL) ---
class InvoiceEditor extends StatefulWidget {
  const InvoiceEditor({super.key});

  @override
  State<InvoiceEditor> createState() => _InvoiceEditorState();
}

class _InvoiceEditorState extends State<InvoiceEditor> {
  final _invoiceNumberController = TextEditingController();
  final _clientController = TextEditingController();
  final _clientICEController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  List<Map<String, dynamic>> items = [
    {"designation": "", "qty": 1, "price": 0.0}
  ];

  double get totalHT => totalTTC - tva;
  double get tva => totalTTC / 6;
  double get totalTTC => items.fold(0, (sum, item) => sum + (item['qty'] * item['price']));

  String formatCurrency(num value) {
    final formatter = NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 2);
    return formatter.format(value).trim();
  }

  // Fonction de sauvegarde automatique en interne
  Future<void> _sauvegarderInterne(dynamic pdfBytes) async {
    try {
      final Directory directory = await getApplicationDocumentsDirectory();
      final String folderPath = '${directory.path}/archives_factures';
      final Directory folder = Directory(folderPath);
      if (!await folder.exists()) await folder.create(recursive: true);

      String numFact = _invoiceNumberController.text.replaceAll(RegExp(r'[^\w\s]+'), '_');
      if (numFact.isEmpty) numFact = "SANS_NUMERO";

      final String fileName = "Facture_${numFact}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf";
      final File file = File('${folder.path}/$fileName');
      await file.writeAsBytes(pdfBytes);
    } catch (e) {
      debugPrint("Erreur sauvegarde : $e");
    }
  }

  Future<void> _genererEtTelechargerPDF() async {
    try {
      final pdf = pw.Document();

      // Couleurs de ton design
      const primaryBlue = PdfColor.fromInt(0xFF1E40AF);
      const lightBg = PdfColor.fromInt(0xFFF8FAFC);
      const textColor = PdfColor.fromInt(0xFF1E293B);
      const greyText = PdfColor.fromInt(0xFF64748B);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(35),
          build: (pw.Context context) => [
            // --- HEADER ---
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 2,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(
                        width: 45,
                        height: 45,
                        decoration: pw.BoxDecoration(
                          color: primaryBlue,
                          borderRadius: pw.BorderRadius.circular(10),
                        ),
                        alignment: pw.Alignment.center,
                        child: pw.Text("ME", style: pw.TextStyle(color: PdfColors.white, fontSize: 20, fontWeight: pw.FontWeight.bold)),
                      ),
                      pw.SizedBox(height: 12),
                      pw.Text("STATION FREINAGE M'LILIA", style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, color: textColor)),
                      pw.Text("Rectification des tambours et des disques", style: pw.TextStyle(fontSize: 10, color: primaryBlue, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        "Garniture et réparation de toutes cartes de frein, disques et embrayage\nRue Geroflées - Antaria II Nº 20, Hay Mohammadi Casablanca\nTél / GSM: 06 67 79 53 13",
                        style: const pw.TextStyle(fontSize: 9, color: greyText),
                      ),
                    ],
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: lightBg,
                      borderRadius: pw.BorderRadius.circular(10),
                      border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
                    ),
                    child: pw.DefaultTextStyle(
                      style: const pw.TextStyle(fontSize: 9),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          _fiscalRow("R.C. :", "317700", primaryBlue),
                          _fiscalRow("Patente :", "31835675", primaryBlue),
                          _fiscalRow("IF :", "48035670", primaryBlue),
                          _fiscalRow("CNSS :", "6525896", primaryBlue),
                          _fiscalRow("ICE :", "000466820000040", primaryBlue),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 30),

            // --- META SECTION (Badge & Client) ---
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(15),
                    decoration: pw.BoxDecoration(color: primaryBlue, borderRadius: pw.BorderRadius.circular(10)),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text("FACTURE ${_invoiceNumberController.text.isNotEmpty ? 'N° ' + _invoiceNumberController.text : ''}",
                            style: pw.TextStyle(color: PdfColors.white, fontSize: 16, fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 5),
                        pw.Text("Le : ${DateFormat('dd/MM/yyyy').format(_selectedDate)}",
                            style: const pw.TextStyle(color: PdfColors.white, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 20),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(15),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
                      borderRadius: pw.BorderRadius.circular(10),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text("DESTINATAIRE", style: const pw.TextStyle(fontSize: 8, color: greyText, letterSpacing: 1)),
                        pw.Text(_clientController.text.isNotEmpty ? _clientController.text : 'Client',
                            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 5),
                        pw.Text("ICE Client : ${_clientICEController.text.isNotEmpty ? _clientICEController.text : 'Non spécifié'}",
                            style: const pw.TextStyle(fontSize: 10, color: textColor)),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 30),

            // --- TABLE ---
            pw.TableHelper.fromTextArray(
              headers: ['Qté', 'Désignation', 'P.U (DH)', 'Montant (DH)'],
              data: items.map((item) => [
                item['qty'].toString(),
                item['designation'],
                formatCurrency(item['price']),
                formatCurrency(item['qty'] * item['price']),
              ]).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: textColor),
              headerDecoration: const pw.BoxDecoration(color: lightBg),
              cellHeight: 30,
              cellAlignments: {
                0: pw.Alignment.center,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.centerRight,
              },
              cellStyle: const pw.TextStyle(fontSize: 10),
              border: pw.TableBorder(
                bottom: pw.BorderSide(color: PdfColor.fromInt(0xFFF1F5F9)),
                horizontalInside: pw.BorderSide(color: PdfColor.fromInt(0xFFF1F5F9)),
              ),
            ),

            pw.SizedBox(height: 30),

            // --- SUMMARY ---
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Container(
                  width: 200,
                  child: pw.Column(
                    children: [
                      _summaryRow("Total HT", "${formatCurrency(totalHT)} DH", greyText),
                      _summaryRow("T.V.A", "${formatCurrency(tva)} DH", greyText),
                      pw.Container(
                        padding: const pw.EdgeInsets.all(10),
                        decoration: pw.BoxDecoration(color: primaryBlue, borderRadius: pw.BorderRadius.circular(8)),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text("TOTAL TTC", style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
                            pw.Text("${formatCurrency(totalTTC)} DH", style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          footer: (pw.Context context) => pw.Container(
            alignment: pw.Alignment.center,
            margin: const pw.EdgeInsets.only(top: 20),
            padding: const pw.EdgeInsets.only(top: 10),
            decoration: const pw.BoxDecoration( // Ajout de BoxDecoration ici
              border: pw.Border(top: pw.BorderSide(color: PdfColor.fromInt(0xFFF1F5F9))),
            ),
            child: pw.Text(
              "Station Freinage M'LILIA - Rue Geroflées - Antaria II Nº 20, Casablanca.",
              style: const pw.TextStyle(fontSize: 8, color: PdfColor.fromInt(0xFF64748B)),
            ),
          ),
        ),
      );

      // --- SAUVEGARDE (Inchangé) ---
      final pdfBytes = await pdf.save();

      final Directory directory = await getApplicationDocumentsDirectory();
      final String folderPath = '${directory.path}/archives_factures';
      final Directory folder = Directory(folderPath);
      if (!await folder.exists()) await folder.create(recursive: true);

      String numFact = _invoiceNumberController.text.replaceAll(RegExp(r'[^\w\s]+'), '_');
      if (numFact.isEmpty) numFact = "SANS_NUMERO";
      final String fileName = "${numFact}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf";

      final File file = File('${folder.path}/$fileName');
      await file.writeAsBytes(pdfBytes);

      if (mounted) {
        _showSuccessDialog(); // Petite fonction pour alléger le code
      }
    } catch (e) {
      debugPrint("Erreur : $e");
    }
  }

// Helpers pour la mise en page
  pw.Widget _fiscalRow(String label, String value, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(text: "$label ", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: color)),
            pw.TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  pw.Widget _summaryRow(String label, String value, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(color: color)),
          pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Succès"),
        content: const Text("La Facture a été générée et archivée avec succès."),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK"))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Station M'LILIA - Facturation", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle("Informations Facture"),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(side: BorderSide(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(controller: _invoiceNumberController, decoration: const InputDecoration(labelText: "N° de Facture", prefixIcon: Icon(Icons.numbers))),
                    const SizedBox(height: 12),
                    ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey[300]!)),
                      title: Text("Date: ${DateFormat('dd/MM/yyyy').format(_selectedDate)}"),
                      trailing: const Icon(Icons.calendar_today, color: Color(0xFF1E40AF)),
                      onTap: () async {
                        final d = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2010), lastDate: DateTime(2100));
                        if (d != null) setState(() => _selectedDate = d);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildSectionTitle("Client"),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(side: BorderSide(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(controller: _clientController, decoration: const InputDecoration(labelText: "Nom du Client", prefixIcon: Icon(Icons.person))),
                    const SizedBox(height: 12),
                    TextField(controller: _clientICEController, decoration: const InputDecoration(labelText: "ICE Client", prefixIcon: Icon(Icons.badge))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildSectionTitle("Articles / Prestations"),
            ...items.asMap().entries.map((entry) => _buildItemCard(entry.key)),
            OutlinedButton.icon(
              onPressed: () => setState(() => items.add({"designation": "", "qty": 1, "price": 0.0})),
              icon: const Icon(Icons.add),
              label: const Text("Ajouter une ligne"),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: const Color(0xFF1E40AF), borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  _rowSummary("Total HT", "${formatCurrency(totalHT)} DH"),
                  _rowSummary("TVA ", "${formatCurrency(tva)} DH"),
                  const Divider(color: Colors.white24),
                  _rowSummary("TOTAL TTC", "${formatCurrency(totalTTC)} DH", isBold: true),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _genererEtTelechargerPDF,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text("GÉNÉRER ET ARCHIVER"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1E40AF),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) => Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blueGrey)));

  Widget _buildItemCard(int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(side: BorderSide(color: Colors.grey[200]!), borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(decoration: const InputDecoration(labelText: "Désignation", filled: false), onChanged: (v) => items[index]['designation'] = v),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: TextField(keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Qté", filled: false), onChanged: (v) => setState(() => items[index]['qty'] = int.tryParse(v) ?? 0))),
                const SizedBox(width: 12),
                Expanded(child: TextField(keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Prix (DH)", filled: false), onChanged: (v) => setState(() => items[index]['price'] = double.tryParse(v) ?? 0))),
                IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => setState(() => items.removeAt(index))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _rowSummary(String label, String value, {bool isBold = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: TextStyle(color: Colors.white, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: isBold ? 18 : 14)), Text(value, style: TextStyle(color: Colors.white, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: isBold ? 18 : 14))]));
}

class InvoiceHistoryPage extends StatefulWidget {
  const InvoiceHistoryPage({super.key});

  @override
  State<InvoiceHistoryPage> createState() => _InvoiceHistoryPageState();
}

class _InvoiceHistoryPageState extends State<InvoiceHistoryPage> {
  List<File> _allFiles = [];      // Liste complète
  List<File> _filteredFiles = []; // Liste affichée (après recherche/tri)
  String _searchQuery = "";
  bool _isAscending = false;      // false = Plus récent en haut (par défaut)

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String folderPath = '${directory.path}/archives_factures';
    final Directory folder = Directory(folderPath);

    if (await folder.exists()) {
      final List<FileSystemEntity> entities = folder.listSync();
      final files = entities.whereType<File>().toList();

      setState(() {
        _allFiles = files;
        _applyFiltersAndSort();
      });
    }
  }

  void _applyFiltersAndSort() {
    setState(() {
      // 1. Filtrage par recherche (Nom de fichier)
      _filteredFiles = _allFiles.where((file) {
        final fileName = file.path.split('/').last.toLowerCase();
        return fileName.contains(_searchQuery.toLowerCase());
      }).toList();

      // 2. Tri par date
      _filteredFiles.sort((a, b) {
        final dateA = a.lastModifiedSync();
        final dateB = b.lastModifiedSync();
        return _isAscending ? dateA.compareTo(dateB) : dateB.compareTo(dateA);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Archives Internes"),
        centerTitle: true,
        actions: [
          // Bouton de Tri
          IconButton(
            icon: Icon(_isAscending ? Icons.arrow_upward : Icons.arrow_downward),
            tooltip: _isAscending ? "Ancien au plus récent" : "Récent au plus ancien",
            onPressed: () {
              setState(() {
                _isAscending = !_isAscending;
                _applyFiltersAndSort();
              });
            },
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadFiles),
        ],
      ),
      body: Column(
        children: [
          // BARRE DE RECHERCHE
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Rechercher une facture (Nom, Client, N°)...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (value) {
                _searchQuery = value;
                _applyFiltersAndSort();
              },
            ),
          ),

          // LISTE DES FICHIERS
          Expanded(
            child: _filteredFiles.isEmpty
                ? const Center(child: Text("Aucun résultat trouvé."))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: _filteredFiles.length,
              itemBuilder: (context, index) {
                final file = _filteredFiles[index];
                final fileName = file.path.split('/').last;
                final date = file.lastModifiedSync();

                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                    title: Text(fileName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    subtitle: Text("Archivé le : ${DateFormat('dd/MM/yyyy HH:mm').format(date)}"),
                    onTap: () => OpenFilex.open(file.path),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.share, color: Color(0xFF1E40AF)),
                          onPressed: () {
                            Share.shareXFiles(
                              [XFile(file.path)],
                              text: 'Facture Station M\'LILIA : $fileName',
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _confirmDelete(file),
                        ),
                      ],

                      ///icon: const Icon(Icons.delete_outline, color: Colors.grey),
                      ///onPressed: () => _confirmDelete(file),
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

  void _confirmDelete(File file) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Supprimer ?"),
        content: const Text("Voulez-vous supprimer cette archive ?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Non")),
          TextButton(onPressed: () async {
            await file.delete();
            Navigator.pop(ctx);
            _loadFiles();
          }, child: const Text("Oui", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}