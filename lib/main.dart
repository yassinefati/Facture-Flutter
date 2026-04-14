import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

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
      home: const InvoiceEditor(),
    );
  }
}

class InvoiceEditor extends StatefulWidget {
  const InvoiceEditor({super.key});

  @override
  State<InvoiceEditor> createState() => _InvoiceEditorState();
}

class _InvoiceEditorState extends State<InvoiceEditor> {
  // --- CONTRÔLEURS ---
  final _invoiceNumberController = TextEditingController();
  final _clientController = TextEditingController();
  final _clientICEController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  List<Map<String, dynamic>> items = [
    {"designation": "", "qty": 1, "price": 0.0}
  ];

  double get totalHT => items.fold(0, (sum, item) => sum + (item['qty'] * item['price']));
  double get tva => totalHT * 0.20;
  double get totalTTC => totalHT + tva;

  // Formateur de monnaie (ex: 2 000,00)
  String formatCurrency(num value) {
    final formatter = NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 2);
    return formatter.format(value).trim();
  }

  // --- GÉNÉRATION DU PDF HORS-LIGNE ---
  Future<void> _genererEtTelechargerPDF() async {
    try {
      // 1. Générer les lignes du tableau en HTML
      String itemsHtml = items.map((item) {
        int qte = (item['qty'] as num).toInt();
        double pu = (item['price'] as num).toDouble();
        double totalLigne = qte * pu;

        return '''
        <tr>
          <td class="center">$qte</td>
          <td>${item['designation']}</td>
          <td class="right">${formatCurrency(pu)}</td>
          <td class="right fw-bold">${formatCurrency(totalLigne)}</td>
        </tr>
        ''';
      }).join('');

      // 2. Le template HTML exact de votre ancien backend Node.js
      String htmlContent = '''
      <!DOCTYPE html>
      <html lang="fr">
      <head>
        <meta charset="UTF-8">
        <style>
          @import url('https://fonts.googleapis.com/css2?family=Inter:wght@400;600;700&display=swap');
          
          body {
            font-family: 'Inter', sans-serif;
            margin: 0;
            padding: 35px;
            color: #1e293b;
            font-size: 11px;
            line-height: 1.5;
          }

          .header { display: flex; justify-content: space-between; margin-bottom: 30px; border-bottom: 2px solid #f1f5f9; padding-bottom: 25px; }
          .company-info { width: 60%; }
          .logo-box { background-color: #1e40af; color: white; font-size: 20px; font-weight: 800; width: 45px; height: 45px; display: flex; align-items: center; justify-content: center; border-radius: 10px; margin-bottom: 12px; }
          .company-name { font-size: 17px; font-weight: 700; color: #0f172a; margin: 0; text-transform: uppercase; }
          .company-tagline { font-size: 10px; color: #1e40af; font-weight: 600; margin: 2px 0; }
          .company-address { color: #64748b; font-size: 10px; margin-top: 8px; }

          .fiscal-card { width: 35%; background-color: #f8fafc; padding: 15px; border-radius: 10px; border: 1px solid #e2e8f0; text-align: right; }
          .fiscal-card div { margin-bottom: 3px; font-size: 9.5px; }
          .fiscal-card strong { color: #1e40af; }

          .meta-section { display: flex; justify-content: space-between; margin-bottom: 35px; gap: 20px; }
          .invoice-badge { background-color: #1e40af; color: white; padding: 20px; border-radius: 10px; width: 48%; display: flex; flex-direction: column; justify-content: center; }
          .invoice-badge h2 { margin: 0; font-size: 18px; text-transform: uppercase; letter-spacing: 1px; }
          .invoice-badge p { margin: 8px 0 0; opacity: 0.9; font-size: 13px; font-weight: 600; }

          .client-card { border: 1px solid #e2e8f0; padding: 18px; border-radius: 10px; width: 48%; }
          .label { color: #94a3b8; text-transform: uppercase; font-size: 9px; font-weight: 700; margin-bottom: 8px; letter-spacing: 1px; }
          .client-name { font-size: 15px; font-weight: 700; color: #0f172a; margin: 0; }
          .client-ice { margin-top: 8px; font-size: 11px; color: #475569; }

          table { width: 100%; border-collapse: collapse; margin-top: 10px; }
          th { background-color: #f8fafc; color: #475569; padding: 12px 10px; text-align: left; text-transform: uppercase; font-size: 10px; border-bottom: 2px solid #e2e8f0; }
          td { padding: 14px 10px; border-bottom: 1px solid #f1f5f9; color: #334155; }
          .right { text-align: right; }
          .center { text-align: center; }
          .fw-bold { font-weight: 700; color: #0f172a; }

          .summary-container { display: flex; justify-content: flex-end; margin-top: 30px; }
          .summary-table { width: 40%; }
          .summary-table td { padding: 10px; border: none; }
          .total-row { background-color: #1e40af; color: white; border-radius: 8px; }
          .total-row td { color: white !important; font-weight: 700; font-size: 15px; padding: 15px 10px; }

          .footer { position: fixed; bottom: 30px; left: 35px; right: 35px; text-align: center; font-size: 9px; color: #94a3b8; border-top: 1px solid #f1f5f9; padding-top: 15px; }
        </style>
      </head>
      <body>
        <div class="header">
          <div class="company-info">
            <div class="logo-box">ME</div>
            <h1 class="company-name">STATION FREINAGE M'LILIA</h1>
            <p class="company-tagline">Rectification des tambours et des disques</p>
            <p class="company-address">
              Garniture et réparation de toutes cartes de frein, disques et embrayage<br>
              Rue Geroflées - Antaria II Nº 20, Hay Mohammadi Casablanca<br>
              <strong>Tél / GSM: 06 67 79 53 13</strong>
            </p>
          </div>
          <div class="fiscal-card">
            <div><strong>R.C. :</strong> 317700</div>
            <div><strong>Patente :</strong> 31835675</div>
            <div><strong>IF :</strong> 48035670</div>
            <div><strong>CNSS :</strong> 6525896</div>
            <div><strong>ICE :</strong> 000466820000040</div>
          </div>
        </div>

        <div class="meta-section">
          <div class="invoice-badge">
            <h2>FACTURE ${_invoiceNumberController.text.isNotEmpty ? 'N° ' + _invoiceNumberController.text : ''}</h2>
            <p>Le : ${DateFormat('dd/MM/yyyy').format(_selectedDate)}</p>
          </div>
          <div class="client-card">
            <div class="label">Destinataire</div>
            <p class="client-name">${_clientController.text.isNotEmpty ? _clientController.text : 'Client'}</p>
            <p class="client-ice"><strong>ICE Client :</strong> ${_clientICEController.text.isNotEmpty ? _clientICEController.text : 'Non spécifié'}</p>
          </div>
        </div>

        <table>
          <thead>
            <tr>
              <th style="width: 10%;" class="center">Qté</th>
              <th style="width: 50%;">Désignation</th>
              <th style="width: 20%;" class="right">P.U (DH)</th>
              <th style="width: 20%;" class="right">Montant (DH)</th>
            </tr>
          </thead>
          <tbody>
            $itemsHtml
          </tbody>
        </table>

        <div class="summary-container">
          <table class="summary-table">
            <tr>
              <td style="color: #64748b;">Total Hors Taxe</td>
              <td class="right fw-bold">${formatCurrency(totalHT)} DH</td>
            </tr>
            <tr>
              <td style="color: #64748b;">T.V.A (20%)</td>
              <td class="right fw-bold">${formatCurrency(tva)} DH</td>
            </tr>
            <tr class="total-row">
              <td>TOTAL TTC</td>
              <td class="right">${formatCurrency(totalTTC)} DH</td>
            </tr>
          </table>
        </div>

        <div class="footer">
          Station Freinage M'LILIA - Rue Geroflées - Antaria II Nº 20, Casablanca - Merci de votre confiance.
        </div>
      </body>
      </html>
      ''';

      // 3. Conversion native de l'HTML en PDF et affichage de la boîte de dialogue d'impression
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async {
          return await Printing.convertHtml(
            format: format,
            html: htmlContent,
          );
        },
        name: 'Facture_${_invoiceNumberController.text.isNotEmpty ? _invoiceNumberController.text : "MLILIA"}.pdf',
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur lors de la génération : $e"), backgroundColor: Colors.red),
      );
    }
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
                    TextField(
                      controller: _invoiceNumberController,
                      decoration: const InputDecoration(labelText: "N° de Facture", prefixIcon: Icon(Icons.numbers)),
                    ),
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
                  _rowSummary("TVA (20%)", "${formatCurrency(tva)} DH"),
                  const Divider(color: Colors.white24),
                  _rowSummary("TOTAL TTC", "${formatCurrency(totalTTC)} DH", isBold: true),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _genererEtTelechargerPDF,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text("GÉNÉRER LA FACTURE"),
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
    );
  }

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
            TextField(
              decoration: const InputDecoration(labelText: "Désignation", filled: false),
              onChanged: (v) => items[index]['designation'] = v,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: TextField(
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Qté", filled: false),
                  onChanged: (v) => setState(() => items[index]['qty'] = int.tryParse(v) ?? 0),
                )),
                const SizedBox(width: 12),
                Expanded(child: TextField(
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Prix (DH)", filled: false),
                  onChanged: (v) => setState(() => items[index]['price'] = double.tryParse(v) ?? 0),
                )),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () => setState(() => items.removeAt(index)),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _rowSummary(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.white, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: isBold ? 18 : 14)),
          Text(value, style: TextStyle(color: Colors.white, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: isBold ? 18 : 14)),
        ],
      ),
    );
  }
}